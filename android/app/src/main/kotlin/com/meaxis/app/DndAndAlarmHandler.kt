package com.meaxis.app

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel

/**
 * Handles the "focus/dnd" method channel: Do-Not-Disturb policy access and
 * exact-alarm permission. Both are special app-op permissions that cannot be
 * granted by a runtime dialog, so the handler only reports status and opens
 * the matching system settings screen.
 */
class DndAndAlarmHandler(private val context: Context) {

    fun handle(method: String, result: MethodChannel.Result) {
        when (method) {
            "isAccessGranted" -> result.success(isDndAccessGranted())
            "requestAccess" -> {
                openDndAccessSettings()
                result.success(null)
            }
            // Turning DND on/off for the whole device is a system policy we do
            // not own: MeAxis only silences its own notifications client-side.
            "enable" -> result.success(false)
            "disable" -> result.success(null)
            "exactAlarm.canSchedule" -> result.success(canScheduleExactAlarms())
            "exactAlarm.request" -> {
                openExactAlarmSettings()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun isDndAccessGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.isNotificationPolicyAccessGranted
    }

    private fun openDndAccessSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        runCatching { context.startActivity(intent) }
    }

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return manager.canScheduleExactAlarms()
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
            data = Uri.parse("package:${context.packageName}")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        runCatching { context.startActivity(intent) }
    }
}
