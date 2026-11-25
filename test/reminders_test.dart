import 'package:flutter_test/flutter_test.dart';
import 'package:sllah/features/notifications/data/notification_service.dart';
import 'package:sllah/features/notifications/domain/muezzin.dart';

void main() {
  // الأربعاء 25 نوفمبر 2026، الساعة 10:00
  final now = DateTime(2026, 11, 25, 10);

  List<({String name, String nameAr, DateTime time})> day(DateTime d) => [
        (name: 'Fajr', nameAr: 'الفجر', time: DateTime(d.year, d.month, d.day, 5)),
        (name: 'Dhuhr', nameAr: 'الظهر', time: DateTime(d.year, d.month, d.day, 12)),
        (name: 'Asr', nameAr: 'العصر', time: DateTime(d.year, d.month, d.day, 15)),
        (name: 'Maghrib', nameAr: 'المغرب', time: DateTime(d.year, d.month, d.day, 17)),
        (name: 'Isha', nameAr: 'العشاء', time: DateTime(d.year, d.month, d.day, 19)),
      ];

  test('pre-adhan alerts skip past prayers and use the chosen offset', () {
    final list = NotificationService.buildReminderEntries(
      prayers: day(now),
      preAdhanMinutes: 10,
      kahfEnabled: false,
      now: now,
    );
    expect(list.map((e) => e['title']), [
      'اقترب أذان الظهر',
      'اقترب أذان العصر',
      'اقترب أذان المغرب',
      'اقترب أذان العشاء',
    ]);
    expect(list.first['epochMs'], DateTime(2026, 11, 25, 11, 50).millisecondsSinceEpoch);
    expect(list.map((e) => e['id']).toSet().length, list.length);
  });

  test('pre-adhan off and kahf off gives an empty list (cancels old alarms)', () {
    final list = NotificationService.buildReminderEntries(
      prayers: day(now),
      preAdhanMinutes: 0,
      kahfEnabled: false,
      now: now,
    );
    expect(list, isEmpty);
  });

  test('pre-adhan alerts are limited to the scheduling window', () {
    final prayers = [
      for (var i = 0; i < 30; i++) ...day(now.add(Duration(days: i))),
    ];
    final list = NotificationService.buildReminderEntries(
      prayers: prayers,
      preAdhanMinutes: 5,
      kahfEnabled: false,
      now: now,
    );
    final last = DateTime.fromMillisecondsSinceEpoch(list.last['epochMs'] as int);
    expect(last.isBefore(now.add(const Duration(days: NotificationService.preAdhanScheduleDays))), isTrue);
    expect(list.length, lessThanOrEqualTo(90));
  });

  test('kahf reminder lands on the next two Fridays at 9:00 and opens surah 18', () {
    final list = NotificationService.buildReminderEntries(
      prayers: const [],
      preAdhanMinutes: 0,
      kahfEnabled: true,
      now: now,
    );
    expect(list, hasLength(2));
    final times = list.map((e) => DateTime.fromMillisecondsSinceEpoch(e['epochMs'] as int)).toList();
    expect(times, [DateTime(2026, 11, 27, 9), DateTime(2026, 12, 4, 9)]);
    expect(list.every((e) => e['openSurah'] == 18), isTrue);
  });

  test('kahf reminder on Friday after 9:00 moves to next Friday', () {
    final fridayNoon = DateTime(2026, 11, 27, 12);
    final list = NotificationService.buildReminderEntries(
      prayers: const [],
      preAdhanMinutes: 0,
      kahfEnabled: true,
      now: fridayNoon,
    );
    expect(DateTime.fromMillisecondsSinceEpoch(list.first['epochMs'] as int), DateTime(2026, 12, 4, 9));
  });

  test('new muezzins are listed with their raw sound files', () {
    for (final id in ['sabah_fakhri', 'aaqib_azeez']) {
      final m = Muezzins.getById(id);
      expect(m.id, id);
      expect(m.rawResource, startsWith('adhan_'));
    }
  });
}
