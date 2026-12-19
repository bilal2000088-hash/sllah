import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sllah/core/utils/device_timezone.dart';
import 'package:sllah/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:sllah/shared/providers/location_provider.dart';
import 'package:sllah/shared/providers/shared_preferences_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String tz;
  setUp(() async => tz = await DeviceTimeZone.resolve(refresh: true));

  const makkah = {'prayer_cache_lat': 21.4225, 'prayer_cache_lng': 39.8262, 'prayer_cache_country': 'SA'};

  Future<(ProviderContainer, Completer<LocationParams?>, List<LocationParams?>)> open(
      Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    final gps = Completer<LocationParams?>();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      locationProvider.overrideWith((_) => gps.future),
    ]);
    addTearDown(c.dispose);
    final seen = <LocationParams?>[];
    c.listen(effectiveLocationProvider, (_, next) {
      if (next is AsyncData<LocationParams?>) seen.add(next.value);
    }, fireImmediately: true);
    await pumpEventQueue();
    return (c, gps, seen);
  }

  LocationParams at(double lat, double lng, String country) =>
      LocationParams(latitude: lat, longitude: lng, timeZoneId: tz, countryCode: country);

  test('saved location is used at once while GPS is still silent', () async {
    final (_, _, seen) = await open(makkah);
    expect(seen.single!.latitude, 21.4225);
    expect(seen.single!.timeZoneId, tz);
  });

  test('same place does not recompute, a new city does', () async {
    final (_, gps, seen) = await open(makkah);
    gps.complete(at(21.4230, 39.8265, 'SA'));
    await pumpEventQueue();
    expect(seen.length, 1);

    final (_, gps2, seen2) = await open(makkah);
    gps2.complete(at(24.4672, 39.6111, 'SA'));
    await pumpEventQueue();
    expect(seen2.map((l) => l!.latitude), [21.4225, 24.4672]);
  });

  test('location off or failing keeps the saved place', () async {
    final (_, gps, seen) = await open(makkah);
    gps.complete(null);
    await pumpEventQueue();
    expect(seen.length, 1);
    final (c, gps2, seen2) = await open(makkah);
    gps2.completeError(Exception('gps'));
    await pumpEventQueue();
    expect(seen2.length, 1);
    expect(c.read(effectiveLocationProvider).hasError, isFalse);
  });

  test('first run waits for GPS, and survives its failure', () async {
    final (_, gps, seen) = await open({});
    expect(seen, isEmpty);
    gps.complete(at(21.4225, 39.8262, 'SA'));
    await pumpEventQueue();
    expect(seen.single!.latitude, 21.4225);
    final (_, gps2, seen2) = await open({});
    gps2.completeError(Exception('gps'));
    await pumpEventQueue();
    expect(seen2, [null]);
  });

  test('a location found after a first run without one is picked up', () async {
    SharedPreferences.setMockInitialValues({});
    LocationParams? now;
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      locationProvider.overrideWith((_) async => now),
    ]);
    addTearDown(c.dispose);
    c.listen(effectiveLocationProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(effectiveLocationProvider).value, isNull);
    now = at(24.4672, 39.6111, 'SA');
    c.invalidate(locationProvider);
    await pumpEventQueue();
    expect(c.read(effectiveLocationProvider).value!.latitude, 24.4672);
  });
}
