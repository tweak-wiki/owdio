package wiki.tweak.owdio

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.IBinder

// Microphone foreground service: keeps metering (and only metering) alive
// while the app is backgrounded. Started and stopped per session from Dart;
// never restarts itself (Dart owns the recording state).
class AudioMeterService : Service() {
    companion object {
        const val CHANNEL_ID = "owdio_meter"
        const val NOTIFICATION_ID = 1
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Metering", NotificationManager.IMPORTANCE_LOW)
        )
        val notification = Notification.Builder(this, CHANNEL_ID)
            .setContentTitle(intent?.getStringExtra(EXTRA_TITLE) ?: "owdio")
            .setContentText(intent?.getStringExtra(EXTRA_BODY) ?: "Recording noise levels")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .build()
        // minSdk 31: the microphone foreground-service type always exists.
        startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        stopForeground(STOP_FOREGROUND_REMOVE)
    }
}
