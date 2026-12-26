package com.safra.app

import android.content.Intent
import android.content.Context
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    private var locationChannel: MethodChannel? = null
    private var permissionReply: MethodChannel.Result? = null
    private var recoveryChannel: MethodChannel? = null
    private var pendingRecoveryLink: String? = null
    private var tripChannel: MethodChannel? = null
    private var pendingTripLink: String? = null
    private var billingChannel: MethodChannel? = null
    private var pendingBillingLink: String? = null
    private var checkinStorageChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        captureRecoveryLink(intent)
        captureTripLink(intent)
        captureBillingLink(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        captureRecoveryLink(intent)
        captureTripLink(intent)
        captureBillingLink(intent)
        super.onNewIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        recoveryChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.safra.app/recovery_links")
        recoveryChannel?.setMethodCallHandler { call, reply ->
            if (call.method != "takeLink") {
                reply.notImplemented()
                return@setMethodCallHandler
            }
            val link = pendingRecoveryLink
            pendingRecoveryLink = null
            reply.success(mapOf("host" to getString(R.string.safra_recovery_host), "link" to link))
        }
        tripChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.safra.app/trip_links")
        tripChannel?.setMethodCallHandler { call, reply ->
            if (call.method != "takeLink") {
                reply.notImplemented()
                return@setMethodCallHandler
            }
            val link = pendingTripLink
            pendingTripLink = null
            reply.success(mapOf("host" to getString(R.string.safra_recovery_host), "link" to link))
        }
        billingChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.safra.app/billing_links")
        billingChannel?.setMethodCallHandler { call, reply ->
            if (call.method != "takeLink") {
                reply.notImplemented()
                return@setMethodCallHandler
            }
            val link = pendingBillingLink
            pendingBillingLink = null
            reply.success(mapOf("host" to getString(R.string.safra_recovery_host), "link" to link))
        }
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        locationChannel = MethodChannel(messenger, "com.safra.app/trip_location")
        locationChannel?.setMethodCallHandler { call, reply ->
            when (call.method) {
                "prepare" -> {
                    if (permissionReply != null || TripLocationService.active != null) {
                        reply.success("busy")
                    } else {
                        permissionReply = reply
                        prepareLocation(true)
                    }
                }
                "settings" -> {
                    val action = if (call.arguments == "disabled") {
                        Intent(android.provider.Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                    } else {
                        Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            android.net.Uri.parse("package:$packageName"))
                    }
                    startActivity(action)
                    reply.success(null)
                }
                "active" -> reply.success(TripLocationService.active)
                "hasRecentUpload" -> reply.success(
                    TripLocationService.active == call.arguments && TripLocationService.hasRecentUpload()
                )
                "stop" -> {
                    if (call.arguments == null || call.arguments == TripLocationService.active) {
                        stopService(Intent(this, TripLocationService::class.java))
                    }
                    reply.success(null)
                }
                "start" -> {
                    if (TripLocationService.active != null || !hasWindowFocus()) {
                        reply.success(false)
                    } else {
                        val service = Intent(this, TripLocationService::class.java)
                        for (key in listOf("reservation", "url", "key", "title", "body", "stop")) {
                            service.putExtra(key, call.argument<String>(key))
                        }
                        service.putExtra("seconds", call.argument<Number>("seconds")!!.toLong())
                        try {
                            if (android.os.Build.VERSION.SDK_INT >= 26) startForegroundService(service)
                            else startService(service)
                            reply.success(true)
                        } catch (_: RuntimeException) {
                            reply.success(false)
                        }
                    }
                }
                else -> reply.notImplemented()
            }
        }
        val checkinPrefs = applicationContext.getSharedPreferences(
            "safra_offline_checkin", Context.MODE_PRIVATE
        )
        checkinStorageChannel = MethodChannel(
            messenger,
            "com.safra.app/checkin_storage",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        )
        checkinStorageChannel?.setMethodCallHandler { call, reply ->
            if (call.method != "flush") {
                reply.notImplemented()
                return@setMethodCallHandler
            }
            // Secure storage uses apply(). Synchronously commit this namespace
            // before Dart reports that the offline scan has been saved.
            val marker = "safra_checkin_commit"
            val committed = checkinPrefs.edit()
                .putBoolean(marker, !checkinPrefs.getBoolean(marker, false))
                .commit()
            if (committed) reply.success(null)
            else reply.error("CHECKIN_STORAGE", "The offline check-in could not be saved.", null)
        }
    }

    private fun prepareLocation(ask: Boolean) {
        val missing = mutableListOf<String>()
        if (!TripLocationService.hasLocation(this)) {
            missing.add(android.Manifest.permission.ACCESS_COARSE_LOCATION)
            missing.add(android.Manifest.permission.ACCESS_FINE_LOCATION)
        }
        if (android.os.Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
            missing.add(android.Manifest.permission.POST_NOTIFICATIONS)
        }
        if (ask && missing.isNotEmpty()) {
            requestPermissions(missing.toTypedArray(), 8124)
            return
        }
        val status = when {
            missing.isNotEmpty() || !TripLocationService.canNotify(this) -> "permission"
            TripLocationService.providers(this).isEmpty() -> "disabled"
            else -> "ok"
        }
        permissionReply?.success(status)
        permissionReply = null
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == 8124) prepareLocation(false)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        permissionReply?.success("permission")
        permissionReply = null
        locationChannel?.setMethodCallHandler(null)
        locationChannel = null
        recoveryChannel?.setMethodCallHandler(null)
        tripChannel?.setMethodCallHandler(null)
        billingChannel?.setMethodCallHandler(null)
        checkinStorageChannel?.setMethodCallHandler(null)
        checkinStorageChannel = null
        billingChannel = null
        pendingBillingLink = null
        tripChannel = null
        pendingTripLink = null
        recoveryChannel = null
        pendingRecoveryLink = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun captureRecoveryLink(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_VIEW) return
        val data = intent.data ?: return
        if (data.path != "/reset-password") return
        // Keep the fragment out of Flutter's default route and plugin intent handling.
        intent.data = null
        pendingRecoveryLink = data.toString()
        recoveryChannel?.invokeMethod("linkAvailable", null)
    }

    private fun captureTripLink(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_VIEW) return
        val data = intent.data ?: return
        val trustedHost = getString(R.string.safra_recovery_host)
        if (data.scheme != "https" || data.host != trustedHost || data.port != -1) return
        if (!Regex("^/trips/[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$").matches(data.path ?: "")) return
        if (data.query != null || data.fragment != null) return
        intent.data = null
        pendingTripLink = data.toString()
        tripChannel?.invokeMethod("linkAvailable", null)
    }

    private fun captureBillingLink(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_VIEW) return
        val data = intent.data ?: return
        val trustedHost = getString(R.string.safra_recovery_host)
        if (data.scheme != "https" || data.host != trustedHost || data.port != -1 || data.path != "/billing/return") return
        intent.data = null
        pendingBillingLink = data.toString()
        billingChannel?.invokeMethod("linkAvailable", null)
    }
}
