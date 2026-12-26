package com.safra.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.*
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

/** Runs only after an explicit, visible start. No credentials or fixes are written to disk. */
class TripLocationService : Service(), LocationListener {
    companion object {
        private const val CHANNEL = "trip_location"
        private const val STOP = "com.safra.app.STOP_LOCATION"
        private const val ID = 8125
        var active: String? = null
            private set
        private var uploadedAt: Long? = null
        fun hasRecentUpload() = uploadedAt?.let { SystemClock.elapsedRealtime() - it < 90000L } == true

        fun hasLocation(context: Context) =
            context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

        fun canNotify(context: Context): Boolean {
            val manager = context.getSystemService(NotificationManager::class.java)
            return manager.areNotificationsEnabled() && (Build.VERSION.SDK_INT < 26 ||
                manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE)
        }

        fun providers(context: Context): List<String> {
            val manager = context.getSystemService(LocationManager::class.java)
            val fine = context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
            return listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER).filter {
                (it != LocationManager.GPS_PROVIDER || fine) && manager.isProviderEnabled(it)
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private var key = ""
    private lateinit var endpoint: URL
    private var deadline = 0L
    private var lastSuccess = 0L
    private var nextSend = 0L
    private var started = 0L
    private var sending = false
    private var lastFix: Location? = null
    private var fastUpdates = false
    private var currentRequest: CancellationSignal? = null
    private var retryAt = 0L
    private var destroyed = false
    private val manager by lazy { getSystemService(LocationManager::class.java) }

    override fun onBind(intent: Intent?) = null

    @SuppressLint("MissingPermission")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (active != null) return START_NOT_STICKY
        try {
            endpoint = URL(intent.getStringExtra("url")!!)
            require(endpoint.protocol == "https" ||
                (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE != 0 && endpoint.protocol == "http"))
            key = intent.getStringExtra("key")!!
            val seconds = intent.getLongExtra("seconds", 0)
            require(seconds > 0 && hasLocation(this) && canNotify(this))
            startForeground(ID, notification(intent))
            started = SystemClock.elapsedRealtime()
            lastSuccess = started
            deadline = started + seconds * 1000
            active = intent.getStringExtra("reservation")!!
            subscribe(fast = true)
            handler.post(tick)
        } catch (_: RuntimeException) {
            stopSelf()
        }
        return START_NOT_STICKY
    }

    // A provider can immediately replay a pre-start reading and then stay quiet.
    // Ask for frequent readings until we receive a new one, then save battery.
    @SuppressLint("MissingPermission")
    private fun subscribe(fast: Boolean) {
        val enabled = providers(this)
        require(enabled.isNotEmpty())
        for (provider in enabled) {
            manager.requestLocationUpdates(provider, if (fast) 2000L else 20000L,
                0f, this, Looper.getMainLooper())
        }
        fastUpdates = fast
    }

    @SuppressLint("MissingPermission")
    private fun requestFreshFix(now: Long) {
        if (Build.VERSION.SDK_INT < 30 || now < retryAt) return
        retryAt = now + 15000L
        currentRequest?.cancel()
        val signal = CancellationSignal()
        currentRequest = signal
        val provider = if (Build.VERSION.SDK_INT >= 31 &&
            manager.isProviderEnabled(LocationManager.FUSED_PROVIDER)) {
            LocationManager.FUSED_PROVIDER
        } else {
            providers(this).firstOrNull() ?: return
        }
        manager.getCurrentLocation(provider, signal, mainExecutor) { location ->
            if (!destroyed && !signal.isCanceled && location != null) onLocationChanged(location)
        }
    }

    @Suppress("DEPRECATION")
    private fun notification(intent: Intent): Notification {
        val title = intent.getStringExtra("title")!!
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(this, CHANNEL)
        } else Notification.Builder(this)
        val stop = PendingIntent.getService(this, ID, Intent(this, TripLocationService::class.java)
            .setAction(STOP), PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(this, ID, Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE)
        if (Build.VERSION.SDK_INT >= 31) builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        return builder.setSmallIcon(R.drawable.safra_notification_icon)
            .setContentTitle(title).setContentText(intent.getStringExtra("body"))
            .setOngoing(true).setOnlyAlertOnce(true).setContentIntent(open)
            .setVisibility(Notification.VISIBILITY_PRIVATE).setDeleteIntent(stop)
            .addAction(Notification.Action.Builder(null, intent.getStringExtra("stop"), stop).build())
            .build()
    }

    private val tick = object : Runnable {
        override fun run() {
            val now = SystemClock.elapsedRealtime()
            if (now >= deadline || now - lastSuccess >= 285000 || !hasLocation(this@TripLocationService) ||
                !canNotify(this@TripLocationService) || providers(this@TripLocationService).isEmpty()) {
                stopSelf()
                return
            }
            val captured = lastFix?.let { it.elapsedRealtimeNanos / 1000000L }
            val needsFix = captured == null || now - captured >= 45000L
            try {
                if (fastUpdates != needsFix) subscribe(needsFix)
                if (needsFix) requestFreshFix(now)
            } catch (_: SecurityException) {
                stopSelf()
                return
            } catch (_: IllegalArgumentException) {
                // A provider just disappeared. Keep the remaining listeners.
            }
            lastFix?.let { sendIfDue(it, now) }
            handler.postDelayed(this, minOf(5000L, deadline - now))
        }
    }

    override fun onLocationChanged(location: Location) {
        val now = SystemClock.elapsedRealtime()
        val captured = location.elapsedRealtimeNanos / 1000000L
        if (destroyed || captured < started || !location.hasAccuracy()) return
        // Prefer a recent GPS reading over a much less precise network estimate.
        val previous = lastFix
        if (previous != null) {
            val delta = captured - previous.elapsedRealtimeNanos / 1000000L
            if (delta < 0 || (delta < 20000 && previous.accuracy < location.accuracy)) return
        }
        lastFix = location
        sendIfDue(location, now)
    }

    private fun sendIfDue(fix: Location, now: Long) {
        if (destroyed || sending || now < nextSend || now >= deadline || active == null) return
        val captured = fix.elapsedRealtimeNanos / 1000000L
        if (captured <= (uploadedAt ?: -1L)) return
        val age = (now - captured) / 1000
        if (age !in 0L..89L) return
        sending = true
        nextSend = now + 20000
        val data = JSONObject().put("latitude", fix.latitude).put("longitude", fix.longitude)
            .put("accuracy", fix.accuracy.toDouble()).put("age_seconds", age).toString()
        worker.execute {
            val status = request("PUT", data)
            handler.post {
                if (destroyed) return@post
                sending = false
                if (status in 200..299) {
                    lastSuccess = SystemClock.elapsedRealtime()
                    uploadedAt = captured
                } else {
                    nextSend = SystemClock.elapsedRealtime() + 5000L
                }
                if (status in 400..499 && status != 408 && status != 429) stopSelf()
            }
        }
    }

    private fun request(method: String, body: String? = null): Int {
        return try {
            val connection = endpoint.openConnection() as HttpURLConnection
            try {
                connection.requestMethod = method
                connection.instanceFollowRedirects = false
                connection.useCaches = false
                connection.connectTimeout = 7000
                connection.readTimeout = 7000
                connection.setRequestProperty("X-Location-Key", key)
                if (body != null) {
                    connection.doOutput = true
                    connection.setRequestProperty("Content-Type", "application/json")
                    connection.outputStream.use { it.write(body.toByteArray()) }
                }
                connection.responseCode
            } finally {
                connection.disconnect()
            }
        } catch (_: Exception) { 0 }
    }

    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {
        if (providers(this).isEmpty()) stopSelf()
    }
    @Deprecated("Legacy callback")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    // Removing the activity from Recents must not end the user's foreground
    // session. The ongoing notification still owns a native Stop action.

    override fun onDestroy() {
        destroyed = true
        active = null
        uploadedAt = null
        currentRequest?.cancel()
        handler.removeCallbacksAndMessages(null)
        runCatching { manager.removeUpdates(this) }
        lastFix = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        // Queue deletion after the last PUT. Server-side expiry also covers process death.
        if (key.isNotEmpty()) worker.execute { request("DELETE") }
        worker.shutdown()
        super.onDestroy()
    }
}
