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
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val work = OneTimeWorkRequestBuilder<AdhanRescheduleWorker>().build()
        WorkManager.getInstance(context).enqueue(work)
        AdhanRescheduleWorker.registerPeriodic(context)
    }
}
