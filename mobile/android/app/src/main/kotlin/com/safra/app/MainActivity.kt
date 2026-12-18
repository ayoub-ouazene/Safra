package com.safra.app

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var recoveryChannel: MethodChannel? = null
    private var pendingRecoveryLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        captureRecoveryLink(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        captureRecoveryLink(intent)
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
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        recoveryChannel?.setMethodCallHandler(null)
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
}
