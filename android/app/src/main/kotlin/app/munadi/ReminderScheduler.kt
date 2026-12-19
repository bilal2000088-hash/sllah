package app.munadi

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONArray

/**
 * تنبيهات إضافية (قبل الأذان، تذكير سورة الكهف يوم الجمعة) عبر AlarmManager.
 *
 * تُحفظ القائمة كـ JSON لتعاد جدولتها بعد إعادة تشغيل الجهاز (عبر AdhanRescheduleWorker).
 * تستخدم AdhkarReceiver لعرض الإشعار، بنطاق معرفات خاص (600+) لا يتداخل مع الأذكار.
 */
object ReminderScheduler {
    private const val TAG = "ReminderScheduler"
    const val KEY_REMINDER_SCHEDULE = "schedule_reminders_json"
    const val CHANNEL_ID = "prayer_reminders"

    /** يحفظ القائمة الجديدة ويلغي منبهات القائمة السابقة قبل ضبطها. */
    fun saveAndApply(context: Context, json: String) {
        val prefs = context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
        prefs.getString(KEY_REMINDER_SCHEDULE, null)?.let { cancelAll(context, it) }
        prefs.edit().putString(KEY_REMINDER_SCHEDULE, json).apply()
        apply(context, json)
    }

    /** يعيد ضبط المنبهات المحفوظة (بعد إعادة التشغيل أو من العمل الدوري). */
    fun reapplySaved(context: Context) {
        val json = context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_REMINDER_SCHEDULE, null) ?: return
        apply(context, json)
    }

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "تنبيهات الصلاة", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "تنبيه قبل الأذان، وقت السحور، وتذكير سورة الكهف يوم الجمعة"
                enableVibration(true)
            }
        )
    }

    private fun apply(context: Context, json: String) {
        try {
            ensureChannel(context)
            val array = JSONArray(json)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            var count = 0
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val epochMs = obj.getLong("epochMs")
                if (epochMs <= now) continue
                val pending = pendingIntent(
                    context,
                    id = obj.getInt("id"),
                    title = obj.optString("title"),
                    body = obj.optString("body"),
                    openSurah = obj.optInt("openSurah", 0),
                    flags = PendingIntent.FLAG_UPDATE_CURRENT,
                ) ?: continue
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, epochMs, pending)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, epochMs, pending)
                }
                count++
            }
            Log.d(TAG, "Reminder alarms set: $count")
        } catch (e: Exception) {
            Log.e(TAG, "apply failed", e)
        }
    }

    private fun cancelAll(context: Context, json: String) {
        try {
            val array = JSONArray(json)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (i in 0 until array.length()) {
                val id = array.getJSONObject(i).getInt("id")
                pendingIntent(context, id, "", "", 0, PendingIntent.FLAG_NO_CREATE)?.let {
                    alarmManager.cancel(it)
                    it.cancel()
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "cancelAll failed", e)
        }
    }

    private fun pendingIntent(
        context: Context,
        id: Int,
        title: String,
        body: String,
        openSurah: Int,
        flags: Int,
    ): PendingIntent? {
        val intent = Intent(context, AdhkarReceiver::class.java).apply {
            setPackage(context.packageName)
            action = AdhkarReceiver.ACTION_ADHKAR_ALARM
            putExtra(AdhkarReceiver.EXTRA_ID, id)
            putExtra(AdhkarReceiver.EXTRA_TITLE, title)
            putExtra(AdhkarReceiver.EXTRA_BODY, body)
            putExtra(AdhkarReceiver.EXTRA_CHANNEL_ID, CHANNEL_ID)
            if (openSurah > 0) putExtra(AdhkarReceiver.EXTRA_OPEN_SURAH, openSurah)
        }
        return PendingIntent.getBroadcast(
            context, AdhkarReceiver.REQUEST_CODE_BASE + id, intent,
            PendingIntent.FLAG_IMMUTABLE or flags
        )
    }
}
