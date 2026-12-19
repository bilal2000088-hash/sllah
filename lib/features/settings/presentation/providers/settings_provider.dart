import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../data/app_settings_repository.dart';

final appSettingsRepositoryProvider = Provider<AppSettingsRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppSettingsRepository(prefs);
});

// ——— صوت الإشعارات (تشغيل / كتم) ———
final soundEnabledProvider =
    StateNotifierProvider<SoundEnabledNotifier, bool>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return SoundEnabledNotifier(repo);
});

class SoundEnabledNotifier extends StateNotifier<bool> {
  SoundEnabledNotifier(this._repo) : super(_repo.soundEnabled);

  final AppSettingsRepository _repo;

  Future<void> setEnabled(bool value) async {
    await _repo.setSoundEnabled(value);
    state = value;
  }
}

// ——— مستوى الصوت (0.0–1.0) ———
final volumeProvider =
    StateNotifierProvider<VolumeNotifier, double>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return VolumeNotifier(repo);
});

class VolumeNotifier extends StateNotifier<double> {
  VolumeNotifier(this._repo) : super(_repo.volume);

  final AppSettingsRepository _repo;

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    await _repo.setVolume(clamped);
    state = clamped;
  }
}

// ——— تفعيل إشعارات الأذان ———
final adhanNotificationsEnabledProvider =
    StateNotifierProvider<AdhanNotificationsEnabledNotifier, bool>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return AdhanNotificationsEnabledNotifier(repo);
});

class AdhanNotificationsEnabledNotifier extends StateNotifier<bool> {
  AdhanNotificationsEnabledNotifier(this._repo) : super(_repo.adhanNotificationsEnabled);

  final AppSettingsRepository _repo;

  Future<void> setEnabled(bool value) async {
    await _repo.setAdhanNotificationsEnabled(value);
    state = value;
  }
}

// ——— تفعيل إشعارات الأذكار ———
final adhkarNotificationsEnabledProvider =
    StateNotifierProvider<AdhkarNotificationsEnabledNotifier, bool>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return AdhkarNotificationsEnabledNotifier(repo);
});

class AdhkarNotificationsEnabledNotifier extends StateNotifier<bool> {
  AdhkarNotificationsEnabledNotifier(this._repo) : super(_repo.adhkarNotificationsEnabled);

  final AppSettingsRepository _repo;

  Future<void> setEnabled(bool value) async {
    await _repo.setAdhkarNotificationsEnabled(value);
    state = value;
  }
}

/// للتوافق: true إذا كان الأذان أو الأذكار مفعّلين.
final notificationsEnabledProvider = Provider<bool>((ref) {
  final adhan = ref.watch(adhanNotificationsEnabledProvider);
  final adhkar = ref.watch(adhkarNotificationsEnabledProvider);
  return adhan || adhkar;
});

// ——— الوضع الليلي ———
final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return ThemeModeNotifier(repo);
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._repo) : super(_repo.themeMode);

  final AppSettingsRepository _repo;

  Future<void> setThemeMode(ThemeMode mode) async {
    await _repo.setThemeMode(mode);
    state = mode;
  }
}

// ——— اللغة ———
final localeCodeProvider =
    StateNotifierProvider<LocaleCodeNotifier, String>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return LocaleCodeNotifier(repo);
});

class LocaleCodeNotifier extends StateNotifier<String> {
  LocaleCodeNotifier(this._repo) : super(_repo.localeCode);

  final AppSettingsRepository _repo;

  Future<void> setLocaleCode(String code) async {
    await _repo.setLocaleCode(code);
    state = code;
  }
}

// ——— صيغة الوقت (12 ساعة / 24 ساعة) ———
final timeFormat24Provider =
    StateNotifierProvider<TimeFormat24Notifier, bool>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return TimeFormat24Notifier(repo);
});

class TimeFormat24Notifier extends StateNotifier<bool> {
  TimeFormat24Notifier(this._repo) : super(_repo.timeFormat24);

  final AppSettingsRepository _repo;

  Future<void> setTimeFormat24(bool value) async {
    await _repo.setTimeFormat24(value);
    state = value;
  }
}

// ——— طريقة حساب أوقات الصلاة ———
final calculationMethodIdProvider =
    StateNotifierProvider<CalculationMethodIdNotifier, String>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return CalculationMethodIdNotifier(repo);
});

class CalculationMethodIdNotifier extends StateNotifier<String> {
  CalculationMethodIdNotifier(this._repo) : super(_repo.calculationMethodId);

  final AppSettingsRepository _repo;

  Future<void> setCalculationMethodId(String value) async {
    await _repo.setCalculationMethodId(value);
    state = value;
  }
}

// ——— مذهب حساب العصر (حنفي / الجمهور) ———
final asrHanafiProvider =
    StateNotifierProvider<AsrHanafiNotifier, bool>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return AsrHanafiNotifier(repo);
});

class AsrHanafiNotifier extends StateNotifier<bool> {
  AsrHanafiNotifier(this._repo) : super(_repo.asrHanafi);

  final AppSettingsRepository _repo;

  Future<void> setHanafi(bool value) async {
    await _repo.setAsrHanafi(value);
    state = value;
  }
}

// ——— تنبيه قبل الأذان (دقائق، 0 = إيقاف) ———
final preAdhanMinutesProvider =
    StateNotifierProvider<PreAdhanMinutesNotifier, int>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return PreAdhanMinutesNotifier(repo);
});

class PreAdhanMinutesNotifier extends StateNotifier<int> {
  PreAdhanMinutesNotifier(this._repo) : super(_repo.preAdhanMinutes);

  final AppSettingsRepository _repo;

  Future<void> setMinutes(int value) async {
    await _repo.setPreAdhanMinutes(value);
    state = value;
  }
}

// ——— تذكير سورة الكهف يوم الجمعة ———
final kahfReminderProvider =
    StateNotifierProvider<KahfReminderNotifier, bool>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return KahfReminderNotifier(repo);
});

class KahfReminderNotifier extends StateNotifier<bool> {
  KahfReminderNotifier(this._repo) : super(_repo.kahfReminder);

  final AppSettingsRepository _repo;

  Future<void> setEnabled(bool value) async {
    await _repo.setKahfReminder(value);
    state = value;
  }
}

// ——— رمضان: تنبيه السحور وإزاحة بداية الشهر ———
final suhoorMinutesProvider = StateNotifierProvider<IntSettingNotifier, int>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return IntSettingNotifier(repo.suhoorMinutes, repo.setSuhoorMinutes);
});

final ramadanAdjustProvider = StateNotifierProvider<IntSettingNotifier, int>((ref) {
  final repo = ref.watch(appSettingsRepositoryProvider);
  return IntSettingNotifier(repo.ramadanAdjust, repo.setRamadanAdjust);
});

class IntSettingNotifier extends StateNotifier<int> {
  IntSettingNotifier(super.state, this._save);

  final Future<void> Function(int) _save;

  Future<void> set(int value) async {
    await _save(value);
    state = value;
  }
}
