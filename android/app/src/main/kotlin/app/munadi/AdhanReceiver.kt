package app.munadi

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Locale
import androidx.core.content.ContextCompat

/**
 * يستقبل منبه الأذان من AlarmManager ويعرض الإشعار حتى مع إغلاق التطبيق.
 * يعرض الصلاة القادمة والوقت المتبقي لها عند ظهور الإشعار.
 */
class AdhanReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_ADHAN_ALARM) return

        // علشان يكون تحديث الموقع وإعادة جدولة الأذان تلقائيًا عند فتح التطبيق بعد ظهور الأذان،
        // نضع علمًا في SharedPreferences.
        try {
            val prefs = context.applicationContext.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.edit().putBoolean("flutter.pending_location_update", true).apply()
        } catch (_: Exception) { }

        val id = intent.getIntExtra(EXTRA_ID, 0)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "أذان"
        var body = intent.getStringExtra(EXTRA_BODY) ?: "حان وقت الصلاة"
        val channelId = intent.getStringExtra(EXTRA_CHANNEL_ID) ?: MainActivity.DEFAULT_CHANNEL_ID
        val soundRaw = intent.getStringExtra(EXTRA_SOUND_RAW)
        val locationName = intent.getStringExtra(EXTRA_LOCATION_NAME)
        val nextPrayerEpochMs = intent.getLongExtra(EXTRA_NEXT_PRAYER_EPOCH_MS, 0L)
        val nextPrayerLine = intent.getStringExtra(EXTRA_NEXT_PRAYER_LINE)
        val nextPrayerNameAr = intent.getStringExtra(EXTRA_NEXT_PRAYER_NAME_AR)
        val nextPrayerTime = intent.getStringExtra(EXTRA_NEXT_PRAYER_TIME)

        if (nextPrayerEpochMs > 0L) {
            val remaining = formatRemainingAr(nextPrayerEpochMs - System.currentTimeMillis())
            body = when {
                !nextPrayerLine.isNullOrBlank() ->
                    "الصلاة القادمة: $nextPrayerLine\nالوقت المتبقي: $remaining"
                nextPrayerNameAr != null -> {
                    val timeStr = formatNextPrayerTime(context, nextPrayerEpochMs)
                    "الصلاة القادمة: $nextPrayerNameAr $timeStr\nالوقت المتبقي: $remaining"
                }
                else -> body
            }
        }

        if (!locationName.isNullOrBlank()) {
            body += "\nالموقع: $locationName"
        }

        val appContext = context.applicationContext
        val canNotify = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(appContext, android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        if (!canNotify) {
            Log.w(TAG, "AdhanReceiver: POST_NOTIFICATIONS not granted, notification not shown")
            return
        }
        if (wasJustAnnounced(appContext, title)) {
            Log.w(TAG, "AdhanReceiver: duplicate alarm ignored id=$id title=$title")
            return
        }
        try {
            cancelBackupAlarm(appContext, id)
            // تحديث إشعار "الصلاة التالية" فور وصول منبه الأذان
            // حتى لو تعذّر تشغيل صوت الأذان أو لم يكتمل تشغيله.
            MainActivity.updateNextPrayerOngoingAfterAdhan(appContext, id)
            val serviceIntent = Intent(appContext, AdhanPlaybackService::class.java).apply {
                action = ACTION_ADHAN_ALARM
                putExtra(EXTRA_ID, id)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_CHANNEL_ID, channelId)
                soundRaw?.let { putExtra(EXTRA_SOUND_RAW, it) }
                putExtra(EXTRA_NEXT_PRAYER_EPOCH_MS, nextPrayerEpochMs)
                nextPrayerLine?.let { putExtra(EXTRA_NEXT_PRAYER_LINE, it) }
                nextPrayerNameAr?.let { putExtra(EXTRA_NEXT_PRAYER_NAME_AR, it) }
                nextPrayerTime?.let { putExtra(EXTRA_NEXT_PRAYER_TIME, it) }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                appContext.startForegroundService(serviceIntent)
            } else {
                appContext.startService(serviceIntent)
            }
            markAnnounced(appContext, title)
            Log.d(TAG, "AdhanPlaybackService started: id=$id title=$title")
            // تحريك نافذة المنبهات من الجدول السنوي المحفوظ (جدولة دائمة دون فتح التطبيق).
            Thread { AdhanAlarmScheduler.reapplySaved(appContext) }.start()
        } catch (e: SecurityException) {
            Log.e(TAG, "AdhanReceiver: failed to start adhan service", e)
        }
    }

    /**
     * هل أُذّن لهذه الصلاة قبل قليل؟ يمنع تكرار الأذان مهما كان مصدر المنبه الثاني:
     * الاحتياطي، أو منبه قديم، أو إعادة حساب الوقت بفارق دقيقة بعد تحديث الموقع.
     */
    private fun wasJustAnnounced(context: Context, title: String): Boolean {
        val prefs = context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getString(KEY_LAST_TITLE, null) != title) return false
        val elapsed = System.currentTimeMillis() - prefs.getLong(KEY_LAST_AT, 0L)
        return elapsed in 0 until DUPLICATE_WINDOW_MS
    }

    private fun markAnnounced(context: Context, title: String) {
        context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_LAST_TITLE, title)
            .putLong(KEY_LAST_AT, System.currentTimeMillis())
            .apply()
    }

    /** إلغاء المنبه الاحتياطي لهذه الصلاة حتى لا يظهر إشعار مكرر بعد دقيقة */
    private fun cancelBackupAlarm(context: Context, id: Int) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = alarmIntent(context)
            for (offset in listOf(AdhanAlarmScheduler.BACKUP_OFFSET, REQUEST_CODE_BACKUP_OFFSET)) {
                val pending = PendingIntent.getBroadcast(
                    context,
                    REQUEST_CODE_BASE + AdhanAlarmScheduler.slot(id) + offset,
                    intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
                )
                pending?.let { alarmManager.cancel(it) }
            }
        } catch (_: Exception) { }
    }

    /** تنسيق وقت الصلاة القادمة حسب الإعداد (12 أو 24 ساعة) المحفوظ من Flutter. */
    private fun formatNextPrayerTime(context: Context, epochMs: Long): String {
        val prefs = context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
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
        private const val TAG = "AdhanReceiver"
        private const val KEY_LAST_TITLE = "last_adhan_title"
        private const val KEY_LAST_AT = "last_adhan_at"
        private const val DUPLICATE_WINDOW_MS = 30 * 60_000L

        /**
         * الـ Intent الأساسي لمنبه الأذان، للضبط والإلغاء معاً.
         * يجب أن يتطابقا تماماً (بما في ذلك setPackage)، وإلا لا يجد النظام المنبه فلا يُلغى.
         */
        fun alarmIntent(context: Context): Intent =
            Intent(context, AdhanReceiver::class.java).apply {
                setPackage(context.packageName)
                action = ACTION_ADHAN_ALARM
            }

        const val ACTION_ADHAN_ALARM = "app.munadi.ADHAN_ALARM"
        const val EXTRA_ID = "adhan_id"
        const val EXTRA_TITLE = "adhan_title"
        const val EXTRA_BODY = "adhan_body"
        const val EXTRA_CHANNEL_ID = "adhan_channel_id"
        const val EXTRA_SOUND_RAW = "adhan_sound_raw"
        const val EXTRA_LOCATION_NAME = "location_name"
        const val EXTRA_NEXT_PRAYER_EPOCH_MS = "next_prayer_epoch_ms"
        const val EXTRA_NEXT_PRAYER_LINE = "next_prayer_line"
        const val EXTRA_NEXT_PRAYER_NAME_AR = "next_prayer_name_ar"
        const val EXTRA_NEXT_PRAYER_TIME = "next_prayer_time"
        const val REQUEST_CODE_BASE = 1000
        /** إزاحة قديمة للمنبه الاحتياطي — تُستخدم للتنظيف فقط. القيمة الحالية في AdhanAlarmScheduler.BACKUP_OFFSET */
        const val REQUEST_CODE_BACKUP_OFFSET = 50
    }
}
