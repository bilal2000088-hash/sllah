import 'dart:math' as math;

import 'adhkar_sound.dart';
import 'muezzin.dart';

/// إشعار واحد على iOS.
class IosNotification {
  const IosNotification({
    required this.title,
    required this.body,
    required this.time,
    this.channelId,
    this.daily = false,
    this.openSurah,
  });

  final String title;
  final String body;

  /// بتوقيت الجهاز. مع [daily] تُستخدم الساعة والدقيقة فقط.
  final DateTime time;

  /// قناة الصوت بنفس معرّفات أندرويد (adhan_makkah، adhkar_subhan_silent...). null = نغمة النظام.
  final String? channelId;

  /// يتكرر يومياً ويشغل خانة واحدة فقط من حد النظام.
  final bool daily;

  final int? openSurah;
}

/// iOS يحتفظ بأقرب 64 إشعاراً معلّقاً للتطبيق ويهمل الباقي بصمت.
const int iosPendingLimit = 64;

/// أقل عدد أذانات نضمنه مهما كثرت التنبيهات الأخرى (سبعة أيام).
const int iosMinAdhan = 35;

/// صوت القناة على iOS: ملف caf في حزمة التطبيق (أقل من 30 ثانية)، أو نغمة النظام، أو بلا صوت.
({bool play, String? file}) iosSoundFor(String? channelId) {
  if (channelId == null) return (play: true, file: null);
  if (channelId.endsWith('_silent')) return (play: false, file: null);
  final raw = channelId.startsWith('adhan_')
      ? Muezzins.getById(channelId.replaceFirst('adhan_', '')).rawResource
      : AdhkarSounds.getById(channelId.replaceFirst('adhkar_', '')).rawResource;
  return (play: true, file: '$raw.caf');
}

/// يوزّع خانات iOS المحدودة: الأذكار اليومية المتكررة، ثم سبعة أيام أذان على الأقل،
/// ثم التنبيهات الأخرى الأقرب فالأقرب، وما بقي لمزيد من الأذان.
/// وقبل نهاية الأذان المجدول بيوم يضيف تذكيراً بفتح التطبيق، لأن iOS لا يسمح بالتجديد في الخلفية.
List<IosNotification> planIosNotifications({
  required List<IosNotification> adhan,
  required List<IosNotification> reminders,
  required List<IosNotification> adhkar,
  required DateTime now,
}) {
  int byTime(IosNotification a, IosNotification b) => a.time.compareTo(b.time);
  List<IosNotification> upcoming(List<IosNotification> list) =>
      list.where((n) => n.time.isAfter(now)).toList()..sort(byTime);

  final nextAdhan = upcoming(adhan);
  // أول تذكير بسورة الكهف قبل غيره حتى لا تزاحمه تنبيهات ما قبل الأذان.
  final sorted = upcoming(reminders);
  final kahf = sorted.where((n) => n.openSurah != null).take(1).toList();
  final others = [...kahf, ...sorted.where((n) => !kahf.contains(n))];

  var free = iosPendingLimit - adhkar.length - (nextAdhan.isEmpty ? 0 : 1);
  final takenOthers =
      others.take(math.max(0, free - math.min(nextAdhan.length, iosMinAdhan))).toList();
  free -= takenOthers.length;
  final takenAdhan = nextAdhan.take(free).toList();

  return [
    ...adhkar,
    ...[
      ...takenAdhan,
      ...takenOthers,
      if (takenAdhan.length > 5)
        IosNotification(
          title: 'افتح مُنادٍ ليستمر الأذان',
          body: 'يحتاج الآيفون إلى فتح التطبيق مرة كل بضعة أيام لتجديد مواعيد الأذان.',
          time: takenAdhan[takenAdhan.length - 5].time.add(const Duration(minutes: 15)),
        ),
    ]..sort(byTime),
  ];
}

/// تذكيرات الأذكار اليومية. تتكرر كل يوم بنفس الساعة، وتُضبط من جديد عند كل فتح للتطبيق.
List<IosNotification> buildIosAdhkar({
  required DateTime sunrise,
  required List<DateTime> prayers,
  required String channelId,
  required Map<String, String> bodies,
  required int morningOffsetMinutes,
  required int afterPrayerOffsetMinutes,
  required int sleepHour,
  required int sleepMinute,
  required int wakeUpOffsetMinutes,
  (int hour, int minute)? custom,
}) {
  IosNotification item(String title, String category, String fallback, DateTime time) {
    final text = bodies[category];
    return IosNotification(
      title: title,
      body: text == null || text.isEmpty ? fallback : text,
      time: time,
      channelId: channelId,
      daily: true,
    );
  }

  DateTime at(int h, int m) => DateTime(sunrise.year, sunrise.month, sunrise.day, h, m);
  return [
    item('أذكار الصباح', 'morning', 'وقت أذكار الصباح',
        sunrise.add(Duration(minutes: morningOffsetMinutes))),
    if (prayers.length >= 4) item('أذكار المساء', 'evening', 'وقت أذكار المساء', prayers[3]),
    for (final p in prayers)
      item('أذكار بعد الصلاة', 'after_prayer', 'وقت أذكار ما بعد الصلاة',
          p.add(Duration(minutes: afterPrayerOffsetMinutes))),
    item('أذكار النوم', 'sleep', 'وقت أذكار النوم', at(sleepHour, sleepMinute)),
    if (prayers.isNotEmpty)
      item('أذكار الاستيقاظ', 'wake_up', 'وقت أذكار الاستيقاظ',
          prayers.first.add(Duration(minutes: wakeUpOffsetMinutes))),
    if (custom != null)
      item('تذكير الأذكار', 'morning', 'وقت أذكار الصباح', at(custom.$1, custom.$2)),
  ];
}
