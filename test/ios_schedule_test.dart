import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sllah/features/notifications/domain/adhkar_sound.dart';
import 'package:sllah/features/notifications/domain/ios_schedule.dart';
import 'package:sllah/features/notifications/domain/muezzin.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);

  IosNotification note(DateTime t, {String? channel, int? surah}) => IosNotification(
      title: 't', body: 'b', time: t, channelId: channel, openSurah: surah);

  // خمس صلوات يومياً لسنة، كما يمررها التطبيق.
  final adhan = [
    for (var d = 0; d < 365; d++)
      for (final h in [5, 11, 14, 17, 19])
        note(DateTime(2026, 12, 20 + d, h, 30), channel: 'adhan_makkah'),
  ];
  final preAdhan = [
    for (var d = 0; d < 14; d++)
      for (final h in [5, 11, 14, 17, 19]) note(DateTime(2026, 12, 20 + d, h, 15)),
  ];
  final adhkar = buildIosAdhkar(
    sunrise: DateTime(2026, 12, 20, 6, 30),
    prayers: [for (final h in [5, 11, 14, 17, 19]) DateTime(2026, 12, 20, h, 30)],
    channelId: 'adhkar_subhan',
    bodies: const {'morning': 'نص'},
    morningOffsetMinutes: 10,
    afterPrayerOffsetMinutes: 5,
    sleepHour: 22,
    sleepMinute: 0,
    wakeUpOffsetMinutes: 10,
    custom: (8, 0),
  );
  bool isAdhan(IosNotification n) => n.channelId == 'adhan_makkah';

  test('لا يتجاوز حد iOS ويضمن سبعة أيام أذان مع كل التنبيهات', () {
    final kahf = note(DateTime(2026, 12, 25, 9), surah: 18);
    final plan = planIosNotifications(
        adhan: adhan, reminders: [...preAdhan, kahf], adhkar: adhkar, now: now);
    expect(plan.length, iosPendingLimit);
    expect(plan.where(isAdhan).length, iosMinAdhan);
    expect(plan, contains(kahf));
    expect(plan.where((n) => n.daily).length, adhkar.length);
    expect(plan.where((n) => !n.daily).every((n) => n.time.isAfter(now)), isTrue);
  });

  test('بلا تنبيهات أخرى تذهب كل الخانات للأذان، متصلاً بلا فجوات', () {
    final plan =
        planIosNotifications(adhan: adhan, reminders: const [], adhkar: const [], now: now);
    expect(plan.length, iosPendingLimit);
    final times = plan.where(isAdhan).map((n) => n.time).toList();
    expect(times, adhan.where((n) => n.time.isAfter(now)).take(63).map((n) => n.time));
    // تذكير التجديد يسبق آخر أذان مجدول.
    final renew = plan.singleWhere((n) => !isAdhan(n));
    expect(renew.time.isBefore(times.last), isTrue);
  });

  test('إيقاف الأذان يترك التنبيهات الأخرى فقط', () {
    final plan = planIosNotifications(
        adhan: const [], reminders: preAdhan, adhkar: const [], now: now);
    expect(plan.length, iosPendingLimit);
    expect(plan.any(isAdhan), isFalse);
  });

  test('أذكار iOS يومية بكل الفئات', () {
    expect(adhkar.length, 10);
    expect(adhkar.every((n) => n.daily), isTrue);
    expect(adhkar.first.body, 'نص');
  });

  test('لكل صوت ملف في حزمة iOS مسجّل في مشروع Xcode، والصامت بلا صوت', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final channels = [
      for (final m in Muezzins.all)
        if (!Muezzins.isSilent(m.id)) m.adhanChannelId,
      for (final s in AdhkarSounds.all)
        if (!AdhkarSounds.isSilent(s.id)) s.channelId,
    ];
    for (final c in channels) {
      final file = iosSoundFor(c).file!;
      expect(File('ios/Runner/Sounds/$file').existsSync(), isTrue, reason: file);
      expect(project, contains('$file in Resources'));
      expect(iosSoundFor('${c}_silent').play, isFalse);
    }
    expect(iosSoundFor('adhan_silent').play, isFalse);
    expect(iosSoundFor('adhkar_silent').play, isFalse);
    expect(iosSoundFor(null), (play: true, file: null));
  });
}
