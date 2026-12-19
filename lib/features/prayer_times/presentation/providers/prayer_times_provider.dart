import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../data/repositories/prayer_times_repository_impl.dart';
import '../../domain/entities/prayer.dart';
import '../../domain/entities/prayer_time.dart';
import '../../domain/repositories/prayer_times_repository.dart';
import '../../../../shared/providers/location_provider.dart';

export '../../../../shared/providers/location_provider.dart'
    show prayerTimesLocalDatasourceProvider;

/// المستودع يُعاد إنشاؤه تلقائياً عند تغيير طريقة الحساب أو مذهب العصر.
final prayerTimesRepositoryProvider = Provider<PrayerTimesRepository>((ref) {
  final local = ref.watch(prayerTimesLocalDatasourceProvider);
  final settings = ref.watch(appSettingsRepositoryProvider);
  ref.watch(calculationMethodIdProvider);
  ref.watch(asrHanafiProvider);
  ref.watch(ramadanAdjustProvider);
  return PrayerTimesRepositoryImpl(local, settings);
});

/// تاريخ اليوم المحلي — يتجدد تلقائياً عند منتصف الليل فتتحدث كل الأوقات المعتمدة عليه.
final currentDayProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final nextMidnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(nextMidnight.difference(now) + const Duration(seconds: 2), () {
    ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);
  return DateTime(now.year, now.month, now.day);
});

/// اسم طريقة الحساب المستخدمة فعلياً (بعد حلّ «تلقائي»).
final effectiveCalculationMethodIdProvider = FutureProvider<String>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final location = await ref.watch(effectiveLocationProvider.future);
  if (repo is PrayerTimesRepositoryImpl) return repo.effectiveMethodId(location);
  return ref.watch(calculationMethodIdProvider);
});

final prayerTimesForTodayProvider = FutureProvider<PrayerTime>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final day = ref.watch(currentDayProvider);
  final location = await ref.watch(effectiveLocationProvider.future);
  return repo.getPrayerTimes(day, location);
});

/// أوقات الصلاة ليوم غد.
final prayerTimesTomorrowProvider = FutureProvider<PrayerTime>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final day = ref.watch(currentDayProvider);
  final location = await ref.watch(effectiveLocationProvider.future);
  return repo.getPrayerTimes(DateTime(day.year, day.month, day.day + 1), location);
});

/// جدول أوقات الصلاة لعدة أيام قادمة (لعرض الجدول الأسبوعي/الشهري).
final prayerTimesRangeProvider = FutureProvider.family<List<PrayerTime>, int>((ref, days) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final day = ref.watch(currentDayProvider);
  final location = await ref.watch(effectiveLocationProvider.future);
  return repo.getPrayerTimesRange(day, days, location);
});

/// الصلاة الحالية والقادمة — يتحدّث تلقائياً لحظة دخول وقت الصلاة القادمة.
final currentAndNextPrayerProvider = FutureProvider<
    ({Prayer? current, Prayer? next, DateTime? nextTime})>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  ref.watch(currentDayProvider);
  final location = await ref.watch(effectiveLocationProvider.future);
  final result = await repo.getCurrentAndNext(DateTime.now(), location);
  final nextTime = result.nextTime;
  if (nextTime != null) {
    final wait = nextTime.difference(DateTime.now()) + const Duration(seconds: 1);
    final timer = Timer(wait.isNegative ? const Duration(seconds: 1) : wait, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return result;
});
