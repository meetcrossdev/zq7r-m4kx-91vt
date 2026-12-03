package com.meetcross.nepalichristiansongs

import android.Manifest
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity (instead of FlutterActivity) lets the music keep playing in the background.
// The "ncs/notifications" channel asks for / checks the notification permission, which Android 13+
// needs for the music controls (and for background play in this app).
class MainActivity : AudioServiceActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ncs/notifications").setMethodCallHandler { call, result ->
            when (call.method) {
                "enabled" -> result.success(notificationsEnabled())
                "request" -> requestNotifications(result)
                "settings" -> {
                    openNotificationSettings()
                    result.success(null)
                }
                "diag" -> result.success(diagnostics())
                else -> result.notImplemented()
            }
        }
    }

    private fun notificationsEnabled(): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return false
        if (Build.VERSION.SDK_INT >= 24) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.areNotificationsEnabled()
        }
        return true
    }

    private fun requestNotifications(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33 || notificationsEnabled()) {
            result.success(notificationsEnabled())
            return
        }
        pending?.success(false)
        pending = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFICATIONS)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIFICATIONS) {
            pending?.success(notificationsEnabled())
            pending = null
        }
    }

    private fun openNotificationSettings() {
        val appDetails = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
        val intent = if (Build.VERSION.SDK_INT >= 26) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        } else {
            appDetails
        }
        try {
            startActivity(intent)
        } catch (e: Exception) {
            try {
                startActivity(appDetails)
            } catch (ignored: Exception) {
            }
        }
    }

    /** Test builds: what Android itself says about the music notification, plus this app's log. */
    private fun diagnostics(): String {
        val sb = StringBuilder()
        sb.append("Android ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT}), ${Build.MANUFACTURER} ${Build.MODEL}\n")
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        try {
            if (Build.VERSION.SDK_INT >= 26) {
                for (ch in nm.notificationChannels) sb.append("channel ${ch.id} importance=${ch.importance}\n")
            }
            if (Build.VERSION.SDK_INT >= 23) {
                val active = nm.activeNotifications
                sb.append("active notifications: ${active.size}\n")
                for (n in active) {
                    val ch = if (Build.VERSION.SDK_INT >= 26) n.notification.channelId else ""
                    sb.append("  id=${n.id} channel=$ch ongoing=${n.isOngoing}\n")
                }
            }
        } catch (e: Exception) {
            sb.append("notification check failed: $e\n")
        }
        sb.append("icon ic_stat_music id=${resources.getIdentifier("ic_stat_music", "drawable", packageName)}\n")
        try {
            val p = Runtime.getRuntime().exec(arrayOf("logcat", "-d", "-t", "600", "--pid=${android.os.Process.myPid()}"))
            val lines = p.inputStream.bufferedReader().readLines()
            val words = listOf("udio", "otification", "xception", "oreground", "ryanheise", "MediaSession", "Error", "rror:", " E ", " W ")
            sb.append("log:\n")
            lines.filter { l -> words.any { l.contains(it) } }.takeLast(80).forEach { sb.append(it).append('\n') }
        } catch (e: Exception) {
            sb.append("log failed: $e\n")
        }
        return sb.toString()
    }

    companion object {
        private const val REQUEST_NOTIFICATIONS = 4711
    }
}
