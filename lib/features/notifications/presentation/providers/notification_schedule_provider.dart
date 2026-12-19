import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri_date/hijri.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/device_timezone.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../../../shared/providers/location_provider.dart';
import '../../../adhkar/domain/entities/dhikr_category.dart';
import '../../../adhkar/presentation/providers/adhkar_provider.dart';
import '../../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../../ramadan/data/ramadan_calendar.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/adhkar_preference.dart';
import '../../data/notification_service.dart';
import '../../domain/muezzin.dart';
import 'muezzin_provider.dart';

final adhkarPreferenceProvider = Provider<AdhkarPreference>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AdhkarPreference(prefs);
});

/// أقصى طول لنص الإشعار (لتجنب قصّه في النظام).
const int _maxAdhkarBodyLength = 200;

/// يستخرج من كل فئة أذكار نصاً مختصراً لعرضه في إشعار (أول ذكرين أو ثلاثة).
Map<String, String> _adhkarBodiesFromCategories(List<DhikrCategory> categories) {
  final map = <String, String>{};
  for (final cat in categories) {
    final texts = <String>[];
    for (final d in cat.adhkar) {
      if (d.arabic.isNotEmpty) texts.add(d.arabic);
      if (texts.length >= 3) break;
    }
    final body = texts.join(' • ');
    map[cat.id] = body.length > _maxAdhkarBodyLength
        ? '${body.substring(0, _maxAdhkarBodyLength)}...'
        : body;
  }
  return map;
}

/// صياغة الوقت المتبقي حتى وقت الصلاة بالعربية (لإظهاره في إشعار الأذان).
String _formatRemainingTimeAr(Duration d) {
  if (d.inMinutes < 1) return 'حان وقت الصلاة';
  final minutes = d.inMinutes % 60;
  final hours = d.inHours;
  if (hours == 0) {
    if (minutes == 1) return 'يتبقى دقيقة واحدة';
    if (minutes == 2) return 'يتبقى دقيقتان';
    if (minutes <= 10) return 'يتبقى $minutes دقائق';
    return 'يتبقى $minutes دقيقة';
  }
  if (hours == 1 && minutes == 0) return 'يتبقى ساعة واحدة';
  if (hours == 1 && minutes > 0) return 'يتبقى ساعة و $minutes دقيقة';
  if (hours == 2 && minutes == 0) return 'يتبقى ساعتان';
  if (hours == 2 && minutes > 0) return 'يتبقى ساعتان و $minutes دقيقة';
  if (hours <= 10 && minutes == 0) return 'يتبقى $hours ساعات';
  if (hours <= 10 && minutes > 0) return 'يتبقى $hours ساعات و $minutes دقيقة';
  return 'يتبقى $hours ساعة و $minutes دقيقة';
}

