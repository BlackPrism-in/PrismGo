package `in`.blackprism.prismgo

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** The phone side of the "Turn on alerts" step (lib/core/alerts.dart). */
class MainActivity : FlutterActivity() {
    private val notifications get() = getSystemService(NotificationManager::class.java)
    private var asking: MethodChannel.Result? = null
    private var couldExplain = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "prismgo/alerts")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(
                        mapOf("allowed" to allowed(), "extraSwitches" to isXiaomi()),
                    )
                    "ask" -> ask(result)
                    "openSettings" -> { openSettings(); result.success(null) }
                    "sendTest" -> { sendTest(); result.success(null) }
                    else -> result.notImplemented()
                }
            }
    }

    private fun allowed(): Boolean {
        if (!notifications.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        val channel = notifications.getNotificationChannel(TRIP_UPDATES) ?: return true
        return channel.importance != NotificationManager.IMPORTANCE_NONE
    }

    private fun isXiaomi() =
        Build.MANUFACTURER.lowercase() in setOf("xiaomi", "redmi", "poco")

    private fun ask(result: MethodChannel.Result) {
        val canAsk = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        if (!canAsk || asking != null) {
            openSettings()
            result.success(null)
            return
        }
        asking = result
        couldExplain = shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ASK_CODE)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != ASK_CODE) return
        val granted = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
        // Refused for good earlier: Android answers without showing anything.
        if (!granted && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !couldExplain &&
            !shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        ) {
            openSettings()
        }
        asking?.success(null)
        asking = null
    }

    /** The "Trip updates" switches, or the app's own page while everything is blocked. */
    private fun openSettings() {
        val intent = when {
            Build.VERSION.SDK_INT < Build.VERSION_CODES.O ->
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
            notifications.areNotificationsEnabled() ->
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, TRIP_UPDATES)
            else ->
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        }
        startActivity(intent)
    }

    private fun sendTest() {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, TRIP_UPDATES).setTimeoutAfter(15_000)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }
        // Cancel first: updating an alert that's already there wouldn't pop up again.
        notifications.cancel(TEST_ID)
        notifications.notify(
            TEST_ID,
            builder
                .setSmallIcon(R.drawable.ic_notification)
                .setColor(getColor(R.color.sign))
                .setContentTitle("PrismGo test alert")
                .setContentText("This is how trip updates will reach you.")
                .setAutoCancel(true)
                .build(),
        )
    }

    private companion object {
        const val ASK_CODE = 4101
        const val TEST_ID = 4101
    }
}
