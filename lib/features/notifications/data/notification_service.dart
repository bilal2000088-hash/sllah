import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import '../domain/adhkar_sound.dart';
import '../domain/ios_schedule.dart';
import '../domain/muezzin.dart';
import 'app_sound_service.dart';
import '../../../core/utils/device_timezone.dart';

/// قناة الطريقة الأصلية لجدولة الأذان عبر AlarmManager + WorkManager (أندرويد فقط).
const String _kAdhanChannel = 'app.munadi/adhan';

/// معرف إجراء إيقاف الأذان من الإشعار (للاستخدام في الخلفية).
const String kStopAdhanActionId = 'stop_adhan';

@pragma('vm:entry-point')
void _onBackgroundNotificationResponse(NotificationResponse response) {
  if (response.actionId == kStopAdhanActionId) {
    if (response.id != null) {
      NotificationService.instance.cancel(response.id!);
    }
    AppSoundService.instance.stop();
  }
}

/// خدمة الإشعارات: أذان عند أوقات الصلاة، وتذكير بالأذكار (صباح، مساء، بعد الصلاة، نوم، استيقاظ).
/// تعمل بعد إغلاق التطبيق عبر جدولة محلية. يدعم أكثر من مؤذن (قناة وصوت مختلف لكل مؤذن).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String adhanChannelName = 'الأذان';
  static const String adhkarChannelId = 'adhkar_channel';
  static const String adhkarChannelIdSilent = 'adhkar_channel_silent';
  static const String adhkarChannelName = 'الأذكار';

  /// معرفات ثابتة لتمييز إشعار الأذان عن إشعارات الأذكار (لتجنب التعدي على الـ id).
  static const int _adhanIdStart = 0;
  static const int _adhkarIdStart = 400;

  /// عدد أيام جدولة الأذان المحفوظة لدى النظام (سنة كاملة).
  /// أندرويد يحفظ الجدول كاملاً ويفعّل منه نافذة متحركة من المنبهات القادمة،
  /// فيستمر الأذان بشكل دائم حتى لو لم يُفتح التطبيق لفترة طويلة.
  static const int adhanScheduleDays = 365;

  static const String _kSurahPayload = 'surah:';

  /// سورة طلب المستخدم فتحها بالضغط على إشعار (iOS). على أندرويد يكتبها الجانب الأصلي في الإعدادات.
  final ValueNotifier<int?> surahToOpen = ValueNotifier(null);

  static String _defaultAdhanChannelId() =>
      Muezzins.all.first.adhanChannelId;

  /// يطلب إذن الإشعارات على iOS بعد ظهور واجهة التطبيق.
  Future<void> requestIosPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    // المنطقة الافتراضية = منطقة الجهاز الفعلية (أوقات الصلاة محسوبة بتوقيت الجهاز).
    await DeviceTimeZone.resolve();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    // الطلب هنا ينتظر جواب المستخدم قبل ظهور التطبيق؛ يُطلب بعد فتحه في requestIosPermission.
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    const initSettings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationResponse,
    );

    if (Platform.isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      // لا نطلب صلاحية الإشعارات هنا؛ MainActivity يطلبها عند فتح التطبيق لتجنب «Can request only one set of permissions at a time»
      for (final muezzin in Muezzins.all) {
        final isSilentMuezzin = Muezzins.isSilent(muezzin.id);
        await androidPlugin?.createNotificationChannel(
          AndroidNotificationChannel(
            muezzin.adhanChannelId,
            adhanChannelName,
            description: isSilentMuezzin ? 'إشعارات الأذان (بدون صوت)' : 'إشعارات الأذان عند وقت كل صلاة',
            importance: Importance.max,
            playSound: !isSilentMuezzin,
            enableVibration: true,
            sound: isSilentMuezzin ? null : RawResourceAndroidNotificationSound(muezzin.rawResource),
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
        if (!isSilentMuezzin) {
          final silentId = '${muezzin.adhanChannelId}_silent';
          await androidPlugin?.createNotificationChannel(
            AndroidNotificationChannel(
              silentId,
              adhanChannelName,
              description: 'إشعارات الأذان (بدون صوت)',
              importance: Importance.max,
              playSound: false,
              enableVibration: true,
            ),
          );
        }
      }
      for (final sound in AdhkarSounds.all) {
        final isSilentAdhkar = AdhkarSounds.isSilent(sound.id);
        await androidPlugin?.createNotificationChannel(
          AndroidNotificationChannel(
            sound.channelId,
            adhkarChannelName,
            description: isSilentAdhkar ? 'تذكير الأذكار (بدون صوت)' : 'تذكير بأذكار الصباح والمساء وبعد الصلاة والنوم والاستيقاظ',
            importance: Importance.max,
            playSound: !isSilentAdhkar,
            enableVibration: true,
            sound: isSilentAdhkar ? null : RawResourceAndroidNotificationSound(sound.rawResource),
            audioAttributesUsage: AudioAttributesUsage.notification,
          ),
        );
        if (!isSilentAdhkar) {
          await androidPlugin?.createNotificationChannel(
            AndroidNotificationChannel(
              sound.channelIdSilent,
              adhkarChannelName,
              description: 'تذكير الأذكار (بدون صوت)',
              importance: Importance.max,
              playSound: false,
              enableVibration: true,
            ),
          );
        }
      }
    }

    if (Platform.isIOS) {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _openSurahFrom(launch?.notificationResponse?.payload);
      }
    }

    _initialized = true;
  }

  void _openSurahFrom(String? payload) {
    if (payload == null || !payload.startsWith(_kSurahPayload)) return;
    surahToOpen.value = int.tryParse(payload.substring(_kSurahPayload.length));
  }

  /// التحقق من تفعيل الإشعارات في النظام وإعادة طلب الصلاحية إن لزم (مهم لعرض الإشعارات على الهاتف).
  /// يُنصح استدعاؤها قبل جدولة الإشعارات.
  Future<bool> ensureNotificationsEnabled() async {
    if (!Platform.isAndroid) return true;
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    final enabled = await androidPlugin.areNotificationsEnabled();
    if (enabled == true) return true;
    await androidPlugin.requestNotificationsPermission();
    return await androidPlugin.areNotificationsEnabled() == true;
  }

  /// طلب صلاحية الإشعارات الدقيقة (مطلوب على Android 14+ لجدولة الأذان في الوقت المحدد).
  /// يُنصح استدعاؤها عندما تكون الواجهة جاهزة (مثلاً بعد ظهور الشاشة الرئيسية).
  Future<void> ensureExactAlarmPermission() async {
    if (!Platform.isAndroid) return;
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await _requestExactAlarmPermissionDelayed(androidPlugin);
  }

  /// طلب صلاحية الإشعارات الدقيقة مع تأخير وتكرار عند تعارض طلب آخر (permissionRequestInProgress).
  Future<void> _requestExactAlarmPermissionDelayed(
    AndroidFlutterLocalNotificationsPlugin? androidPlugin,
  ) async {
    if (androidPlugin == null) return;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final canExact = await androidPlugin.canScheduleExactNotifications();
    if (canExact == true) return;
    try {
      await androidPlugin.requestExactAlarmsPermission();
    } on PlatformException catch (e) {
      if (e.code == 'permissionRequestInProgress') {
        await Future<void>.delayed(const Duration(seconds: 2));
        try {
          await androidPlugin.requestExactAlarmsPermission();
        } catch (_) {
          // تجاهل عند فشل المحاولة الثانية
        }
      }
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    if (response.actionId == kStopAdhanActionId) {
      if (response.id != null) cancel(response.id!);
      AppSoundService.instance.stop();
    }
    _openSurahFrom(response.payload);
  }

  /// إلغاء إشعار بمُعرف محدد (مثلاً عند الضغط على إيقاف الأذان).
  Future<void> cancel(int id) => _plugin.cancel(id);

  /// عرض إشعار تجريبي فوراً للتأكد من أن الإشعارات تعمل (قناة الأذان).
  /// يُستخدم من الإعدادات لاختبار ظهور الإشعار على الهاتف.
  static const int testNotificationId = 999;

  Future<void> showTestNotification({String? channelId}) async {
    final effectiveChannelId = channelId ?? _defaultAdhanChannelId();
    final soundRaw = _isAdhanChannel(effectiveChannelId)
        ? Muezzins.getById(
            effectiveChannelId.replaceFirst('adhan_', '').replaceAll('_silent', ''),
          ).rawResource
        : null;
    final android = AndroidNotificationDetails(
      effectiveChannelId,
      adhanChannelName,
      importance: Importance.max,
      priority: Priority.max,
      visibility: NotificationVisibility.public,
      sound: soundRaw != null ? RawResourceAndroidNotificationSound(soundRaw) : null,
    );
    final iosSound = iosSoundFor(effectiveChannelId);
    final ios = DarwinNotificationDetails(presentSound: iosSound.play, sound: iosSound.file);
    final details = NotificationDetails(android: android, iOS: ios);
    await _plugin.show(
      testNotificationId,
      'أذان تجريبي',
      'إذا ظهر هذا الإشعار فالإشعارات تعمل بشكل صحيح.',
      details,
    );
  }

  bool _isAdhanChannel(String channelId) => channelId.startsWith('adhan_');

  /// يجدول كل إشعارات iOS دفعة واحدة (بعد [cancelAll]) بترتيب [planIosNotifications].
  Future<void> _scheduleIos(List<IosNotification> plan, String? timeZoneId) async {
    final location = timeZoneId != null ? tz.getLocation(timeZoneId) : tz.local;
    final now = tz.TZDateTime.now(location);
    for (var id = 0; id < plan.length; id++) {
      final n = plan[id];
      var at = tz.TZDateTime.from(n.time, location);
      if (n.daily) {
        at = tz.TZDateTime(location, now.year, now.month, now.day, at.hour, at.minute);
        if (!at.isAfter(now)) {
          at = tz.TZDateTime(location, now.year, now.month, now.day + 1, at.hour, at.minute);
        }
      } else if (!at.isAfter(now)) {
        continue;
      }
      final sound = iosSoundFor(n.channelId);
      await _plugin.zonedSchedule(
        id,
        n.title,
        n.body,
        at,
        NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentSound: sound.play,
            sound: sound.file,
            interruptionLevel: n.daily ? null : InterruptionLevel.timeSensitive,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: n.daily ? DateTimeComponents.time : null,
        payload: n.openSurah == null ? null : '$_kSurahPayload${n.openSurah}',
      );
    }
  }

  /// على أندرويد: جدولة إشعارات الأذكار عبر AlarmManager لضمان ظهورها حتى مع إغلاق التطبيق.
  /// [customReminderEnabled] مع [customReminderHour]/[customReminderMinute]: تذكير يومي في الوقت المحدد.
  static Future<void> scheduleAdhkarViaNative({
    required DateTime sunrise,
    required List<DateTime> prayerTimesInOrder,
    String? timeZoneId,
    String? adhkarChannelId,
    Map<String, String> adhkarBodies = const {},
    int morningOffsetMinutes = 10,
    int afterPrayerOffsetMinutes = 5,
    int sleepHour = 21,
    int sleepMinute = 0,
    int wakeUpOffsetMinutes = 10,
    bool customReminderEnabled = false,
    int customReminderHour = 8,
    int customReminderMinute = 0,
  }) async {
    if (!Platform.isAndroid) return;
    final ch = adhkarChannelId ?? AdhkarSounds.getById(AdhkarSounds.defaultId).channelId;
    final tzLocation = timeZoneId != null
        ? tz.getLocation(timeZoneId)
        : tz.local;
    final now = DateTime.now().millisecondsSinceEpoch;
    final List<Map<String, dynamic>> list = [];
    var id = _adhkarIdStart;

    String body(String categoryId, String fallback) =>
        adhkarBodies[categoryId]?.isNotEmpty == true ? adhkarBodies[categoryId]! : fallback;

    int toEpochMs(DateTime d) {
      final tzDt = tz.TZDateTime.from(d, tzLocation);
      return tzDt.millisecondsSinceEpoch;
    }

    final morningTime = sunrise.add(Duration(minutes: morningOffsetMinutes));
    if (morningTime.isAfter(DateTime.fromMillisecondsSinceEpoch(now))) {
      final epochMs = toEpochMs(morningTime);
      list.add({'id': id++, 'title': 'أذكار الصباح', 'body': body('morning', 'وقت أذكار الصباح'), 'epochMs': epochMs, 'channelId': ch});
    }

    final maghribTime = prayerTimesInOrder.length >= 4 ? prayerTimesInOrder[3] : null;
    if (maghribTime != null && maghribTime.isAfter(DateTime.fromMillisecondsSinceEpoch(now))) {
      final epochMs = toEpochMs(maghribTime);
      list.add({'id': id++, 'title': 'أذكار المساء', 'body': body('evening', 'وقت أذكار المساء'), 'epochMs': epochMs, 'channelId': ch});
    }

    final afterPrayerBody = body('after_prayer', 'وقت أذكار ما بعد الصلاة');
    for (var i = 0; i < prayerTimesInOrder.length; i++) {
      final afterPrayer = prayerTimesInOrder[i].add(Duration(minutes: afterPrayerOffsetMinutes));
      if (afterPrayer.isAfter(DateTime.fromMillisecondsSinceEpoch(now))) {
        final epochMs = toEpochMs(afterPrayer);
        list.add({'id': id++, 'title': 'أذكار بعد الصلاة', 'body': afterPrayerBody, 'epochMs': epochMs, 'channelId': ch});
      }
    }

    final today = DateTime.fromMillisecondsSinceEpoch(now);
    var sleepTime = DateTime(today.year, today.month, today.day, sleepHour, sleepMinute);
    if (timeZoneId != null) {
      final nowTz = tz.TZDateTime.now(tzLocation);
      sleepTime = DateTime(nowTz.year, nowTz.month, nowTz.day, sleepHour, sleepMinute);
    }
    if (sleepTime.isAfter(DateTime.fromMillisecondsSinceEpoch(now))) {
      final epochMs = toEpochMs(sleepTime);
      list.add({'id': id++, 'title': 'أذكار النوم', 'body': body('sleep', 'وقت أذكار النوم'), 'epochMs': epochMs, 'channelId': ch});
    }

    if (prayerTimesInOrder.isNotEmpty) {
      final wakeTime = prayerTimesInOrder.first.add(Duration(minutes: wakeUpOffsetMinutes));
      if (wakeTime.isAfter(DateTime.fromMillisecondsSinceEpoch(now))) {
        final epochMs = toEpochMs(wakeTime);
        list.add({'id': id++, 'title': 'أذكار الاستيقاظ', 'body': body('wake_up', 'وقت أذكار الاستيقاظ'), 'epochMs': epochMs, 'channelId': ch});
      }
    }

    if (customReminderEnabled) {
      var customTime = DateTime(today.year, today.month, today.day, customReminderHour, customReminderMinute);
      if (timeZoneId != null) {
        final nowTz = tz.TZDateTime.now(tzLocation);
        customTime = DateTime(nowTz.year, nowTz.month, nowTz.day, customReminderHour, customReminderMinute);
      }
      if (customTime.millisecondsSinceEpoch <= now) {
        customTime = customTime.add(const Duration(days: 1));
      }
      list.add({'id': id++, 'title': 'تذكير الأذكار', 'body': body('morning', 'وقت أذكار الصباح'), 'epochMs': toEpochMs(customTime), 'channelId': ch});
    }

    await _sendAdhkarSchedule(list);
  }

  /// إلغاء منبهات الأذكار الأصلية على أندرويد (عند إيقاف إشعارات الأذكار).
  static Future<void> clearAdhkarViaNative() async {
    if (!Platform.isAndroid) return;
    await _sendAdhkarSchedule(const []);
  }

  /// يستبدل جدول الأذكار الأصلي بالكامل؛ القائمة الفارغة تلغي كل المنبهات السابقة.
  static Future<void> _sendAdhkarSchedule(List<Map<String, dynamic>> list) async {
    try {
      await MethodChannel(_kAdhanChannel).invokeMethod<bool>(
        'saveAndScheduleAdhkar',
        <String, dynamic>{'schedule': jsonEncode(list)},
      );
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('Adhkar: native schedule failed ${e.code} ${e.message}');
    }
  }

  /// على أندرويد: يحفظ جدولة الأذان ويعينها عبر AlarmManager + WorkManager ليعمل الأذان تلقائياً حتى مع إغلاق التطبيق.
  /// يمرّر الصلاة القادمة ووقتها (epoch) ليعرضها النظام مع الوقت المتبقي عند ظهور الإشعار.
  /// [timeFormat24] صيغة الوقت المختارة من الإعدادات (true = 24 ساعة) لاستخدامها عند عرض وقت الصلاة في الإشعار.
  /// [fajrAdhanChannelId] قناة أذان الفجر فقط (اختياري). تُستخدم لصلاة الفجر (أول عنصر وأي عنصر غداً إن وُجد).
  static Future<void> scheduleAdhanViaNative({
    required List<({
      String name,
      String nameAr,
      DateTime time,
      String? nextPrayerLine,
      String? hijriDateStr,
      String? remainingTimeStr,
    })> prayerTimes,
    required String? timeZoneId,
    required String adhanChannelId,
    String? locationName,
    String? fajrAdhanChannelId,
    bool timeFormat24 = false,
    double volume = 1.0,
  }) async {
    if (!Platform.isAndroid) return;
    final tzLocation = timeZoneId != null
        ? tz.getLocation(timeZoneId)
        : tz.local;
    final now = DateTime.now().millisecondsSinceEpoch;
    final List<Map<String, dynamic>> list = [];
    var id = _adhanIdStart;
    for (var i = 0; i < prayerTimes.length; i++) {
      final p = prayerTimes[i];
      final tzScheduled = tz.TZDateTime.from(p.time, tzLocation);
      if (tzScheduled.millisecondsSinceEpoch <= now) continue;
      // الصلاة القادمة بعد هذه (لإظهارها في الإشعار مع الوقت المتبقي عند وقت الظهور).
      // nextPrayerLine مُنسّق حسب صيغة الوقت المختارة من الإعدادات (12 أو 24 ساعة).
      int? nextPrayerEpochMs;
      String? nextPrayerNameAr;
      String? nextPrayerTimeStr;
      if (i + 1 < prayerTimes.length) {
        final next = prayerTimes[i + 1];
        nextPrayerNameAr = next.nameAr;
        nextPrayerTimeStr = '${next.time.hour.toString().padLeft(2, '0')}:${next.time.minute.toString().padLeft(2, '0')}';
        final tzNext = tz.TZDateTime.from(next.time, tzLocation);
        nextPrayerEpochMs = tzNext.millisecondsSinceEpoch;
      }
      final isFajr = p.name == 'Fajr' || p.nameAr == 'الفجر';
      final channelId = (isFajr && fajrAdhanChannelId != null)
          ? fajrAdhanChannelId
          : adhanChannelId;
      final effectiveMuezzinId =
          channelId.replaceFirst('adhan_', '').replaceAll('_silent', '');
      final soundRaw = channelId.endsWith('_silent')
          ? null
          : Muezzins.getById(effectiveMuezzinId).rawResource;
      final entry = <String, dynamic>{
        'id': id,
        'title': 'أذان ${p.nameAr}',
        'body': p.nextPrayerLine ?? 'وقت صلاة ${p.nameAr}',
        'epochMs': tzScheduled.millisecondsSinceEpoch,
        'channelId': channelId,
      };
      if (soundRaw != null && soundRaw.isNotEmpty) {
        entry['soundRaw'] = soundRaw;
      }
      if (locationName != null && locationName.trim().isNotEmpty) {
        entry['locationName'] = locationName.trim();
      }
      if (nextPrayerEpochMs != null && nextPrayerNameAr != null && nextPrayerTimeStr != null) {
        entry['nextPrayerEpochMs'] = nextPrayerEpochMs;
        entry['nextPrayerNameAr'] = nextPrayerNameAr;
        entry['nextPrayerTime'] = nextPrayerTimeStr;
      }
      if (p.nextPrayerLine != null && p.nextPrayerLine!.isNotEmpty) {
        entry['nextPrayerLine'] = p.nextPrayerLine;
      }
      list.add(entry);
      id++;
    }
    if (list.isEmpty) {
      await clearAdhanViaNative();
      return;
    }
    try {
      final ok = await MethodChannel(_kAdhanChannel).invokeMethod<bool>(
        'saveAndScheduleAdhan',
        <String, dynamic>{
          'schedule': jsonEncode(list),
          'timeFormat24': timeFormat24,
          'volume': volume.clamp(0.0, 1.0),
        },
      );
      if (ok != true) {
        if (kDebugMode) debugPrint('Adhan: native saveAndScheduleAdhan returned $ok');
      }
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('Adhan: native schedule failed ${e.code} ${e.message}');
    }
  }

  /// إلغاء جدولة الأذان الأصلية على أندرويد (AlarmManager + الكاش).
  static Future<void> clearAdhanViaNative() async {
    if (!Platform.isAndroid) return;
    try {
      await MethodChannel(_kAdhanChannel).invokeMethod<bool>('clearAdhanSchedule');
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('Adhan: native clear failed ${e.code} ${e.message}');
    }
  }

  /// معرفات تنبيهات قبل الأذان وتذكير الكهف (نطاق منفصل عن الأذان والأذكار).
  static const int _reminderIdStart = 600;
  static const int _kahfIdStart = 690;
  static const int _suhoorIdStart = 700;

  /// عدد الأيام التي تُجدول لها تنبيهات قبل الأذان (تُجدَّد عند كل فتح للتطبيق).
  static const int preAdhanScheduleDays = 14;

  /// يبني قائمة التنبيهات الإضافية: قبل الأذان بـ [preAdhanMinutes] دقيقة (0 = إيقاف)،
  /// وتذكير سورة الكهف صباح الجمعتين القادمتين إذا كان [kahfEnabled].
  /// الأوقات في [prayers] بتوقيت الجهاز؛ تُرجع قائمة جاهزة للجدولة الأصلية.
  @visibleForTesting
  static List<Map<String, dynamic>> buildReminderEntries({
    required List<({String name, String nameAr, DateTime time})> prayers,
    required int preAdhanMinutes,
    required bool kahfEnabled,
    required DateTime now,
    int Function(DateTime)? toEpochMs,
    List<DateTime> suhoorFajrTimes = const [],
    int suhoorMinutes = 0,
  }) {
    final epoch = toEpochMs ?? (DateTime d) => d.millisecondsSinceEpoch;
    final list = <Map<String, dynamic>>[];
    if (preAdhanMinutes > 0) {
      final limit = now.add(const Duration(days: preAdhanScheduleDays));
      var id = _reminderIdStart;
      for (final p in prayers) {
        if (id >= _kahfIdStart) break;
        final at = p.time.subtract(Duration(minutes: preAdhanMinutes));
        if (!at.isAfter(now) || p.time.isAfter(limit)) continue;
        list.add({
          'id': id++,
          'title': 'اقترب أذان ${p.nameAr}',
          'body': 'بعد $preAdhanMinutes دقيقة — استعد للصلاة وتوضأ',
          'epochMs': epoch(at),
        });
      }
    }
    if (kahfEnabled) {
      var day = DateTime(now.year, now.month, now.day, 9);
      var id = _kahfIdStart;
      while (id < _kahfIdStart + 2) {
        if (day.weekday == DateTime.friday && day.isAfter(now)) {
          list.add({
            'id': id++,
            'title': 'يوم الجمعة — سورة الكهف',
            'body': '«من قرأ سورة الكهف يوم الجمعة أضاء له من النور ما بين الجمعتين». اضغط لقراءتها',
            'epochMs': epoch(day),
            'openSurah': 18,
          });
        }
        day = DateTime(day.year, day.month, day.day + 1, 9);
      }
    }
    if (suhoorMinutes > 0) {
      var id = _suhoorIdStart;
      for (final fajr in suhoorFajrTimes) {
        final at = fajr.subtract(Duration(minutes: suhoorMinutes));
        if (!at.isAfter(now)) continue;
        list.add({
          'id': id++,
          'title': 'وقت السحور 🌙',
          'body': 'بقي $suhoorMinutes دقيقة على أذان الفجر. «تسحّروا فإن في السحور بركة»',
          'epochMs': epoch(at),
        });
      }
    }
    return list;
  }

  /// على أندرويد: جدولة التنبيهات الإضافية (قبل الأذان + الكهف). قائمة فارغة تلغي السابق.
  static Future<void> scheduleRemindersViaNative({
    required List<({String name, String nameAr, DateTime time})> prayers,
    required String? timeZoneId,
    required int preAdhanMinutes,
    required bool kahfEnabled,
    List<DateTime> suhoorFajrTimes = const [],
    int suhoorMinutes = 0,
  }) async {
    if (!Platform.isAndroid) return;
    final tzLocation = timeZoneId != null ? tz.getLocation(timeZoneId) : tz.local;
    final list = buildReminderEntries(
      prayers: prayers,
      preAdhanMinutes: preAdhanMinutes,
      kahfEnabled: kahfEnabled,
      now: DateTime.now(),
      toEpochMs: (d) => tz.TZDateTime.from(d, tzLocation).millisecondsSinceEpoch,
      suhoorFajrTimes: suhoorFajrTimes,
      suhoorMinutes: suhoorMinutes,
    );
    try {
      await MethodChannel(_kAdhanChannel).invokeMethod<bool>(
        'saveAndScheduleReminders',
        <String, dynamic>{'schedule': jsonEncode(list)},
      );
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('Reminders: native schedule failed ${e.code} ${e.message}');
    }
  }

  /// جدولة كل الإشعارات (أذان حتى شهر + أذكار اليوم) من أوقات الصلاة والموقع.
  /// [adhkarChannelId] قناة صوت تذكير الأذكار (من الصوت المختار). تُستخدم قناة صامتة عند كتم الصوت.
  /// [adhkarSchedule] أوقات ظهور إشعارات الأذكار (دقائق بعد الشروق/الفجر/الصلاة، وساعة أذكار النوم).
  static Future<void> scheduleAllFromPrayerTimes({
    required List<({
      String name,
      String nameAr,
      DateTime time,
      String? nextPrayerLine,
      String? hijriDateStr,
      String? remainingTimeStr,
    })> todayPrayers,
    required DateTime sunriseToday,
    List<({
      String name,
      String nameAr,
      DateTime time,
      String? nextPrayerLine,
      String? hijriDateStr,
      String? remainingTimeStr,
    })>? upcomingPrayerTimes,
    String? timeZoneId,
    String? locationName,
    String? adhanChannelId,
    String? fajrAdhanChannelId,
    bool timeFormat24 = false,
    bool soundEnabled = true,
    bool adhanEnabled = true,
    bool adhkarEnabled = false,
    Map<String, String> adhkarBodies = const {},
    String? adhkarChannelId,
    int morningOffsetMinutes = 10,
    int afterPrayerOffsetMinutes = 5,
    int sleepHour = 21,
    int sleepMinute = 0,
    int wakeUpOffsetMinutes = 10,
    bool customReminderEnabled = false,
    int customReminderHour = 8,
    int customReminderMinute = 0,
    double volume = 1.0,
    int preAdhanMinutes = 0,
    bool kahfReminderEnabled = false,
    List<DateTime> suhoorFajrTimes = const [],
    int suhoorMinutes = 0,
  }) async {
    final ns = NotificationService.instance;
    await ns.cancelAll();
    final baseAthan = adhanChannelId ?? _defaultAdhanChannelId();
    final athanChannel = (baseAthan == 'adhan_silent')
        ? baseAthan
        : (soundEnabled ? baseAthan : '${baseAthan}_silent');
    final fajrChannel = fajrAdhanChannelId != null
        ? ((fajrAdhanChannelId == 'adhan_silent')
            ? fajrAdhanChannelId
            : (soundEnabled ? fajrAdhanChannelId : '${fajrAdhanChannelId}_silent'))
        : null;
    final baseAdhkar = adhkarChannelId ?? AdhkarSounds.getById(AdhkarSounds.defaultId).channelId;
    final adhkarCh = (baseAdhkar == 'adhkar_silent')
        ? baseAdhkar
        : (soundEnabled ? baseAdhkar : '${baseAdhkar}_silent');

    final forAthan = <({
      String name,
      String nameAr,
      DateTime time,
      String? nextPrayerLine,
      String? hijriDateStr,
      String? remainingTimeStr,
    })>[
      if (upcomingPrayerTimes != null && upcomingPrayerTimes.isNotEmpty)
        ...upcomingPrayerTimes
      else
        ...todayPrayers,
    ];
    if (!Platform.isAndroid) {
      final now = DateTime.now();
      final plan = planIosNotifications(
        now: now,
        adhan: [
          if (adhanEnabled)
            for (final p in forAthan)
              IosNotification(
                title: 'أذان ${p.nameAr}',
                body: [
                  p.nextPrayerLine == null
                      ? 'وقت صلاة ${p.nameAr}'
                      : 'الصلاة القادمة: ${p.nextPrayerLine}',
                  if (p.hijriDateStr != null) p.hijriDateStr!,
                  if (locationName != null && locationName.trim().isNotEmpty)
                    'الموقع: ${locationName.trim()}',
                ].join('\n'),
                time: p.time,
                channelId: p.name == 'Fajr' ? (fajrChannel ?? athanChannel) : athanChannel,
              ),
        ],
        reminders: [
          for (final e in buildReminderEntries(
            prayers: [for (final p in forAthan) (name: p.name, nameAr: p.nameAr, time: p.time)],
            preAdhanMinutes: preAdhanMinutes,
            kahfEnabled: kahfReminderEnabled,
            now: now,
            suhoorFajrTimes: suhoorFajrTimes,
            suhoorMinutes: suhoorMinutes,
          ))
            IosNotification(
              title: e['title'] as String,
              body: e['body'] as String,
              time: DateTime.fromMillisecondsSinceEpoch(e['epochMs'] as int),
              openSurah: e['openSurah'] as int?,
            ),
        ],
        adhkar: [
          if (adhkarEnabled)
            ...buildIosAdhkar(
              sunrise: sunriseToday,
              prayers: [for (final p in todayPrayers) p.time],
              channelId: adhkarCh,
              bodies: adhkarBodies,
              morningOffsetMinutes: morningOffsetMinutes,
              afterPrayerOffsetMinutes: afterPrayerOffsetMinutes,
              sleepHour: sleepHour,
              sleepMinute: sleepMinute,
              wakeUpOffsetMinutes: wakeUpOffsetMinutes,
              custom: customReminderEnabled ? (customReminderHour, customReminderMinute) : null,
            ),
        ],
      );
      await ns._scheduleIos(plan, timeZoneId);
      return;
    }

    if (adhanEnabled) {
      await NotificationService.scheduleAdhanViaNative(
        prayerTimes: forAthan,
        timeZoneId: timeZoneId,
        adhanChannelId: athanChannel,
        locationName: locationName,
        fajrAdhanChannelId: fajrChannel,
        timeFormat24: timeFormat24,
        volume: volume,
      );
    } else {
      await clearAdhanViaNative();
    }

    if (adhkarEnabled) {
      final prayerTimesInOrder = todayPrayers.map((p) => p.time).toList();
      await NotificationService.scheduleAdhkarViaNative(
        sunrise: sunriseToday,
        prayerTimesInOrder: prayerTimesInOrder,
        timeZoneId: timeZoneId,
        adhkarChannelId: adhkarCh,
        adhkarBodies: adhkarBodies,
        morningOffsetMinutes: morningOffsetMinutes,
        afterPrayerOffsetMinutes: afterPrayerOffsetMinutes,
        sleepHour: sleepHour,
        sleepMinute: sleepMinute,
        wakeUpOffsetMinutes: wakeUpOffsetMinutes,
        customReminderEnabled: customReminderEnabled,
        customReminderHour: customReminderHour,
        customReminderMinute: customReminderMinute,
      );
    }

    if (!adhkarEnabled) await clearAdhkarViaNative();

    await NotificationService.scheduleRemindersViaNative(
      prayers: [for (final p in forAthan) (name: p.name, nameAr: p.nameAr, time: p.time)],
      timeZoneId: timeZoneId,
      preAdhanMinutes: preAdhanMinutes,
      kahfEnabled: kahfReminderEnabled,
      suhoorFajrTimes: suhoorFajrTimes,
      suhoorMinutes: suhoorMinutes,
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
