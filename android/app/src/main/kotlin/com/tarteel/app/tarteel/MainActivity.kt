package com.tarteel.app.tarteel

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.SystemClock
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : AudioServiceActivity() {
    private var unlockSink: EventChannel.EventSink? = null
    private var unlockReceiver: BroadcastReceiver? = null
    private var lastTriggerMs: Long = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.tarteel.app/unlock_events"
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                unlockSink = events
                registerUnlockReceiver()
            }

            override fun onCancel(arguments: Any?) {
                unlockSink = null
                unregisterUnlockReceiver()
            }
        })
    }

    private fun registerUnlockReceiver() {
        if (unlockReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val action = intent?.action ?: return
                val shouldTrigger = when (action) {
                    Intent.ACTION_USER_PRESENT -> true
                    Intent.ACTION_SCREEN_ON -> {
                        val km = context?.getSystemService(Context.KEYGUARD_SERVICE)
                            as? KeyguardManager
                        km == null || !km.isKeyguardLocked
                    }
                    else -> false
                }
                if (!shouldTrigger) return

                val now = SystemClock.elapsedRealtime()
                if (now - lastTriggerMs < 2000L) return
                lastTriggerMs = now

                runOnUiThread {
                    unlockSink?.success("unlocked")
                }
            }
        }
        unlockReceiver = receiver
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            applicationContext.registerReceiver(
                receiver,
                filter,
                Context.RECEIVER_NOT_EXPORTED
            )
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            applicationContext.registerReceiver(receiver, filter)
        }
    }

    private fun unregisterUnlockReceiver() {
        unlockReceiver?.let {
            try {
                applicationContext.unregisterReceiver(it)
            } catch (_: Exception) {}
        }
        unlockReceiver = null
    }

    override fun onDestroy() {
        unregisterUnlockReceiver()
        super.onDestroy()
    }
}
