package app.munadi

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.res.AssetFileDescriptor
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import java.text.SimpleDateFormat
import java.util.Locale

/**
 * يشغّل صوت الأذان حسب نسبة الصوت المحفوظة في الإعدادات، ويعرض إشعار الأذان (بدون صوت من القناة).
 * يدعم زر «إيقاف الأذان» في الإشعار، وإيقاف التشغيل عند كتم مستوى صوت تيار الإشعار/المنبّه (أزرار الصوت الجانبية).
 */
class AdhanPlaybackService : Service() {

    private var mediaPlayer: MediaPlayer? = null
    private val volumeHandler = Handler(Looper.getMainLooper())
    private var volumePollRunnable: Runnable? = null

    /** معرف إشعار الأذان الحالي (للمزامنة مع جدولة Flutter). */
    private var currentAdhanId: Int = 0
    /** تيارات الصوت التي نراقبها (مستوى 0 = كتم → إيقاف الأذان). */
    private val watchedStreamTypes = mutableListOf<Int>()

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP_ADHAN -> {
                val id = intent.getIntExtra(AdhanReceiver.EXTRA_ID, currentAdhanId)
                stopAdhanPlayback(advanceNextPrayer = true, adhanId = id)
                stopSelf()
                return START_NOT_STICKY
            }
            AdhanReceiver.ACTION_ADHAN_ALARM -> {
                // إيقاف أي تشغيل سابق دون تحديث «الصلاة التالية» (استبدال منبه).
                stopAdhanPlayback(advanceNextPrayer = false, adhanId = null)
                return handleAdhanAlarm(intent, startId)
            }
            else -> {
                stopSelf(startId)
                return START_NOT_STICKY
            }
        }
    }

    private fun handleAdhanAlarm(intent: Intent, startId: Int): Int {
        currentAdhanId = intent.getIntExtra(AdhanReceiver.EXTRA_ID, 0)
        var title = intent.getStringExtra(AdhanReceiver.EXTRA_TITLE) ?: "أذان"
        var body = intent.getStringExtra(AdhanReceiver.EXTRA_BODY) ?: "حان وقت الصلاة"
        val channelId = intent.getStringExtra(AdhanReceiver.EXTRA_CHANNEL_ID) ?: MainActivity.DEFAULT_CHANNEL_ID
        val soundRaw = intent.getStringExtra(AdhanReceiver.EXTRA_SOUND_RAW)
        val nextPrayerEpochMs = intent.getLongExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_EPOCH_MS, 0L)
        val nextPrayerLine = intent.getStringExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_LINE)
        val nextPrayerNameAr = intent.getStringExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_NAME_AR)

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
        startForeground(NOTIFICATION_ID, buildNotification(title, body, currentAdhanId))

        val volume = applicationContext.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
            .getFloat(AdhanRescheduleWorker.KEY_ADHAN_VOLUME, 1f)
            .coerceIn(0f, 1f)

        if (channelId.endsWith("_silent")) {
            MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, currentAdhanId)
            stopForeground(STOP_FOREGROUND_DETACH)
            stopSelf(startId)
            return START_NOT_STICKY
        }

        val soundName = soundRaw?.takeIf { it.isNotBlank() } ?: channelId
        val resId = resources.getIdentifier(soundName, "raw", packageName)
        if (resId == 0) {
            val assetKey = "assets/sounds/$soundName.mp3"
            val afd: AssetFileDescriptor? = try {
                assets.openFd("flutter_assets/$assetKey")
            } catch (e: Exception) {
                Log.w(TAG, "AdhanPlaybackService: no res/raw and no Flutter asset ($assetKey).", e)
                null
            }

            if (afd == null) {
                playFallbackAlarmTone(startId, volume)
                return START_NOT_STICKY
            }

            try {
                val usage = AudioAttributes.USAGE_NOTIFICATION
                val streams = streamsForUsage(usage)
                mediaPlayer = MediaPlayer().apply {
                    setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(usage)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    setVolume(volume, volume)
                    prepareAsync()
                    setOnPreparedListener {
                        start()
                        startVolumePoll(streams)
                    }
                    setOnCompletionListener {
                        try { afd.close() } catch (_: Exception) { }
                        onPlaybackFinished(startId)
                    }
                    setOnErrorListener { _, what, _ ->
                        Log.e(TAG, "AdhanPlaybackService: MediaPlayer error what=$what (asset fallback)")
                        try { afd.close() } catch (_: Exception) { }
                        onPlaybackError(startId)
                        true
                    }
                }
            } catch (e: Exception) {
                try { afd.close() } catch (_: Exception) { }
                Log.e(TAG, "AdhanPlaybackService: failed to create MediaPlayer (asset fallback)", e)
                playFallbackAlarmTone(startId, volume)
            }

            return START_NOT_STICKY
        }

        try {
            val usage = AudioAttributes.USAGE_NOTIFICATION
            val streams = streamsForUsage(usage)
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(usage)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(applicationContext, android.net.Uri.parse("android.resource://$packageName/$resId"))
                setVolume(volume, volume)
                prepareAsync()
                setOnPreparedListener {
                    start()
                    startVolumePoll(streams)
                }
                setOnCompletionListener {
                    onPlaybackFinished(startId)
                }
                setOnErrorListener { _, what, _ ->
                    Log.e(TAG, "AdhanPlaybackService: MediaPlayer error what=$what")
                    onPlaybackError(startId)
                    true
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "AdhanPlaybackService: failed to create MediaPlayer", e)
            playFallbackAlarmTone(startId, volume)
        }

        return START_NOT_STICKY
    }

    private fun onPlaybackFinished(startId: Int) {
        releaseMediaPlayerOnly()
        stopVolumePoll()
        MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, currentAdhanId)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf(startId)
    }

    private fun onPlaybackError(startId: Int) {
        releaseMediaPlayerOnly()
        stopVolumePoll()
        MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, currentAdhanId)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf(startId)
    }

    /**
     * أندرويد لا يمرّر أحداث أزرار الصوت إلى [Service] في الخلفية.
     * نراقب مستوى تيار/تيارات الصوت المناسبة؛ عند الكتم (مستوى 0) نوقف الأذان.
     */
    private fun streamsForUsage(usage: Int): List<Int> {
        val primary = when (usage) {
            AudioAttributes.USAGE_ALARM -> AudioManager.STREAM_ALARM
            AudioAttributes.USAGE_NOTIFICATION,
            AudioAttributes.USAGE_NOTIFICATION_EVENT,
            AudioAttributes.USAGE_NOTIFICATION_RINGTONE -> AudioManager.STREAM_NOTIFICATION
            else -> AudioManager.STREAM_MUSIC
        }
        // تيار واحد فقط: أزرار الصوت الجانبية تغيّر تيار الإشعار أو المنبّه حسب نوع التشغيل.
        return listOf(primary)
    }

    private fun startVolumePoll(streamTypes: List<Int>) {
        stopVolumePoll()
        watchedStreamTypes.clear()
        watchedStreamTypes.addAll(streamTypes.distinct())
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        volumePollRunnable = object : Runnable {
            override fun run() {
                val playing = try {
                    mediaPlayer?.isPlaying == true
                } catch (_: Exception) {
                    false
                }
                if (!playing) {
                    stopVolumePoll()
                    return
                }
                var streamMuted = false
                for (st in watchedStreamTypes) {
                    val maxV = am.getStreamMaxVolume(st)
                    if (maxV <= 0) continue
                    val cur = am.getStreamVolume(st)
                    if (cur <= 0) {
                        streamMuted = true
                        break
                    }
                }
                if (streamMuted) {
                    Log.d(TAG, "Adhan stopped: hardware volume / stream muted")
                    stopAdhanPlayback(advanceNextPrayer = true, adhanId = currentAdhanId)
                    stopSelf()
                    return
                }
                volumeHandler.postDelayed(this, VOLUME_POLL_INTERVAL_MS)
            }
        }
        volumeHandler.postDelayed(volumePollRunnable!!, VOLUME_POLL_INTERVAL_MS)
    }

    private fun stopVolumePoll() {
        volumePollRunnable?.let { volumeHandler.removeCallbacks(it) }
        volumePollRunnable = null
        watchedStreamTypes.clear()
    }

    private fun playFallbackAlarmTone(startId: Int, appVolume: Float) {
        val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

        if (alarmUri == null) {
            MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, currentAdhanId)
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf(startId)
            return
        }

        val usage = AudioAttributes.USAGE_ALARM
        val streams = streamsForUsage(usage)
        try {
            mediaPlayer = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(usage)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(applicationContext, alarmUri)
                setVolume(appVolume, appVolume)
                prepareAsync()
                setOnPreparedListener {
                    start()
                    startVolumePoll(streams)
                }
                setOnCompletionListener {
                    onPlaybackFinished(startId)
                }
                setOnErrorListener { _, what, _ ->
                    Log.e(TAG, "AdhanPlaybackService: fallback alarm tone error what=$what")
                    onPlaybackError(startId)
                    true
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "AdhanPlaybackService: failed to play fallback alarm tone", e)
            MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, currentAdhanId)
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf(startId)
        }
    }

    private fun releaseMediaPlayerOnly() {
        try {
            mediaPlayer?.release()
        } catch (_: Exception) { }
        mediaPlayer = null
    }

    /**
     * @param advanceNextPrayer إذا true يُحدَّث إشعار الصلاة التالية (إيقاف يدوي أو انتهاء أو كتم بالصوت).
     */
    private fun stopAdhanPlayback(advanceNextPrayer: Boolean, adhanId: Int?) {
        stopVolumePoll()
        releaseMediaPlayerOnly()
        val id = adhanId ?: currentAdhanId
        if (advanceNextPrayer && id != 0) {
            MainActivity.updateNextPrayerOngoingAfterAdhan(applicationContext, id)
        }
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) { }
    }

    override fun onDestroy() {
        stopVolumePoll()
        releaseMediaPlayerOnly()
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

    private fun buildNotification(title: String, body: String, adhanId: Int): android.app.Notification {
        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val updateLocationIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.EXTRA_ACTION_UPDATE_LOCATION, true)
        }
        val stopIntent = Intent(this, AdhanPlaybackService::class.java).apply {
            action = ACTION_STOP_ADHAN
            putExtra(AdhanReceiver.EXTRA_ID, adhanId)
        }
        val stopPending = PendingIntent.getService(
            this,
            REQUEST_CODE_STOP_ADHAN,
            stopIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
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
                android.R.drawable.ic_media_pause,
                getString(R.string.notification_action_stop_adhan),
                stopPending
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
        const val ACTION_STOP_ADHAN = "app.munadi.ACTION_STOP_ADHAN"
        private const val REQUEST_CODE_STOP_ADHAN = 3001
        private const val VOLUME_POLL_INTERVAL_MS = 250L
    }
}
