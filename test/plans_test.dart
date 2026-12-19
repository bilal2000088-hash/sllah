import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sllah/features/notifications/data/notification_service.dart';
import 'package:sllah/features/prayer_times/data/datasources/prayer_times_local_datasource.dart';
import 'package:sllah/features/prayer_times/data/repositories/prayer_times_repository_impl.dart';
import 'package:sllah/features/prayer_times/domain/entities/prayer.dart';
import 'package:sllah/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:sllah/features/quran/data/hifz_plan.dart';
import 'package:sllah/features/quran/data/juz_data.dart';
import 'package:sllah/features/quran/data/quran_bookmarks.dart';
import 'package:sllah/features/ramadan/data/khatma_plan.dart';
import 'package:sllah/features/ramadan/data/ramadan_calendar.dart';
import 'package:sllah/features/settings/data/app_settings_repository.dart';
import 'package:sllah/features/tracker/data/prayer_log.dart';

void main() {
  group('ramadan calendar', () {
    test('next Ramadan after December 2026 is 1448, in February 2027', () {
      final r = ramadanFor(DateTime(2026, 12, 19));
      expect(r.hijriYear, 1448);
      expect(r.start, DateTime(2027, 2, 8));
      expect(r.days, anyOf(29, 30));
      expect(r.dayNumber(DateTime(2027, 2, 8)), 1);
      expect(r.contains(DateTime(2027, 2, 7)), isFalse);
      expect(r.daysUntil(DateTime(2026, 12, 19)), 51);
    });

    test('stays on the same Ramadan through its last day, then moves on', () {
      final r = ramadanFor(DateTime(2027, 2, 8));
      final last = r.dayAt(r.days - 1);
      expect(ramadanFor(last).start, r.start);
      expect(ramadanFor(r.dayAt(r.days)).hijriYear, 1449);
    });

    test('moon-sighting adjustment shifts the whole month', () {
      for (final adj in [-1, 1]) {
        final base = ramadanFor(DateTime(2027, 2, 15));
        final r = ramadanFor(DateTime(2027, 2, 15), adjust: adj);
        expect(r.start, DateTime(base.start.year, base.start.month, base.start.day + adj));
        expect(ramadanFor(r.dayAt(r.days - 1), adjust: adj).start, r.start);
        expect(ramadanFor(r.start, adjust: adj).dayNumber(r.start), 1);
      }
    });

    test('Umm al-Qura Isha is 120 minutes after Maghrib in Ramadan, 90 otherwise', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PrayerTimesRepositoryImpl(
          PrayerTimesLocalDatasourceImpl(prefs), AppSettingsRepository(prefs));
      const makkah = LocationParams(latitude: 21.4225, longitude: 39.8262, countryCode: 'SA');
      const amman = LocationParams(latitude: 31.95, longitude: 35.91, countryCode: 'JO');
      Future<int> gap(DateTime d, LocationParams l) async {
        final t = await repo.getPrayerTimes(d, l);
        return t
            .getPrayer(PrayerType.isha)!
            .time
            .difference(t.getPrayer(PrayerType.maghrib)!.time)
            .inMinutes;
      }

      expect(await gap(DateTime(2027, 2, 7), makkah), closeTo(90, 1));
      expect(await gap(DateTime(2027, 2, 20), makkah), closeTo(120, 1));
      expect((await gap(DateTime(2027, 2, 20), amman) - await gap(DateTime(2027, 2, 7), amman)).abs(),
          lessThan(5));
    });
  });

  group('khatma', () {
    test('every plan length covers 30 juz exactly once', () {
      for (final days in [10, 15, 20, 29, 30]) {
        final p = KhatmaPlan(start: DateTime(2027, 2, 8), days: days);
        expect([for (var d = 1; d <= days; d++) ...p.juzForDay(d)], [for (var j = 1; j <= 30; j++) j]);
      }
    });

    test('missed juz stay due, done ones drop out, nothing before the start', () {
      var p = KhatmaPlan(start: DateTime(2027, 2, 8), days: 30);
      expect(p.dueToday(DateTime(2027, 2, 1)), isEmpty);
      p = p.toggle(1);
      expect(p.dueToday(DateTime(2027, 2, 10)), [2, 3]);
      expect(p.dueToday(DateTime(2027, 6, 1)).length, 29);
    });

    test('survives saving', () async {
      SharedPreferences.setMockInitialValues({});
      final store = KhatmaStore(await SharedPreferences.getInstance());
      await store.save(KhatmaPlan(start: DateTime(2027, 2, 8), days: 15, done: {3, 1}));
      expect(store.load()!.done, {1, 3});
      expect(store.load()!.days, 15);
    });
  });

  test('hifz plan advances, reviews and completes', () {
    final day = DateTime(2026, 12, 19);
    var p = const HifzPlan(surah: 112, totalAyahs: 4, perDay: 3);
    expect(p.newRange, (1, 3));
    expect(p.reviewRange, isNull);
    p = p.markDone(day);
    expect(p.doneOn(day), isTrue);
    expect(p.doneOn(DateTime(2026, 12, 20)), isFalse);
    expect(p.newRange, (4, 4));
    expect(p.reviewRange, (1, 3));
    p = p.markDone(day);
    expect(p.surahComplete, isTrue);
    expect(p.completed, [112]);
    expect(p.newRange, isNull);
  });

  test('prayer log counts, weekly totals and streak', () {
    final today = DateTime(2026, 12, 19);
    var log = const PrayerLog({});
    for (var i = 1; i <= 3; i++) {
      for (final t in PrayerType.values) {
        log = log.set(DateTime(2026, 12, 19 - i), t, PrayerStatus.onTime);
      }
    }
    log = log.set(today, PrayerType.fajr, PrayerStatus.qada);
    expect(log.streak(today), 3);
    expect(log.weekTotals(today), (onTime: 15, qada: 1));
    log = log.set(today, PrayerType.fajr, PrayerStatus.none);
    expect(log.doneCount(today), 0);
    expect(log.status(DateTime(2026, 12, 18), PrayerType.isha), PrayerStatus.onTime);
  });

  test('bookmarks toggle, newest first', () async {
    SharedPreferences.setMockInitialValues({});
    final b = QuranBookmarks(await SharedPreferences.getInstance());
    expect(await b.toggle(2, 255), isTrue);
    expect(await b.toggle(18, 10), isTrue);
    expect(b.all().first, (surah: 18, ayah: 10));
    expect(b.ayahsOf(2), {255});
    expect(await b.toggle(2, 255), isFalse);
    expect(b.contains(2, 255), isFalse);
  });

  test('juz lookup', () {
    expect(juzBoundaries.length, 30);
    expect(juzNumberOf(1, 1), 1);
    expect(juzNumberOf(2, 141), 1);
    expect(juzNumberOf(2, 142), 2);
    expect(juzNumberOf(114, 6), 30);
  });

  test('suhoor alerts fire before each future Fajr with their own ids', () {
    final now = DateTime(2027, 2, 8, 12);
    final list = NotificationService.buildReminderEntries(
      prayers: const [],
      preAdhanMinutes: 0,
      kahfEnabled: false,
      now: now,
      suhoorFajrTimes: [for (var i = 0; i < 30; i++) DateTime(2027, 2, 8 + i, 5, 30)],
      suhoorMinutes: 45,
    );
    expect(list.length, 29);
    expect(list.first['epochMs'], DateTime(2027, 2, 9, 4, 45).millisecondsSinceEpoch);
    expect(list.every((e) => (e['id'] as int) >= 700), isTrue);
  });
}
