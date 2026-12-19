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
        private val scheduleExecutor = java.util.concurrent.Executors.newSingleThreadExecutor()
        private val mainHandler = Handler(Looper.getMainLooper())
        private const val REQUEST_CODE_POST_NOTIFICATIONS = 3300
        private const val CHANNEL_ADHAN = "app.munadi/adhan"
        private const val CHANNEL_SOUND = "app.munadi/sound"
        /** معرف القناة الافتراضية (يُستخدم أيضاً في Flutter و AdhanReceiver) */
        internal const val DEFAULT_CHANNEL_ID = "adhan_makkah"
        internal const val DEFAULT_CHANNEL_NAME = "الأذان"
        /** معرف إشعار «الصلاة التالية» الدائم */
        const val NOTIFICATION_ID_NEXT_PRAYER = 500
        /** قناة إشعار الصلاة التالية (بدون صوت أذان — الصوت فقط مع إشعار وقت الصلاة). */
        const val CHANNEL_ID_NEXT_PRAYER = "next_prayer"
        /** إجراء من إشعار الأذان: فتح التطبيق وتحديث الموقع وإعادة جدولة الأذان */
        const val EXTRA_ACTION_UPDATE_LOCATION = "update_location"
        /** فتح سورة محددة عند الضغط على إشعار (مثل تذكير الكهف). */
        const val EXTRA_OPEN_SURAH = "open_surah"
        /** مفتاح Flutter SharedPreferences (البادئة flutter. يضيفها المكوّن الإضافي تلقائياً). */
        private const val PREF_PENDING_OPEN_SURAH = "flutter.pending_open_surah"
        /** مفتاح يُحفظ في Flutter SharedPreferences ليقوم Flutter بتحديث الموقع عند العودة */
        private const val PREF_PENDING_LOCATION_UPDATE = "flutter.pending_location_update"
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

    /**
     * ضبط عشرات المنبهات قد يستغرق ثواني (وينتظر AdhanRescheduleWorker إن كان يعمل)،
     * فلا يُنفَّذ على خيط الواجهة. خيط واحد حتى يبقى ترتيب الطلبات كما أرسله Flutter.
     */
    private fun inBackground(result: MethodChannel.Result, work: () -> Unit) {
        scheduleExecutor.execute {
            val error = runCatching(work).exceptionOrNull()
            mainHandler.post {
                if (error == null) {
                    result.success(true)
                } else {
                    Log.e(TAG, "schedule failed", error)
                    result.error("SCHEDULE_FAILED", error.message, null)
                }
            }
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
                        inBackground(result) { saveAndScheduleAdhan(json, timeFormat24, volume) }
                    } else {
                        result.success(false)
                    }
                }
                "getLocalTimeZone" -> {
                    result.success(java.util.TimeZone.getDefault().id)
                }
                "clearAdhanSchedule" -> {
                    inBackground(result) { AdhanAlarmScheduler.clearAll(applicationContext) }
                }
                "saveAndScheduleReminders" -> {
                    val json = call.argument<String>("schedule") ?: "[]"
                    inBackground(result) { ReminderScheduler.saveAndApply(applicationContext, json) }
                }
                "saveWidgetSchedule" -> {
                    val json = call.argument<String>("schedule")
                    inBackground(result) { if (json != null) PrayerWidgetProvider.save(applicationContext, json) }
                }
                "requestPinWidget" -> result.success(PrayerWidgetProvider.requestPin(applicationContext))
                "saveAndScheduleAdhkar" -> {
                    val json = call.argument<String>("schedule")
                    if (json != null) {
                        inBackground(result) { saveAndScheduleAdhkar(json) }
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
        val soundChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_SOUND)
        soundChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "playRaw" -> {
                    val name = call.argument<String>("name").orEmpty()
                    val volume = (call.argument<Number>("volume"))?.toFloat()?.coerceIn(0f, 1f) ?: 1f
                    result.success(playPreview(name, volume, soundChannel))
                }
                "setVolume" -> {
                    val volume = (call.argument<Number>("volume"))?.toFloat()?.coerceIn(0f, 1f) ?: 1f
                    try { previewPlayer?.setVolume(volume, volume) } catch (_: Exception) { }
                    result.success(true)
                }
                "stop" -> {
                    releasePreview()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** مشغّل معاينة الأصوات من res/raw (نسخة واحدة من الملفات بدل تكرارها في Flutter assets). */
    private var previewPlayer: android.media.MediaPlayer? = null

    private fun playPreview(name: String, volume: Float, channel: MethodChannel): Boolean {
        releasePreview()
        val resId = resources.getIdentifier(name, "raw", packageName)
        if (resId == 0) return false
        return try {
            val player = android.media.MediaPlayer()
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            resources.openRawResourceFd(resId).use { afd ->
                player.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            }
            player.setVolume(volume, volume)
            player.setOnCompletionListener {
                if (previewPlayer === it) {
                    releasePreview()
                    channel.invokeMethod("completed", name)
                }
            }
            player.prepare()
            player.start()
            previewPlayer = player
            true
        } catch (e: Exception) {
            Log.w(TAG, "playPreview failed for $name", e)
            releasePreview()
            false
        }
    }

    private fun releasePreview() {
        val p = previewPlayer ?: return
        previewPlayer = null
        try { if (p.isPlaying) p.stop() } catch (_: Exception) { }
        try { p.release() } catch (_: Exception) { }
    }

    override fun onDestroy() {
        releasePreview()
        super.onDestroy()
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        handleUpdateLocationIntent(intent)
        createDefaultNotificationChannel()
        createAdhkarNotificationChannel()
        createNextPrayerChannel()
        ReminderScheduler.ensureChannel(applicationContext)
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
        val surah = intent?.getIntExtra(EXTRA_OPEN_SURAH, 0) ?: 0
        if (surah > 0) {
            intent?.removeExtra(EXTRA_OPEN_SURAH)
            applicationContext.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putLong(PREF_PENDING_OPEN_SURAH, surah.toLong())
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
        AdhanAlarmScheduler.applyFromJson(applicationContext, json)
        AdhanRescheduleWorker.registerPeriodic(applicationContext)
        // لا نظهر إشعار "الصلاة التالية" من الجدولة مباشرة.
        // سيظهر مرة واحدة بعد كل صلاة عبر AdhanReceiver.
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
            AdhkarReceiver.cancelAll(applicationContext)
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

    private fun setAdhkarAlarm(
        alarmManager: AlarmManager,
        id: Int,
        epochMs: Long,
        title: String,
        body: String,
        channelId: String
    ) {
        val intent = AdhkarReceiver.alarmIntent(this).apply {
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