/// عند توفّر الموقع وأوقات الصلاة والمؤذن المختار، يجدول إشعارات الأذان (لشهر على الأقل) والأذكار لتعمل بعد إغلاق التطبيق.
/// يُعاد الحساب تلقائياً عند فتح التطبيق أو العودة إليه.
/// يحترم تفعيل/إيقاف الإشعارات وصوت الإشعارات من الإعدادات.
/// إشعار الأذان يعرض الوقت المتبقي، الصلاة القادمة، التاريخ الهجري وزر إيقاف الأذان. عند وقت الصلاة يُشغّل صوت الأذان.
final notificationScheduleProvider = FutureProvider<void>((ref) async {
  final adhanEnabled = ref.watch(adhanNotificationsEnabledProvider);
  final adhkarEnabled = ref.watch(adhkarNotificationsEnabledProvider);
  final preAdhanMinutes = ref.watch(preAdhanMinutesProvider);
  final kahfReminderEnabled = ref.watch(kahfReminderProvider);
  final suhoorMinutes = ref.watch(suhoorMinutesProvider);
  final ramadan = ramadanFor(DateTime.now(), adjust: ref.watch(ramadanAdjustProvider));
  if (!adhanEnabled && !adhkarEnabled) {
    await NotificationService.instance.cancelAll();
    await NotificationService.clearAdhanViaNative();
    await NotificationService.clearAdhkarViaNative();
    await NotificationService.scheduleRemindersViaNative(
      prayers: const [],
      timeZoneId: null,
      preAdhanMinutes: 0,
      kahfEnabled: false,
    );
    return;
  }

  // حتى لو الموقع null (مثلاً المستخدم منع الموقع)، نجدول الإشعارات باستخدام موقع افتراضي (المستودع يستخدم الكاش أو مكة)
  final location = await ref.watch(effectiveLocationProvider.future);
  final villageName = await ref.watch(locationVillageNameProvider.future);

  final soundEnabled = ref.watch(soundEnabledProvider);
  final muezzinId = await ref.watch(selectedMuezzinIdProvider.future);
  final fajrMuezzinId = await ref.watch(fajrMuezzinIdProvider.future);
  final adhanChannelId = Muezzins.getById(muezzinId).adhanChannelId;
  final fajrAdhanChannelId = fajrMuezzinId != null
      ? Muezzins.getById(fajrMuezzinId).adhanChannelId
      : null;

  final today = await ref.watch(prayerTimesForTodayProvider.future);

  final use24 = ref.watch(timeFormat24Provider);
  final localeCode = ref.watch(localeCodeProvider);
  final localeStr = localeCode == 'system' ? 'en' : localeCode;
  final timeFormat = use24
      ? DateFormat('HH:mm', localeStr)
      : DateFormat.jm(localeStr);
  HijriDate.setLocal('ar');
  final now = DateTime.now();

  List<({
    String name,
    String nameAr,
    DateTime time,
    String? nextPrayerLine,
    String? hijriDateStr,
    String? remainingTimeStr,
  })> toRich(
    List<({String name, String nameAr, DateTime time})> list,
  ) {
    final result = <({
      String name,
      String nameAr,
      DateTime time,
      String? nextPrayerLine,
      String? hijriDateStr,
      String? remainingTimeStr,
    })>[];
    for (var i = 0; i < list.length; i++) {
      final p = list[i];
      String? nextPrayerLine;
      if (i + 1 < list.length) {
        final next = list[i + 1];
        nextPrayerLine = '${next.nameAr} ${timeFormat.format(next.time)}';
      }
      final hijri = HijriDate.fromDate(p.time);
      final hijriDateStr = '${hijri.toFormat('dd MMMM yyyy')} هـ';
      final remaining = p.time.difference(now);
      final remainingTimeStr =
          remaining.isNegative ? null : _formatRemainingTimeAr(remaining);
      result.add((
        name: p.name,
        nameAr: p.nameAr,
        time: p.time,
        nextPrayerLine: nextPrayerLine,
        hijriDateStr: hijriDateStr,
        remainingTimeStr: remainingTimeStr,
      ));
    }
    return result;
  }

  final repo = ref.watch(prayerTimesRepositoryProvider);
  final monthTimes = await repo.getPrayerTimesRange(
    now,
    NotificationService.adhanScheduleDays,
    location,
  );
  final allPrayers = monthTimes
      .expand((day) => day.prayers)
      .map((p) => (
            name: p.type.displayName,
            nameAr: p.type.displayNameAr,
            time: p.time,
          ))
      .toList();
  final todayPrayers = today.prayers
      .map((p) => (
            name: p.type.displayName,
            nameAr: p.type.displayNameAr,
            time: p.time,
          ))
      .toList();

  final todayRich = toRich(todayPrayers);
  final upcomingRich = toRich(allPrayers);

  // عند عدم وجود موقع نستخدم منطقة زمنية افتراضية (مكة) لأن المستودع يعيد أوقاتاً محسوبة للموقع الافتراضي/المخزن
  final timeZoneId = location?.timeZoneId ?? await DeviceTimeZone.resolve();

  // تحميل نصوص الأذكار لعرضها في جسم إشعارات الأذكار
  List<DhikrCategory> categories = [];
  try {
    categories = await ref.watch(adhkarCategoriesProvider.future);
  } catch (_) {}
  final adhkarBodies = _adhkarBodiesFromCategories(categories);

  final adhkarPref = ref.watch(adhkarPreferenceProvider);
  final adhkarSound = adhkarPref.adhkarSound;

  final volume = ref.read(volumeProvider);
  await NotificationService.scheduleAllFromPrayerTimes(
    todayPrayers: todayRich,
    sunriseToday: today.sunrise,
    upcomingPrayerTimes: upcomingRich,
    timeZoneId: timeZoneId,
    locationName: villageName,
    adhanChannelId: adhanChannelId,
    fajrAdhanChannelId: fajrAdhanChannelId,
    timeFormat24: use24,
    soundEnabled: soundEnabled,
    adhanEnabled: adhanEnabled,
    adhkarEnabled: adhkarEnabled,
    adhkarBodies: adhkarBodies,
    adhkarChannelId: adhkarSound.channelId,
    morningOffsetMinutes: adhkarPref.morningOffsetMinutes,
    afterPrayerOffsetMinutes: adhkarPref.afterPrayerOffsetMinutes,
    sleepHour: adhkarPref.sleepHour,
    sleepMinute: adhkarPref.sleepMinute,
    wakeUpOffsetMinutes: adhkarPref.wakeUpOffsetMinutes,
    customReminderEnabled: adhkarPref.customReminderEnabled,
    customReminderHour: adhkarPref.customReminderHour,
    customReminderMinute: adhkarPref.customReminderMinute,
    volume: volume,
    preAdhanMinutes: preAdhanMinutes,
    kahfReminderEnabled: kahfReminderEnabled,
    // الجدول يغطي سنة، فتُضبط تنبيهات السحور لرمضان القادم كاملاً مسبقاً.
    suhoorFajrTimes: [
      for (final day in monthTimes)
        if (ramadan.contains(day.date)) day.prayers.first.time,
    ],
    suhoorMinutes: suhoorMinutes,
  );
});
