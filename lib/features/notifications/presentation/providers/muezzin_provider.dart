import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../data/muezzin_preference.dart';
import '../../domain/muezzin.dart';

final muezzinPreferenceProvider = Provider<MuezzinPreference>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return MuezzinPreference(prefs);
});

/// معرف المؤذن المختار (قابل للتحديث من الواجهة).
final selectedMuezzinIdProvider =
    AsyncNotifierProvider<SelectedMuezzinNotifier, String>(SelectedMuezzinNotifier.new);

class SelectedMuezzinNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    return ref.read(muezzinPreferenceProvider).selectedMuezzinId;
  }

  Future<void> setSelected(String id) async {
    await ref.read(muezzinPreferenceProvider).setSelectedMuezzinId(id);
    state = AsyncData(id);
  }
}

/// المؤذن المختار حالياً (للقراءة والعرض).
final selectedMuezzinProvider = Provider<Muezzin>((ref) {
  final id = ref.watch(selectedMuezzinIdProvider).valueOrNull ?? Muezzins.defaultId;
  return Muezzins.getById(id);
});

/// معرف مؤذن أذان الفجر (اختياري). إن كان null يُستخدم المؤذن العام.
final fajrMuezzinIdProvider =
    AsyncNotifierProvider<FajrMuezzinIdNotifier, String?>(FajrMuezzinIdNotifier.new);

class FajrMuezzinIdNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    return ref.read(muezzinPreferenceProvider).fajrMuezzinId;
  }

  Future<void> setFajrMuezzinId(String? id) async {
    await ref.read(muezzinPreferenceProvider).setFajrMuezzinId(id);
    state = AsyncData(id);
  }
}
