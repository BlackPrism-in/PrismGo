package `in`.blackprism.prismgo

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build

/** The API sends to this channel id (apps/api/src/notifications/push.ts). */
const val TRIP_UPDATES = "trip_updates"

/**
 * Creates the notification channel here, not in the activity: a push can start the app
 * in the background before anyone opens it.
 */
class PrismGoApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            TRIP_UPDATES,
            "Trip updates",
            NotificationManager.IMPORTANCE_HIGH,
        )
        channel.description = "Approvals, vehicles and changes to your trips"
        // Only counts on new installs: after that the switch belongs to the person.
        channel.enableVibration(true)
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }
}
