package app.munadi

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * يطبّق جدولة الأذان المحفوظة (حتى شهر) على AlarmManager.
 * المنبهات القريبة تُعيَّن بـ setAlarmClock لأعلى موثوقية، والباقي بشكل دقيق من الكاش.
 */
object AdhanAlarmScheduler {
    private const val TAG = "AdhanAlarmScheduler"

    /** نطاق معرفات الأذان المحجوز لإلغاء المنبهات القديمة دون بقايا. */
    const val MAX_ADHAN_IDS = 200

    /**
     * الجدول المحفوظ يغطي سنة كاملة؛ نفعّل منه نافذة متحركة من الصلوات القادمة فقط (≈ 12 يوماً)،
     * وتُعاد تعبئتها دورياً (WorkManager / إعادة التشغيل / بعد كل أذان) فيستمر الأذان دائماً دون فتح التطبيق.
     */
    private const val WINDOW_SIZE = 60

    /** رقم الخانة (request code) لمعرّف صلاة؛ المعرّفات متسلسلة زمنياً فلا تتصادم داخل النافذة. */
    fun slot(id: Int): Int = ((id % MAX_ADHAN_IDS) + MAX_ADHAN_IDS) % MAX_ADHAN_IDS

    /** إعادة تطبيق الجدول المحفوظ (لتحريك النافذة). */
    fun reapplySaved(context: Context) {
        val json = context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
            .getString(AdhanRescheduleWorker.KEY_SCHEDULE, null) ?: return
        try {
            applyFromJson(context, json)
        } catch (e: Exception) {
            Log.e(TAG, "reapplySaved failed", e)
        }
    }

    /** عدد الصلوات القادمة التي تُجدول كمنبه ساعة (أعلى موثوقية، دون إغراق قائمة المنبهات). */
    private const val ALARM_CLOCK_LIMIT = 14

    /** إزاحة رقم الطلب للمنبه الاحتياطي حتى لا يتداخل مع معرفات الشهر. */
    const val BACKUP_OFFSET = 10_000

    /** الإزاحة القديمة قبل توسيع الجدولة — تُلغى للتنظيف. */
    private const val LEGACY_BACKUP_OFFSET = 50

    fun applyFromJson(context: Context, json: String) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        cancelReservedRange(context, alarmManager)

        val array = JSONArray(json)
        val now = System.currentTimeMillis()
        val upcoming = ArrayList<JSONObject>(array.length())
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            if (obj.getLong("epochMs") > now) upcoming.add(obj)
        }
        upcoming.sortBy { it.getLong("epochMs") }

        var setCount = 0
        upcoming.take(WINDOW_SIZE).forEachIndexed { index, obj ->
            val useAlarmClock = index < ALARM_CLOCK_LIMIT
            setAlarm(
                context = context,
                alarmManager = alarmManager,
                id = obj.getInt("id"),
                epochMs = obj.getLong("epochMs"),
                title = obj.optString("title", "أذان"),
                body = obj.optString("body", "حان وقت الصلاة"),
                channelId = obj.optString("channelId", MainActivity.DEFAULT_CHANNEL_ID),
                soundRaw = obj.optString("soundRaw", "").takeIf { it.isNotBlank() },
                locationName = obj.optString("locationName", "").takeIf { it.isNotBlank() },
                nextPrayerEpochMs = obj.optLong("nextPrayerEpochMs", 0L),
                nextPrayerLine = obj.optString("nextPrayerLine", "").takeIf { it.isNotBlank() },
                nextPrayerNameAr = obj.optString("nextPrayerNameAr", "").takeIf { it.isNotBlank() },
                nextPrayerTime = obj.optString("nextPrayerTime", "").takeIf { it.isNotBlank() },
                useAlarmClock = useAlarmClock,
                withBackup = useAlarmClock
            )
            setCount++
        }
        Log.d(TAG, "Adhan alarms set: $setCount (from ${array.length()} in month schedule)")
    }

    fun clearAll(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        cancelReservedRange(context, alarmManager)
        context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(AdhanRescheduleWorker.KEY_SCHEDULE)
            .apply()
        Log.d(TAG, "Adhan schedule cleared")
    }

    private fun cancelReservedRange(context: Context, alarmManager: AlarmManager) {
        for (id in 0 until MAX_ADHAN_IDS) {
            cancelAlarm(context, alarmManager, AdhanReceiver.REQUEST_CODE_BASE + id)
            cancelAlarm(context, alarmManager, AdhanReceiver.REQUEST_CODE_BASE + id + BACKUP_OFFSET)
            cancelAlarm(context, alarmManager, AdhanReceiver.REQUEST_CODE_BASE + id + LEGACY_BACKUP_OFFSET)
        }
    }

    private fun cancelAlarm(context: Context, alarmManager: AlarmManager, requestCode: Int) {
        val intent = Intent(context, AdhanReceiver::class.java).apply {
            action = AdhanReceiver.ACTION_ADHAN_ALARM
        }
        val pending = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
        )
        pending?.let { alarmManager.cancel(it) }
    }

    private fun setAlarm(
        context: Context,
        alarmManager: AlarmManager,
        id: Int,
        epochMs: Long,
        title: String,
        body: String,
        channelId: String,
        soundRaw: String?,
        locationName: String?,
        nextPrayerEpochMs: Long,
        nextPrayerLine: String?,
        nextPrayerNameAr: String?,
        nextPrayerTime: String?,
        useAlarmClock: Boolean,
        withBackup: Boolean
    ) {
        val intent = Intent(context, AdhanReceiver::class.java).apply {
            setPackage(context.packageName)
            action = AdhanReceiver.ACTION_ADHAN_ALARM
            putExtra(AdhanReceiver.EXTRA_ID, id)
            putExtra(AdhanReceiver.EXTRA_TITLE, title)
            putExtra(AdhanReceiver.EXTRA_BODY, body)
            putExtra(AdhanReceiver.EXTRA_CHANNEL_ID, channelId)
            soundRaw?.let { putExtra(AdhanReceiver.EXTRA_SOUND_RAW, it) }
            locationName?.let { putExtra(AdhanReceiver.EXTRA_LOCATION_NAME, it) }
            if (nextPrayerEpochMs > 0L) {
                putExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_EPOCH_MS, nextPrayerEpochMs)
                nextPrayerLine?.takeIf { it.isNotEmpty() }?.let { putExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_LINE, it) }
                if (nextPrayerNameAr != null && nextPrayerTime != null) {
                    putExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_NAME_AR, nextPrayerNameAr)
                    putExtra(AdhanReceiver.EXTRA_NEXT_PRAYER_TIME, nextPrayerTime)
                }
            }
        }
        val pending = PendingIntent.getBroadcast(
            context,
            AdhanReceiver.REQUEST_CODE_BASE + slot(id),
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        scheduleAt(alarmManager, epochMs, pending, useAlarmClock)

        if (withBackup) {
            val backupPending = PendingIntent.getBroadcast(
                context,
                AdhanReceiver.REQUEST_CODE_BASE + slot(id) + BACKUP_OFFSET,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            scheduleAt(alarmManager, epochMs + 60_000L, backupPending, useAlarmClock)
        }
    }

    private fun scheduleAt(
        alarmManager: AlarmManager,
        epochMs: Long,
        pending: PendingIntent,
        useAlarmClock: Boolean
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                if (useAlarmClock) {
                    alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(epochMs, pending), pending)
                } else {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
                }
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (useAlarmClock) {
                alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(epochMs, pending), pending)
            } else {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
            }
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, epochMs, pending)
        }
    }
}
