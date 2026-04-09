package app.munadi

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import org.json.JSONArray
import java.util.concurrent.TimeUnit

/**
 * يعيد جدولة منبهات الأذان من الكاش كل ساعتين لزيادة موثوقية ظهور الإشعار حتى مع إغلاق التطبيق.
 */
class AdhanRescheduleWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        val ctx = applicationContext
        return try {
            val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val json = prefs.getString(KEY_SCHEDULE, null) ?: return Result.success()
            val array = JSONArray(json)
            val alarmManager = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()

            // إلغاء المنبهات السابقة ثم تعيين الجديدة
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val id = obj.getInt("id")
                cancelAlarm(ctx, id)
                cancelBackupAlarm(ctx, id)
            }

            var scheduled = 0
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val id = obj.getInt("id")
                val epochMs = obj.getLong("epochMs")
                if (epochMs <= now) continue
                val title = obj.optString("title", "أذان")
                val body = obj.optString("body", "حان وقت الصلاة")
                val channelId = obj.optString("channelId", MainActivity.DEFAULT_CHANNEL_ID)
                val locationName = obj.optString("locationName", "").takeIf { it.isNotBlank() }
                val nextEpoch = obj.optLong("nextPrayerEpochMs", 0L)
                val nextLine = obj.optString("nextPrayerLine", "").takeIf { it.isNotBlank() }
                val nextName = obj.optString("nextPrayerNameAr", "").takeIf { it.isNotBlank() }
                val nextTime = obj.optString("nextPrayerTime", "").takeIf { it.isNotBlank() }
                setAlarm(ctx, alarmManager, id, epochMs, title, body, channelId, locationName, nextEpoch, nextLine, nextName, nextTime)
                scheduled++
            }
            Log.d(TAG, "Adhan rescheduled: $scheduled alarms")

            val adhkarJson = prefs.getString(KEY_ADHKAR_SCHEDULE, null)
            if (adhkarJson != null) {
                val adhkarArray = JSONArray(adhkarJson)
                for (i in 0 until adhkarArray.length()) {
                    val obj = adhkarArray.getJSONObject(i)
                    cancelAdhkarAlarm(ctx, obj.getInt("id"))
                }
                var adhkarCount = 0
                for (i in 0 until adhkarArray.length()) {
                    val obj = adhkarArray.getJSONObject(i)
                    val id = obj.getInt("id")
                    val epochMs = obj.getLong("epochMs")
                    if (epochMs <= now) continue
                    val title = obj.optString("title", "الأذكار")
                    val body = obj.optString("body", "وقت الأذكار")
                    val channelId = obj.optString("channelId", AdhkarReceiver.ADHKAR_CHANNEL_ID)
                    setAdhkarAlarm(ctx, alarmManager, id, epochMs, title, body, channelId)
                    adhkarCount++
                }
                Log.d(TAG, "Adhkar rescheduled: $adhkarCount alarms")
            }

            Result.success()
        } catch (e: Exception) {
            Log.e(TAG, "Adhan reschedule failed", e)
            Result.retry()
        }
    }

    private fun cancelAdhkarAlarm(context: Context, id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AdhkarReceiver::class.java).apply { action = AdhkarReceiver.ACTION_ADHKAR_ALARM }
        val pending = PendingIntent.getBroadcast(
            context, AdhkarReceiver.REQUEST_CODE_BASE + id, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
        )
        pending?.let { alarmManager.cancel(it) }
    }

    private fun setAdhkarAlarm(
        context: Context,
        alarmManager: AlarmManager,
        id: Int,
        epochMs: Long,
        title: String,
        body: String,
        channelId: String
    ) {
        val intent = Intent(context, AdhkarReceiver::class.java).apply {
            setPackage(context.packageName)
            action = AdhkarReceiver.ACTION_ADHKAR_ALARM
            putExtra(AdhkarReceiver.EXTRA_ID, id)
            putExtra(AdhkarReceiver.EXTRA_TITLE, title)
            putExtra(AdhkarReceiver.EXTRA_BODY, body)
            putExtra(AdhkarReceiver.EXTRA_CHANNEL_ID, channelId)
        }
        val pending = PendingIntent.getBroadcast(
            context, AdhkarReceiver.REQUEST_CODE_BASE + id, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(epochMs, pending), pending)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(epochMs, pending), pending)
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, epochMs, pending)
        }
    }

    private fun cancelAlarm(context: Context, id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AdhanReceiver::class.java).apply { action = AdhanReceiver.ACTION_ADHAN_ALARM }
        val pending = PendingIntent.getBroadcast(
            context, AdhanReceiver.REQUEST_CODE_BASE + id, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
        )
        pending?.let { alarmManager.cancel(it) }
    }

    private fun cancelBackupAlarm(context: Context, id: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AdhanReceiver::class.java).apply { action = AdhanReceiver.ACTION_ADHAN_ALARM }
        val pending = PendingIntent.getBroadcast(
            context, AdhanReceiver.REQUEST_CODE_BASE + id + AdhanReceiver.REQUEST_CODE_BACKUP_OFFSET, intent,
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
        locationName: String? = null,
        nextPrayerEpochMs: Long = 0L,
        nextPrayerLine: String? = null,
        nextPrayerNameAr: String? = null,
        nextPrayerTime: String? = null
    ) {
        val intent = Intent(context, AdhanReceiver::class.java).apply {
            setPackage(context.packageName)
            action = AdhanReceiver.ACTION_ADHAN_ALARM
            putExtra(AdhanReceiver.EXTRA_ID, id)
            putExtra(AdhanReceiver.EXTRA_TITLE, title)
            putExtra(AdhanReceiver.EXTRA_BODY, body)
            putExtra(AdhanReceiver.EXTRA_CHANNEL_ID, channelId)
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
            AdhanReceiver.REQUEST_CODE_BASE + id,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(epochMs, pending),
                    pending
                )
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(epochMs, pending),
                pending
            )
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, epochMs, pending)
        }
        val backupMs = epochMs + 60_000L
        val backupPending = PendingIntent.getBroadcast(
            context, AdhanReceiver.REQUEST_CODE_BASE + id + AdhanReceiver.REQUEST_CODE_BACKUP_OFFSET, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(backupMs, backupPending), backupPending)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, backupMs, backupPending)
            }
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(backupMs, backupPending), backupPending)
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, backupMs, backupPending)
        }
    }

    companion object {
        private const val TAG = "AdhanRescheduleWorker"
        const val PREFS_NAME = "adhan_schedule"
        const val KEY_SCHEDULE = "schedule_json"
        const val KEY_TIME_FORMAT_24 = "time_format_24"
        const val KEY_ADHAN_VOLUME = "adhan_volume"
        const val KEY_ADHKAR_SCHEDULE = "schedule_adhkar_json"
        const val WORK_NAME = "adhan_reschedule"

        /** تسجيل مهمة دورية كل ساعتين لإعادة جدولة الأذان وزيادة الموثوقية. */
        fun registerPeriodic(context: Context) {
            val request = PeriodicWorkRequestBuilder<AdhanRescheduleWorker>(2, TimeUnit.HOURS)
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.KEEP,
                request
            )
        }
    }
}

