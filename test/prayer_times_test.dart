import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sllah/features/prayer_times/data/datasources/prayer_times_local_datasource.dart';
import 'package:sllah/features/prayer_times/data/repositories/prayer_times_repository_impl.dart';
import 'package:sllah/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:sllah/features/settings/data/app_settings_repository.dart';

void main() {
  late SharedPreferences prefs;
  late PrayerTimesRepositoryImpl repo;

  const amman = LocationParams(latitude: 31.9539, longitude: 35.9106, countryCode: 'JO');
  const makkah = LocationParams(latitude: 21.4225, longitude: 39.8262, countryCode: 'SA');
  final day = DateTime(2026, 11, 10);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repo = PrayerTimesRepositoryImpl(
      PrayerTimesLocalDatasourceImpl(prefs),
      AppSettingsRepository(prefs),
    );
  });

  test('auto method follows the country', () {
    expect(PrayerTimesRepositoryImpl.resolveAutoCalculationMethodId(amman), 'jordanAwqaf');
    expect(PrayerTimesRepositoryImpl.resolveAutoCalculationMethodId(makkah), 'ummAlQura');
    expect(
      PrayerTimesRepositoryImpl.resolveAutoCalculationMethodId(
        const LocationParams(latitude: 30.04, longitude: 31.23, countryCode: 'EG'),
      ),
      'egyptian',
    );
  });

  test('times are ordered and rounded to the minute', () async {
    final t = await repo.getPrayerTimes(day, amman);
    final all = [t.prayers[0].time, t.sunrise, ...t.prayers.skip(1).map((p) => p.time)];
    for (var i = 1; i < all.length; i++) {
      expect(all[i].isAfter(all[i - 1]), isTrue, reason: 'index $i');
    }
    for (final d in all) {
      expect(d.second, 0);
    }
  });

  test('Amman dhuhr is near solar noon (UTC 09:20 ±10m)', () async {
    final t = await repo.getPrayerTimes(day, amman);
    final dhuhr = t.prayers[1].time.toUtc();
    final minutes = dhuhr.hour * 60 + dhuhr.minute;
    expect(minutes, inInclusiveRange(9 * 60 + 10, 9 * 60 + 30));
    expect(dhuhr.day, 10);
  });

  test('Umm al-Qura isha is 90 minutes after maghrib', () async {
    final t = await repo.getPrayerTimes(day, makkah);
    expect(t.prayers[4].time.difference(t.prayers[3].time).inMinutes, 90);
  });

  test('Hanafi asr is later than standard asr', () async {
    final std = await repo.getPrayerTimes(day, amman);
    await prefs.setBool('settings_asr_hanafi', true);
    final hanafi = await repo.getPrayerTimes(day, amman);
    expect(hanafi.prayers[2].time.isAfter(std.prayers[2].time), isTrue);
  });

  test('range covers consecutive days and next prayer is in the future', () async {
    final list = await repo.getPrayerTimesRange(day, 365, amman);
    expect(list.length, 365);
    expect(list.last.date, DateTime(2027, 11, 9));
    final now = DateTime.now();
    final cn = await repo.getCurrentAndNext(now, amman);
    expect(cn.nextTime!.isAfter(now), isTrue);
  });

  test('location is persisted', () async {
    await repo.cacheLocation(amman);
    final cached = await repo.getCachedLocation();
    expect(cached?.latitude, amman.latitude);
    expect(cached?.countryCode, 'JO');
  });
}
