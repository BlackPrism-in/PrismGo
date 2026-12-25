package `in`.blackprism.prismgo

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build

/**
 * Creates the notification channel here, not in the activity: a push can start the app
 * in the background before anyone opens it.
 */
class PrismGoApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "trip_updates", // The API sends to this id (apps/api/src/notifications/push.ts).
            "Trip updates",
            NotificationManager.IMPORTANCE_HIGH,
        )
        channel.description = "Approvals, vehicles and changes to your trips"
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }
}
