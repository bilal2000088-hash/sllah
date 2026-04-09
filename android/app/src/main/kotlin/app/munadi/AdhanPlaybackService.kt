package app.munadi

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.res.AssetFileDescriptor
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.text.SimpleDateFormat
import java.util.Locale

/**
 * يشغّل صوت الأذان حسب نسبة الصوت المحفوظة في الإعدادات، ويعرض إشعار الأذان (بدون صوت من القناة).
 */
class AdhanPlaybackService : Service() {

    private var mediaPlayer: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action != AdhanReceiver.ACTION_ADHAN_ALARM) {
            stopSelf(startId)
            return START_NOT_STICKY
        }
        val id = intent.getIntExtra(AdhanReceiver.EXTRA_ID, 0)
        var title = intent.getStringExtra(AdhanReceiver.EXTRA_TITLE) ?: "أذان"
        var body = intent.getStringExtra(AdhanReceiver.EXTRA_BODY) ?: "حان وقت الصلاة"
        val channelId = intent.getStringExtra(AdhanReceiver.EXTRA_CHANNEL_ID) ?: MainActivity.DEFAULT_CHANNEL_ID
        val nextPrayerEpochMs = intent.getLongExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_EPOCH_MS, 0L)
        val nextPrayerLine = intent.getStringExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_LINE)
        val nextPrayerNameAr = intent.getStringExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_NAME_AR)
        val nextPrayerTime = intent.getStringExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_TIME)

        if (nextPrayerEpochMs > 0L) {
            val remaining = formatRemainingAr(nextPrayerEpochMs - System.currentTimeMillis())
            body = when {
                !nextPrayerLine.isNullOrBlank() ->
                    "الصلاة القادمة: $nextPrayerLine\nالوقت المتبقي: $remaining"
                nextPrayerNameAr != null -> {
                    val timeStr = formatNextPrayerTime(nextPrayerEpochMs)
                    "الصلاة القادمة: $nextPrayerNameAr $timeStr\nالوقت المتبقي: $remaining"
                }
                else -> body
            }
        }

        ensurePlaybackChannel()
        val notification = buildNotification(title, body)
        startForeground(NOTIFICATION_ID, notification)

        val volume = applicationContext.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
            .getFloat(AdhanRescheduleWorker.KEY_ADHAN_VOLUME, 1f)
            .coerceIn(0f, 1f)

        if (channelId.endsWith("_silent")) {
            MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
            stopForeground(STOP_FOREGROUND_DETACH)
            stopSelf(startId)
            return START_NOT_STICKY
        }

        val resId = resources.getIdentifier(channelId, "raw", packageName)
        if (resId == 0) {
            // If res/raw doesn't contain the file, try Flutter assets as fallback.
            // This expects: assets/sounds/<channelId>.mp3 in pubspec.
            val assetKey = "assets/sounds/$channelId.mp3"
            val afd: AssetFileDescriptor? = try {
                assets.openFd("flutter_assets/$assetKey")
            } catch (e: Exception) {
                Log.w(TAG, "AdhanPlaybackService: no res/raw and no Flutter asset ($assetKey).", e)
                null
            }

            if (afd == null) {
                MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf(startId)
                return START_NOT_STICKY
            }

            try {
                mediaPlayer = MediaPlayer().apply {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    setVolume(volume, volume)
                    prepareAsync()
                    setOnPreparedListener { start() }
                    setOnCompletionListener {
                        try { afd.close() } catch (_: Exception) { }
                        release()
                        mediaPlayer = null
                        MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
                        stopForeground(STOP_FOREGROUND_REMOVE)
                        stopSelf(startId)
                    }
                    setOnErrorListener { _, what, _ ->
                        Log.e(TAG, "AdhanPlaybackService: MediaPlayer error what=$what (asset fallback)")
                        try { afd.close() } catch (_: Exception) { }
                        release()
                        mediaPlayer = null
                        MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
                        stopForeground(STOP_FOREGROUND_REMOVE)
                        stopSelf(startId)
                        true
                    }
                }
            } catch (e: Exception) {
                try { afd.close() } catch (_: Exception) { }
                Log.e(TAG, "AdhanPlaybackService: failed to create MediaPlayer (asset fallback)", e)
                MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf(startId)
            }

            return START_NOT_STICKY
        }

        try {
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(applicationContext, android.net.Uri.parse("android.resource://$packageName/$resId"))
                setVolume(volume, volume)
                prepareAsync()
                setOnPreparedListener { start() }
                setOnCompletionListener {
                    release()
                    mediaPlayer = null
                    MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf(startId)
                }
                setOnErrorListener { _, what, _ ->
                    Log.e(TAG, "AdhanPlaybackService: MediaPlayer error what=$what")
                    release()
                    mediaPlayer = null
                    MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf(startId)
                    true
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "AdhanPlaybackService: failed to create MediaPlayer", e)
            MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf(startId)
        }

        return START_NOT_STICKY
    }

    override fun onDestroy() {
        try {
            mediaPlayer?.release()
        } catch (_: Exception) { }
        mediaPlayer = null
        super.onDestroy()
    }

    private fun ensurePlaybackChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID_PLAYBACK) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID_PLAYBACK,
                    MainActivity.DEFAULT_CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "إشعارات الأذان"
                    enableVibration(true)
                    setSound(null, null)
                    setLockscreenVisibility(android.app.Notification.VISIBILITY_PUBLIC)
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    private fun buildNotification(title: String, body: String): android.app.Notification {
        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val updateLocationIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.EXTRA_ACTION_UPDATE_LOCATION, true)
        }
        return NotificationCompat.Builder(this, CHANNEL_ID_PLAYBACK)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setContentIntent(
                PendingIntent.getActivity(
                    this, 0, openAppIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
            )
            .addAction(
                android.R.drawable.ic_menu_mylocation,
                getString(R.string.notification_action_update_location),
                PendingIntent.getActivity(
                    this, 2000, updateLocationIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
            )
            .build()
    }

    private fun formatNextPrayerTime(epochMs: Long): String {
        val prefs = getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
        val use24 = prefs.getBoolean(AdhanRescheduleWorker.KEY_TIME_FORMAT_24, false)
        val date = java.util.Date(epochMs)
        val pattern = if (use24) "HH:mm" else "h:mm a"
        val locale = if (use24) Locale.getDefault() else Locale("ar")
        return SimpleDateFormat(pattern, locale).format(date)
    }

    private fun formatRemainingAr(remainingMs: Long): String {
        if (remainingMs <= 0) return "حان وقت الصلاة"
        val totalMinutes = (remainingMs / (1000 * 60)).toInt()
        val minutes = totalMinutes % 60
        val hours = totalMinutes / 60
        return when {
            hours == 0 && minutes < 1 -> "حان وقت الصلاة"
            hours == 0 && minutes == 1 -> "يتبقى دقيقة واحدة"
            hours == 0 && minutes == 2 -> "يتبقى دقيقتان"
            hours == 0 && minutes <= 10 -> "يتبقى $minutes دقائق"
            hours == 0 -> "يتبقى $minutes دقيقة"
            hours == 1 && minutes == 0 -> "يتبقى ساعة واحدة"
            hours == 1 && minutes > 0 -> "يتبقى ساعة و $minutes دقيقة"
            hours == 2 && minutes == 0 -> "يتبقى ساعتان"
            hours == 2 && minutes > 0 -> "يتبقى ساعتان و $minutes دقيقة"
            hours <= 10 && minutes == 0 -> "يتبقى $hours ساعات"
            hours <= 10 && minutes > 0 -> "يتبقى $hours ساعات و $minutes دقيقة"
            else -> "يتبقى $hours ساعة و $minutes دقيقة"
        }
    }

    companion object {
        private const val TAG = "AdhanPlaybackService"
        const val CHANNEL_ID_PLAYBACK = "adhan_playback"
        private const val NOTIFICATION_ID = 1
    }
}
