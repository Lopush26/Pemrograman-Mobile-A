package com.scrollstop.app

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.text.TextUtils
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity menghubungkan lapisan Flutter (MethodChannel & EventChannel)
 * dengan Android Native AccessibilityService, OverlayManager, serta halaman izin sistem.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val CONTROL_CHANNEL = "com.scrollstop.app/control"
        private const val EVENTS_CHANNEL = "com.scrollstop.app/events"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTROL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissions" -> {
                        result.success(
                            mapOf(
                                "accessibility" to isAccessibilityServiceEnabled(),
                                "overlay" to Settings.canDrawOverlays(this)
                            )
                        )
                    }

                    "requestAccessibilityPermission" -> {
                        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "requestOverlayPermission" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "updateConfig" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        DomScrollAccessibilityService.persistConfigSnapshot(this, args)
                        DomScrollAccessibilityService.instance?.applyConfigFromFlutter(args)
                        result.success(true)
                    }

                    "resolveChallenge" -> {
                        DomScrollAccessibilityService.resolveChallenge(this)
                        result.success(true)
                    }

                    "unlockSession" -> {
                        val reason = (call.arguments as? Map<*, *>)?.get("reason")?.toString()
                            ?: call.arguments?.toString()
                            ?: "Darurat"
                        DomScrollAccessibilityService.unlockSession(this, reason)
                        result.success(true)
                    }

                    "triggerGoHome" -> {
                        val handled = DomScrollAccessibilityService.instance?.performGoHome() ?: false
                        if (!handled) {
                            val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                                addCategory(Intent.CATEGORY_HOME)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(homeIntent)
                        }
                        result.success(true)
                    }

                    "getNativeSnapshot" -> {
                        result.success(DomScrollAccessibilityService.readPersistedSnapshot(this))
                    }

                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    DomScrollAccessibilityService.eventSink = events
                    val action = DomScrollAccessibilityService.pendingOverlayAction
                        ?: intent?.getStringExtra("scrollstop_action")
                    if (action != null && events != null) {
                        DomScrollAccessibilityService.pendingOverlayAction = null
                        intent?.removeExtra("scrollstop_action")
                        events.success(mapOf("event" to "overlay_action", "action" to action))
                    }
                }

                override fun onCancel(arguments: Any?) {
                    DomScrollAccessibilityService.eventSink = null
                }
            })
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = intent.getStringExtra("scrollstop_action") ?: return
        intent.removeExtra("scrollstop_action")
        DomScrollAccessibilityService.pendingOverlayAction = null
        DomScrollAccessibilityService.emitEvent(
            mapOf("event" to "overlay_action", "action" to action)
        )
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val expectedComponent = ComponentName(this, DomScrollAccessibilityService::class.java)
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false

        val splitter = TextUtils.SimpleStringSplitter(':')
        splitter.setString(enabledServices)
        while (splitter.hasNext()) {
            val componentNameString = splitter.next()
            val enabledComponent = ComponentName.unflattenFromString(componentNameString)
            if (enabledComponent != null && enabledComponent == expectedComponent) {
                return true
            }
        }
        return false
    }
}
