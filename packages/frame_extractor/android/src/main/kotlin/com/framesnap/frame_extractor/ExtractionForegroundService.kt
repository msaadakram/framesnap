package com.framesnap.frame_extractor

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/**
 * Foreground service that keeps long extraction jobs alive while the app is
 * backgrounded, with a progress notification (brief §4).
 *
 * Started by [FrameExtractorPlugin.startExtract]; stopped when the job
 * reaches a terminal state. The service itself does no extraction work.
 */
class ExtractionForegroundService : Service() {

  override fun onCreate() {
    super.onCreate()
    createChannel()
    val notification = buildNotification("Extracting frames", "Working…")
    try {
      if (Build.VERSION.SDK_INT >= 34) {
        startForeground(
          NOTIFICATION_ID,
          notification,
          ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROCESSING,
        )
      } else {
        startForeground(NOTIFICATION_ID, notification)
      }
    } catch (_: Exception) {
      startForeground(NOTIFICATION_ID, notification)
    }
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int =
    START_NOT_STICKY

  override fun onBind(intent: Intent?): IBinder? = null

  private fun createChannel() {
    if (Build.VERSION.SDK_INT < 26) return
    val manager = getSystemService(NotificationManager::class.java) ?: return
    if (manager.getNotificationChannel(CHANNEL_ID) == null) {
      val channel = NotificationChannel(
        CHANNEL_ID,
        "Frame extraction",
        NotificationManager.IMPORTANCE_LOW,
      ).apply {
        description = "Progress for video frame extraction jobs"
        setShowBadge(false)
      }
      manager.createNotificationChannel(channel)
    }
  }

  private fun buildNotification(title: String, text: String): Notification {
    val builder = if (Build.VERSION.SDK_INT >= 26) {
      Notification.Builder(this, CHANNEL_ID)
    } else {
      @Suppress("DEPRECATION")
      Notification.Builder(this)
    }
    return builder
      .setSmallIcon(R.drawable.ic_stat_framesnap)
      .setContentTitle(title)
      .setContentText(text)
      .setOngoing(true)
      .build()
  }

  companion object {
    private const val CHANNEL_ID = "framesnap_extraction"
    private const val NOTIFICATION_ID = 4711

    fun start(context: Context) {
      val intent = Intent(context, ExtractionForegroundService::class.java)
      try {
        if (Build.VERSION.SDK_INT >= 26) {
          context.startForegroundService(intent)
        } else {
          context.startService(intent)
        }
      } catch (_: Exception) {
        // Foreground-service start can be rejected on restricted builds;
        // extraction still works, just without background survival.
      }
    }

    fun update(context: Context, title: String, text: String) {
      try {
        val manager =
          context.getSystemService(NotificationManager::class.java) ?: return
        @Suppress("DEPRECATION")
        val notification = if (Build.VERSION.SDK_INT >= 26) {
          Notification.Builder(context, CHANNEL_ID)
        } else {
          Notification.Builder(context)
        }
          .setSmallIcon(R.drawable.ic_stat_framesnap)
          .setContentTitle(title)
          .setContentText(text)
          .setOngoing(true)
          .build()
        manager.notify(NOTIFICATION_ID, notification)
      } catch (_: Exception) { /* best effort */ }
    }

    fun stop(context: Context) {
      try {
        context.stopService(Intent(context, ExtractionForegroundService::class.java))
        val manager =
          context.getSystemService(NotificationManager::class.java)
        manager?.cancel(NOTIFICATION_ID)
      } catch (_: Exception) { /* best effort */ }
    }
  }
}
