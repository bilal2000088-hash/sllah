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
 * يعيد تطبيق جدولة الأذان من كاش الشهر كل ساعتين،
 * ويرقّي الصلوات القادمة إلى setAlarmClock لزيادة الموثوقية حتى مع إغلاق التطبيق.
 */
class AdhanRescheduleWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        val ctx = applicationContext
        return try {
            val prefs = ctx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val json = prefs.getString(KEY_SCHEDULE, null)
            if (json != null) {
                AdhanAlarmScheduler.applyFromJson(ctx, json)
            }

            val alarmManager = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()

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

            ReminderScheduler.reapplySaved(ctx)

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
