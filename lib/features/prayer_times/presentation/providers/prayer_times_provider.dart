import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/datasources/prayer_times_local_datasource.dart';
import '../../data/repositories/prayer_times_repository_impl.dart';
import '../../domain/entities/prayer.dart';
import '../../domain/entities/prayer_time.dart';
import '../../domain/repositories/prayer_times_repository.dart';
import '../../../../shared/providers/location_provider.dart';

final prayerTimesLocalDatasourceProvider = Provider<PrayerTimesLocalDatasource>((ref) {
  return PrayerTimesLocalDatasourceImpl();
});

final prayerTimesRepositoryProvider = Provider<PrayerTimesRepository>((ref) {
  final local = ref.watch(prayerTimesLocalDatasourceProvider);
  final settings = ref.watch(appSettingsRepositoryProvider);
  return PrayerTimesRepositoryImpl(local, settings);
});

final prayerTimesForTodayProvider = FutureProvider<PrayerTime>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final location = await ref.watch(locationProvider.future);
  final date = DateTime.now();
  return repo.getPrayerTimes(date, location);
});

/// أوقات الصلاة ليوم غد (لجدولة إشعار الفجر التالي).
final prayerTimesTomorrowProvider = FutureProvider<PrayerTime>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final location = await ref.watch(locationProvider.future);
  final tomorrow = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day + 1,
  );
  return repo.getPrayerTimes(tomorrow, location);
});

final currentAndNextPrayerProvider = FutureProvider<
    ({Prayer? current, Prayer? next, DateTime? nextTime})>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final location = await ref.watch(locationProvider.future);
  return repo.getCurrentAndNext(DateTime.now(), location);
});
