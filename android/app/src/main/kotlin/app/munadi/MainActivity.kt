package app.munadi

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MainActivity : FlutterActivity() {

    companion object {
        private const val TAG = "MainActivity"
        private const val REQUEST_CODE_POST_NOTIFICATIONS = 3300
        private const val CHANNEL_ADHAN = "app.munadi/adhan"
        /** معرف القناة الافتراضية (يُستخدم أيضاً في Flutter و AdhanReceiver) */
        internal const val DEFAULT_CHANNEL_ID = "adhan_makkah"
        internal const val DEFAULT_CHANNEL_NAME = "الأذان"
        /** معرف إشعار «الصلاة التالية» الدائم */
        const val NOTIFICATION_ID_NEXT_PRAYER = 500
        /** قناة إشعار الصلاة التالية (بدون صوت أذان — الصوت فقط مع إشعار وقت الصلاة). */
        const val CHANNEL_ID_NEXT_PRAYER = "next_prayer"
        /** إجراء من إشعار الأذان: فتح التطبيق وتحديث الموقع وإعادة جدولة الأذان */
        const val EXTRA_ACTION_UPDATE_LOCATION = "update_location"
        /** مفتاح يُحفظ في Flutter SharedPreferences ليقوم Flutter بتحديث الموقع عند العودة */
        private const val PREF_PENDING_LOCATION_UPDATE = "pending_location_update"
        private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"

        /** إشعار دائم يعرض الصلاة التالية (بدون تشغيل صوت الأذان). */
        @JvmStatic
        fun showNextPrayerOngoingNotification(context: Context, nextName: String, nextTime: String) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                if (ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
            }
            val channelId = CHANNEL_ID_NEXT_PRAYER
            val contentText = "$nextName $nextTime"
            val notification = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle("الصلاة التالية")
                .setContentText(contentText)
                // ليس إشعاراً دائماً: يظهر مرة ثم يمكن إخفاؤه/يزول تلقائياً.
                .setOngoing(false)
                .setAutoCancel(true)
                // يختفي تلقائياً بعد 20 دقيقة
                .setTimeoutAfter(20 * 60 * 1000L)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setContentIntent(
                    PendingIntent.getActivity(
                        context, 0,
                        Intent(context, MainActivity::class.java).apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP },
                        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                    )
                )
                .build()
            try {
                NotificationManagerCompat.from(context).notify(NOTIFICATION_ID_NEXT_PRAYER, notification)
            } catch (_: SecurityException) { }
        }

        /** يحدّث إشعار «الصلاة التالية» بعد ظهور أذان (يُستدعى من AdhanReceiver). */
        @JvmStatic
        fun updateNextPrayerOngoingAfterAdhan(context: Context, currentId: Int) {
            try {
                val prefs = context.getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
                val json = prefs.getString(AdhanRescheduleWorker.KEY_SCHEDULE, null) ?: return
                val array = JSONArray(json)
                var currentIndex = -1
                for (i in 0 until array.length()) {
                    if (array.getJSONObject(i).getInt("id") == currentId) {
                        currentIndex = i
                        break
                    }
                }
                val nextIndex = currentIndex + 1
                if (nextIndex >= array.length()) return
                val obj = array.getJSONObject(nextIndex)
                val title = obj.optString("title", "أذان")
                val name = title.removePrefix("أذان ").ifEmpty { "الصلاة" }
                val epochMs = obj.getLong("epochMs")
                val timeStr = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(epochMs))
                showNextPrayerOngoingNotification(context, name, timeStr)
            } catch (_: Exception) { }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_ADHAN).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveAndScheduleAdhan" -> {
                    val json = call.argument<String>("schedule")
                    val timeFormat24 = call.argument<Boolean>("timeFormat24") ?: false
                    val volume = (call.argument<Number>("volume"))?.toFloat()?.coerceIn(0f, 1f) ?: 1f
                    if (json != null) {
                        saveAndScheduleAdhan(json, timeFormat24, volume)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "saveAndScheduleAdhkar" -> {
                    val json = call.argument<String>("schedule")
                    if (json != null) {
                        saveAndScheduleAdhkar(json)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        handleUpdateLocationIntent(intent)
        createDefaultNotificationChannel()
        createAdhkarNotificationChannel()
        createNextPrayerChannel()
        window.decorView.post { buildNotificationPermissionRequest() }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleUpdateLocationIntent(intent)
    }

    /** إذا فُتح التطبيق من زر «تحديث الموقع» في الإشعار، نحفظ علمًا ليقوم Flutter بتحديث الموقع وإعادة الجدولة. */
    private fun handleUpdateLocationIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_ACTION_UPDATE_LOCATION, false) == true) {
            intent.removeExtra(EXTRA_ACTION_UPDATE_LOCATION)
            applicationContext.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(PREF_PENDING_LOCATION_UPDATE, true)
                .apply()
        }
    }

    /** حفظ جدولة الأذان في الكاش وتعيين المنبهات وتسجيل WorkManager وإظهار إشعار «الصلاة التالية» الدائم. */
    private fun saveAndScheduleAdhan(json: String, timeFormat24: Boolean = false, volume: Float = 1f) {
        val prefs = getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putString(AdhanRescheduleWorker.KEY_SCHEDULE, json)
            .putBoolean(AdhanRescheduleWorker.KEY_TIME_FORMAT_24, timeFormat24)
            .putFloat(AdhanRescheduleWorker.KEY_ADHAN_VOLUME, volume)
            .apply()
        applyScheduleFromJson(json)
        AdhanRescheduleWorker.registerPeriodic(applicationContext)
        // لا نظهر إشعار "الصلاة التالية" من الجدولة مباشرة.
        // سيظهر مرة واحدة بعد كل صلاة عبر AdhanReceiver.
    }

    private fun applyScheduleFromJson(json: String) {
        try {
            val array = JSONArray(json)
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val id = obj.getInt("id")
                cancelAdhanAlarm(id)
            }
            var setCount = 0
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val id = obj.getInt("id")
                val epochMs = obj.getLong("epochMs")
                if (epochMs <= now) continue
                val title = obj.optString("title", "أذان")
                val body = obj.optString("body", "حان وقت الصلاة")
                val channelId = obj.optString("channelId", DEFAULT_CHANNEL_ID)
                val locationName = obj.optString("locationName", "").takeIf { it.isNotBlank() }
                val nextEpoch = obj.optLong("nextPrayerEpochMs", 0L)
                val nextLine = obj.optString("nextPrayerLine", "").takeIf { it.isNotBlank() }
                val nextName = obj.optString("nextPrayerNameAr", "").takeIf { it.isNotBlank() }
                val nextTime = obj.optString("nextPrayerTime", "").takeIf { it.isNotBlank() }
                setAdhanAlarm(
                    alarmManager,
                    id,
                    epochMs,
                    title,
                    body,
                    channelId,
                    locationName,
                    nextEpoch,
                    nextLine,
                    nextName,
                    nextTime
                )
                setCount++
            }
            Log.d(TAG, "Adhan alarms set: $setCount (from ${array.length()} in schedule)")
        } catch (e: Exception) {
            Log.e(TAG, "applyScheduleFromJson failed", e)
        }
    }

    private fun cancelAdhanAlarm(id: Int) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (requestCode in listOf(AdhanReceiver.REQUEST_CODE_BASE + id, AdhanReceiver.REQUEST_CODE_BASE + id + AdhanReceiver.REQUEST_CODE_BACKUP_OFFSET)) {
            val intent = Intent(this, AdhanReceiver::class.java).apply { action = AdhanReceiver.ACTION_ADHAN_ALARM }
            val pending = PendingIntent.getBroadcast(
                this, requestCode, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
            )
            pending?.let { alarmManager.cancel(it) }
        }
    }

    private fun setAdhanAlarm(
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
        val intent = Intent(this, AdhanReceiver::class.java).apply {
            setPackage(packageName)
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
            this, AdhanReceiver.REQUEST_CODE_BASE + id, intent,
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
        val backupMs = epochMs + 60_000L
        val backupPending = PendingIntent.getBroadcast(
            this, AdhanReceiver.REQUEST_CODE_BASE + id + AdhanReceiver.REQUEST_CODE_BACKUP_OFFSET, intent,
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

    /** حفظ جدولة الأذكار وتعيين المنبهات. */
    private fun saveAndScheduleAdhkar(json: String) {
        val prefs = getSharedPreferences(AdhanRescheduleWorker.PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putString(AdhanRescheduleWorker.KEY_ADHKAR_SCHEDULE, json).apply()
        applyAdhkarScheduleFromJson(json)
    }

    private fun applyAdhkarScheduleFromJson(json: String) {
        try {
            val array = JSONArray(json)
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val id = obj.getInt("id")
                cancelAdhkarAlarm(id)
            }
            var setCount = 0
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val id = obj.getInt("id")
                val epochMs = obj.getLong("epochMs")
                if (epochMs <= now) continue
                val title = obj.optString("title", "الأذكار")
                val body = obj.optString("body", "وقت الأذكار")
                val channelId = obj.optString("channelId", AdhkarReceiver.ADHKAR_CHANNEL_ID)
                setAdhkarAlarm(alarmManager, id, epochMs, title, body, channelId)
                setCount++
            }
            Log.d(TAG, "Adhkar alarms set: $setCount")
        } catch (e: Exception) {
            Log.e(TAG, "applyAdhkarScheduleFromJson failed", e)
        }
    }

    private fun cancelAdhkarAlarm(id: Int) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, AdhkarReceiver::class.java).apply { action = AdhkarReceiver.ACTION_ADHKAR_ALARM }
        val pending = PendingIntent.getBroadcast(
            this, AdhkarReceiver.REQUEST_CODE_BASE + id, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_NO_CREATE
        )
        pending?.let { alarmManager.cancel(it) }
    }

    private fun setAdhkarAlarm(
        alarmManager: AlarmManager,
        id: Int,
        epochMs: Long,
        title: String,
        body: String,
        channelId: String
    ) {
        val intent = Intent(this, AdhkarReceiver::class.java).apply {
            setPackage(packageName)
            action = AdhkarReceiver.ACTION_ADHKAR_ALARM
            putExtra(AdhkarReceiver.EXTRA_ID, id)
            putExtra(AdhkarReceiver.EXTRA_TITLE, title)
            putExtra(AdhkarReceiver.EXTRA_BODY, body)
            putExtra(AdhkarReceiver.EXTRA_CHANNEL_ID, channelId)
        }
        val pending = PendingIntent.getBroadcast(
            this, AdhkarReceiver.REQUEST_CODE_BASE + id, intent,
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

    /** (قديم) كان يعرض إشعار «الصلاة التالية» الدائم من الجدولة. لم يعد يُستخدم. */
    private fun showNextPrayerOngoingFromSchedule(context: Context, json: String) {
        try {
            val array = JSONArray(json)
            val now = System.currentTimeMillis()
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val epochMs = obj.getLong("epochMs")
                if (epochMs <= now) continue
                val title = obj.optString("title", "أذان")
                val name = title.removePrefix("أذان ").ifEmpty { "الصلاة" }
                val timeStr = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(epochMs))
                MainActivity.showNextPrayerOngoingNotification(context, name, timeStr)
                return
            }
        } catch (_: Exception) { }
    }

    /**
     * ينشئ قناة إشعارات افتراضية (أندرويد 8+).
     * بدون قناة قد لا يظهر التطبيق في قائمة تطبيقات إشعارات النظام.
     * إعدادات القناة مستوحاة من تطبيقات تعرض إشعارات بشكل موثوق (ظهور على شاشة القفل، إضاءة، وضوح).
     */
    private fun createDefaultNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                DEFAULT_CHANNEL_ID,
                DEFAULT_CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "إشعارات الأذان عند وقت كل صلاة"
                setShowBadge(true)
                setLockscreenVisibility(Notification.VISIBILITY_PUBLIC)
                enableLights(true)
                lightColor = 0xFF4CAF50.toInt()
                enableVibration(true)
                val resId = resources.getIdentifier(DEFAULT_CHANNEL_ID, "raw", packageName)
                if (resId != 0) {
                    val soundUri = Uri.parse("android.resource://$packageName/$resId")
                    setSound(soundUri, AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build())
                }
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    private fun createAdhkarNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                AdhkarReceiver.ADHKAR_CHANNEL_ID,
                "الأذكار",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "تذكير بأذكار الصباح والمساء وبعد الصلاة والنوم والاستيقاظ"
                enableVibration(true)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    /** قناة إشعار «الصلاة التالية» الدائم — بدون صوت أذان (الصوت فقط مع إشعار وقت الصلاة). */
    private fun createNextPrayerChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID_NEXT_PRAYER,
                "الصلاة التالية",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "عرض الصلاة التالية ووقتها"
                setSound(null, null)
                enableVibration(false)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }

    /** مفتاح يُسجّل أن طلب صلاحية الإشعارات قد عُرِض مرة واحدة (لعدم تكرار الطلب في كل فتح للتطبيق). */
    private fun notificationPermissionRequestedPref() =
        getSharedPreferences("app.munadi.preferences", Context.MODE_PRIVATE)

    /**
     * يطلب صلاحية الإشعارات (POST_NOTIFICATIONS) من النظام مرة واحدة فقط عند أول تشغيل للتطبيق.
     * على أندرويد 13+ يظهر مربع حوار "السماح بالإشعارات" للمستخدم.
     */
    private fun buildNotificationPermissionRequest() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
            == PackageManager.PERMISSION_GRANTED) return
        val prefs = notificationPermissionRequestedPref()
        if (prefs.getBoolean("notification_permission_requested", false)) return
        prefs.edit().putBoolean("notification_permission_requested", true).apply()
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQUEST_CODE_POST_NOTIFICATIONS
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_CODE_POST_NOTIFICATIONS) {
            // بعد رد المستخدم على طلب الإذن، نفتح شاشة إعدادات إشعارات التطبيق في النظام
            openAppNotificationSettings()
            // بعد قليل نطلب استثناء التطبيق من تحسين البطارية، ثم صلاحية الجدولة الدقيقة (مهم لظهور الإشعار في الوقت المحدد)
            Handler(Looper.getMainLooper()).postDelayed({
                requestIgnoreBatteryOptimizations()
                Handler(Looper.getMainLooper()).postDelayed({
                    openExactAlarmSettings()
                }, 2000)
            }, 2500)
        }
    }

    /**
     * يفتح شاشة إعدادات إشعارات هذا التطبيق في النظام.
     * بذلك يظهر التطبيق في قائمة إشعارات النظام ويستطيع المستخدم تفعيل الإشعارات.
     */
    private fun openAppNotificationSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                startActivity(intent)
            } catch (_: Exception) { }
        }
    }

    /**
     * يطلب استثناء التطبيق من تحسين البطارية.
     * على سامسونج وأجهزة أخرى، بدون هذا قد لا تصل إشعارات الأذان في الوقت المحدد.
     */
    private fun requestIgnoreBatteryOptimizations() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent().apply {
                action = Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                startActivity(intent)
            } catch (_: Exception) { }
        }
    }

    /**
     * يفتح شاشة صلاحية «الجدولة الدقيقة» / Alarms & reminders (أندرويد 12+).
     * بدونها قد لا يظهر إشعار الأذان في الوقت المحدد.
     */
    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:$packageName")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (_: Exception) { }
        }
    }
}
