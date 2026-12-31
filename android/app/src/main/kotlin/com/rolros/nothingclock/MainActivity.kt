package com.rolros.nothingclock

import android.app.AlarmManager
import android.app.AlertDialog
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.nextcloud.android.sso.AccountImporter
import com.nextcloud.android.sso.model.SingleSignOnAccount

class MainActivity : FlutterActivity() {
    private val CLOCK_EVENT_CHANNEL = "clockEventChannel"
    private val EXACT_ALARM_CHANNEL = "exactAlarmChannel"
    private val NATIVE_ALARM_CHANNEL = "nativeAlarmChannel"
    private val NEXTCLOUD_CHANNEL = "nextcloudSsoChannel"
    private var eventSink: EventChannel.EventSink? = null
    private var alarmChannel: MethodChannel? = null
    private var pendingRing: Map<String, Any?>? = null
    private var pendingSsoResult: MethodChannel.Result? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        try {
            AccountImporter.onActivityResult(requestCode, resultCode, data, this) { ssoAccount: SingleSignOnAccount ->
                pendingSsoResult?.success(mapOf(
                    "loginName" to ssoAccount.name,
                    "server" to ssoAccount.url,
                    "userId" to ssoAccount.userId,
                    "appPassword" to ssoAccount.token,
                    "type" to (ssoAccount.type ?: "org.owncloud")
                ))
                pendingSsoResult = null
            }
        } catch (e: Exception) {
            pendingSsoResult?.error("CANCELLED", "User cancelled or error", e.message)
            pendingSsoResult = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        try {
            AccountImporter.onRequestPermissionsResult(requestCode, permissions.filterNotNull().toTypedArray(), grantResults, this)
        } catch (e: Exception) {
            // Ignored
        }
    }

    private val timeChangerReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            eventSink?.success(System.currentTimeMillis())
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        readRingIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        maybeAskFullScreenIntent()
    }

    private fun maybeAskFullScreenIntent() {
        if (Build.VERSION.SDK_INT < 34) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.canUseFullScreenIntent()) return
        val prefs = getSharedPreferences("native_alarms", Context.MODE_PRIVATE)
        if (prefs.getBoolean("fsi_asked", false)) return
        prefs.edit().putBoolean("fsi_asked", true).apply()
        AlertDialog.Builder(this)
            .setTitle(AlarmStrings.fsiTitle(this))
            .setMessage(AlarmStrings.fsiMessage(this))
            .setPositiveButton(AlarmStrings.ok(this)) { _, _ ->
                val i = Intent(
                    Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                    Uri.parse("package:$packageName")
                )
                startActivity(i)
            }
            .setNegativeButton(AlarmStrings.later(this), null)
            .show()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        readRingIntent(intent)
        val ring = pendingRing
        if (ring != null) {
            alarmChannel?.invokeMethod("onRing", ring)
            pendingRing = null
        }
    }

    private fun readRingIntent(intent: Intent?) {
        if (intent == null || intent.action != AlarmNotifier.ACTION_RING) return
        pendingRing = mapOf(
            "id" to intent.getIntExtra("ring_id", 0),
            "kind" to (intent.getStringExtra("ring_kind") ?: "alarm"),
            "time" to (intent.getStringExtra("ring_time") ?: ""),
            "label" to (intent.getStringExtra("ring_label") ?: "")
        )
        intent.action = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CLOCK_EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                val filter = IntentFilter().apply {
                    addAction(Intent.ACTION_TIME_TICK)
                    addAction(Intent.ACTION_TIME_CHANGED)
                }
                registerReceiver(timeChangerReceiver, filter)
            }

            override fun onCancel(arguments: Any?) {
                try {
                    unregisterReceiver(timeChangerReceiver)
                } catch (e: Exception) {
                }
                eventSink = null
            }
        })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NEXTCLOUD_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "importAccount") {
                    pendingSsoResult = result
                    try {
                        AccountImporter.requestAndroidAccountPermissionsAndPickAccount(this)
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to launch account picker", e.message)
                        pendingSsoResult = null
                    }
                } else if (call.method == "request") {
                    NcSsoHandler(this).onMethodCall(call, result)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, EXACT_ALARM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openExactAlarmSettings" -> {
                        openExactAlarmSettings()
                        result.success(null)
                    }
                    "canScheduleExactAlarms" -> {
                        result.success(canScheduleExactAlarms())
                    }
                    else -> result.notImplemented()
                }
            }

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_ALARM_CHANNEL)
        alarmChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "schedule" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val time = (call.argument<Number>("time") ?: 0L).toLong()
                    val kind = call.argument<String>("kind") ?: "alarm"
                    val label = call.argument<String>("label") ?: ""
                    val repeat = call.argument<Boolean>("repeat") ?: false
                    val skip = call.argument<String>("skip") ?: ""
                    AlarmScheduler.schedule(applicationContext, id, time, kind, label, repeat, skip)
                    result.success(null)
                }
                "cancel" -> {
                    AlarmScheduler.cancel(applicationContext, call.argument<Int>("id") ?: 0)
                    result.success(null)
                }
                "getLaunchRing" -> {
                    val ring = pendingRing
                    pendingRing = null
                    result.success(ring)
                }
                "stopRing" -> {
                    AlarmNotifier.stop(
                        applicationContext,
                        call.argument<Int>("id") ?: 0,
                        call.argument<String>("kind") ?: "alarm"
                    )
                    result.success(null)
                }
                "snoozeRing" -> {
                    AlarmNotifier.snooze(
                        applicationContext,
                        call.argument<Int>("id") ?: 0,
                        call.argument<String>("kind") ?: "alarm",
                        call.argument<String>("label") ?: ""
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
            intent.data = Uri.parse("package:$packageName")
            startActivity(intent)
        } else {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
            intent.data = Uri.parse("package:$packageName")
            startActivity(intent)
        }
    }

    private fun canScheduleExactAlarms(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
    }
}
