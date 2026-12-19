import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/shared_preferences_provider.dart';
import '../../prayer_times/domain/entities/prayer_time.dart';
import '../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../settings/presentation/providers/settings_provider.dart';
import '../data/khatma_plan.dart';
import '../data/ramadan_calendar.dart';

final ramadanPeriodProvider = Provider<RamadanPeriod>((ref) {
  return ramadanFor(ref.watch(currentDayProvider), adjust: ref.watch(ramadanAdjustProvider));
});

/// أوقات الصلاة لكل أيام رمضان (الإمساكية).
final ramadanTimesProvider = FutureProvider<List<PrayerTime>>((ref) async {
  final repo = ref.watch(prayerTimesRepositoryProvider);
  final period = ref.watch(ramadanPeriodProvider);
  final location = await ref.watch(effectiveLocationProvider.future);
  return repo.getPrayerTimesRange(period.start, period.days, location);
});

final khatmaProvider = StateNotifierProvider<KhatmaNotifier, KhatmaPlan?>((ref) {
  return KhatmaNotifier(KhatmaStore(ref.watch(sharedPreferencesProvider)));
});

class KhatmaNotifier extends StateNotifier<KhatmaPlan?> {
  KhatmaNotifier(this._store) : super(_store.load());
  final KhatmaStore _store;

  Future<void> start(DateTime from, int days) => _set(KhatmaPlan(start: from, days: days));

  Future<void> toggle(int juz) async {
    final plan = state;
    if (plan != null) await _set(plan.toggle(juz));
  }

  Future<void> clear() async {
    await _store.clear();
    state = null;
  }

  Future<void> _set(KhatmaPlan plan) async {
    state = plan;
    await _store.save(plan);
  }
}
