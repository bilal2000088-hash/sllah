package app.munadi

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager

/**
 * بعد إعادة تشغيل الجهاز تُلغى منبهات AlarmManager.
 * نُشغّل مهمة واحدة لإعادة تطبيق جدولة الأذان من الكاش ثم تسجيل العمل الدوري.
 */
class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val shouldReschedule = when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> true
            else -> false
        }
        if (!shouldReschedule) return
        PrayerWidgetProvider.refresh(context)
        val work = OneTimeWorkRequestBuilder<AdhanRescheduleWorker>().build()
        WorkManager.getInstance(context).enqueue(work)
        AdhanRescheduleWorker.registerPeriodic(context)
    }
}
