package app.munadi

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat

/**
 * يستقبل منبهات الأذكار من AlarmManager ويعرض الإشعار (صباح، مساء، بعد الصلاة، نوم، استيقاظ).
 */
class AdhkarReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_ADHKAR_ALARM) return
        val id = intent.getIntExtra(EXTRA_ID, 100)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: "الأذكار"
        val body = intent.getStringExtra(EXTRA_BODY) ?: "وقت الأذكار"
        val channelId = intent.getStringExtra(EXTRA_CHANNEL_ID) ?: ADHKAR_CHANNEL_ID
        val openSurah = intent.getIntExtra(EXTRA_OPEN_SURAH, 0)

        if (channelId == ReminderScheduler.CHANNEL_ID) {
            ReminderScheduler.ensureChannel(context)
        } else {
            ensureChannel(context, channelId)
        }
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(
                PendingIntent.getActivity(
                    context, id,
                    Intent(context, MainActivity::class.java).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                        if (openSurah > 0) putExtra(MainActivity.EXTRA_OPEN_SURAH, openSurah)
                    },
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
            )
            .build()
        val appContext = context.applicationContext
        val canNotify = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(appContext, android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        if (!canNotify) return
        try {
            NotificationManagerCompat.from(appContext).notify(id, notification)
        } catch (_: SecurityException) { }
    }

    private fun ensureChannel(context: Context, channelId: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(channelId) == null) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        channelId,
                        ADHKAR_CHANNEL_NAME,
                        NotificationManager.IMPORTANCE_DEFAULT
                    ).apply {
                        description = "تذكير بأذكار الصباح والمساء وبعد الصلاة والنوم والاستيقاظ"
                        enableVibration(true)
                    }
                )
            }
        }
    }

    companion object {
        /** نطاق معرفات الأذكار المحجوز (يبدأ في Flutter من 400). */
        private val RESERVED_IDS = 400 until 450

        /** الـ Intent الأساسي لمنبه الأذكار، للضبط والإلغاء معاً (يجب أن يتطابقا، بما في ذلك setPackage). */
        fun alarmIntent(context: Context): Intent =
            Intent(context, AdhkarReceiver::class.java).apply {
                setPackage(context.packageName)
                action = ACTION_ADHKAR_ALARM
            }

        /** يلغي كل منبهات الأذكار، حتى التي لم تعد في القائمة الجديدة. */
        fun cancelAll(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (id in RESERVED_IDS) {
                PendingIntent.getBroadcast(
                    context, REQUEST_CODE_BASE + id, alarmIntent(context),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
                )?.let { alarmManager.cancel(it) }
            }
        }

        const val ACTION_ADHKAR_ALARM = "app.munadi.ADHKAR_ALARM"
        const val EXTRA_ID = "adhkar_id"
        const val EXTRA_TITLE = "adhkar_title"
        const val EXTRA_BODY = "adhkar_body"
        const val EXTRA_CHANNEL_ID = "adhkar_channel_id"
        /** رقم سورة تُفتح عند الضغط على الإشعار (مثل 18 للكهف). */
        const val EXTRA_OPEN_SURAH = "open_surah"
        const val REQUEST_CODE_BASE = 2000
        const val ADHKAR_CHANNEL_ID = "adhkar_channel"
        private const val ADHKAR_CHANNEL_NAME = "الأذكار"
    }
}
