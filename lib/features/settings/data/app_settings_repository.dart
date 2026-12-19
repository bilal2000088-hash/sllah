import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// مفاتيح الحفظ الدائم (كل التغييرات تُحفظ وتُستعاد عند فتح التطبيق)
const String _keySoundEnabled = 'settings_sound_enabled';
const String _keyVolume = 'settings_volume'; // 0.0–1.0
const String _keyNotificationsEnabled = 'settings_notifications_enabled'; // قديم: للترحيل فقط
const String _keyAdhanNotificationsEnabled = 'settings_adhan_notifications_enabled';
const String _keyAdhkarNotificationsEnabled = 'settings_adhkar_notifications_enabled';
const String _keyThemeMode = 'settings_theme_mode'; // light, dark, system
const String _keyLocale = 'settings_locale'; // ar, en, system
const String _keyTimeFormat24 = 'settings_time_format_24'; // true = 24h, false = 12h
const String _keyCalculationMethod = 'settings_calculation_method'; // muslimWorldLeague, egyptian, etc.
const String _keyAsrHanafi = 'settings_asr_hanafi'; // true = المذهب الحنفي لصلاة العصر
const String _keyPreAdhanMinutes = 'settings_pre_adhan_minutes'; // 0 = إيقاف
const String _keyKahfReminder = 'settings_kahf_reminder';
const String _keySuhoorMinutes = 'settings_suhoor_minutes'; // 0 = إيقاف
const String _keyRamadanAdjust = 'settings_ramadan_adjust'; // -1, 0, 1
const String _keyLaunchCount = 'app_launch_count';
const String _keyRatePromptDone = 'app_rate_prompt_done';

/// تخزين واسترجاع إعدادات التطبيق: صوت الإشعارات، تفعيل الإشعارات، الثيم (فاتح/غامق/تلقائي)، اللغة (عربي/إنجليزي/تلقائي).
/// كل التغييرات تُحفظ في SharedPreferences وتُحمّل عند بدء التشغيل.
class AppSettingsRepository {
  AppSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  // ——— صوت الإشعارات ———
  bool get soundEnabled => _prefs.getBool(_keySoundEnabled) ?? true;
  Future<void> setSoundEnabled(bool value) =>
      _prefs.setBool(_keySoundEnabled, value);

  // ——— مستوى الصوت (0.0 = صامت، 1.0 = أقصى) ———
  double get volume {
    final v = _prefs.getDouble(_keyVolume);
    if (v == null || v < 0 || v > 1) return 1.0;
    return v;
  }
  Future<void> setVolume(double value) =>
      _prefs.setDouble(_keyVolume, value.clamp(0.0, 1.0));

  // ——— تفعيل إشعارات الأذان ———
  /// افتراضيًا مفعل.
  bool get adhanNotificationsEnabled =>
      _prefs.getBool(_keyAdhanNotificationsEnabled) ?? _prefs.getBool(_keyNotificationsEnabled) ?? true;
  Future<void> setAdhanNotificationsEnabled(bool value) =>
      _prefs.setBool(_keyAdhanNotificationsEnabled, value);

  // ——— تفعيل إشعارات الأذكار ———
  /// افتراضيًا غير مفعل.
  bool get adhkarNotificationsEnabled =>
      _prefs.getBool(_keyAdhkarNotificationsEnabled) ?? _prefs.getBool(_keyNotificationsEnabled) ?? false;
  Future<void> setAdhkarNotificationsEnabled(bool value) =>
      _prefs.setBool(_keyAdhkarNotificationsEnabled, value);

  /// قديم: للتوافق مع واجهة واحدة سابقة (تُستخدم للترحيل فقط).
  bool get notificationsEnabled =>
      adhanNotificationsEnabled || adhkarNotificationsEnabled;
  Future<void> setNotificationsEnabled(bool value) async {
    await setAdhanNotificationsEnabled(value);
    await setAdhkarNotificationsEnabled(value);
  }

  // ——— الوضع الليلي ———
  ThemeMode get themeMode {
    final s = _prefs.getString(_keyThemeMode);
    if (s == 'dark') return ThemeMode.dark;
    if (s == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }
  Future<void> setThemeMode(ThemeMode mode) async {
    final String value;
    switch (mode) {
      case ThemeMode.dark:
        value = 'dark';
        break;
      case ThemeMode.light:
        value = 'light';
        break;
      case ThemeMode.system:
        value = 'system';
        break;
    }
    await _prefs.setString(_keyThemeMode, value);
  }

  // ——— اللغة ———
  /// القيم: 'ar', 'en', 'system'
  String get localeCode => _prefs.getString(_keyLocale) ?? 'system';
  Future<void> setLocaleCode(String code) =>
      _prefs.setString(_keyLocale, code);

  // ——— صيغة الوقت (12 ساعة / 24 ساعة) ———
  /// true = 24 ساعة، false = 12 ساعة (ص/م)
  bool get timeFormat24 => _prefs.getBool(_keyTimeFormat24) ?? false;
  Future<void> setTimeFormat24(bool value) =>
      _prefs.setBool(_keyTimeFormat24, value);

  // ——— طريقة حساب أوقات الصلاة ———
  /// القيم: muslimWorldLeague, egyptian, karachi, kuwait, ummAlQura, dubai, qatar, etc.
  String get calculationMethodId =>
      // افتراضيا: اختيار تلقائي مناسب بناءً على الموقع/المنطقة الزمنية.
      _prefs.getString(_keyCalculationMethod) ?? 'auto';
  Future<void> setCalculationMethodId(String value) =>
      _prefs.setString(_keyCalculationMethod, value);

  // ——— مذهب حساب العصر ———
  /// false = الجمهور (الشافعي/المالكي/الحنبلي)، true = الحنفي (ظل المثلين).
  bool get asrHanafi => _prefs.getBool(_keyAsrHanafi) ?? false;
  Future<void> setAsrHanafi(bool value) => _prefs.setBool(_keyAsrHanafi, value);

  // ——— تنبيه قبل الأذان ———
  /// عدد الدقائق قبل الأذان (0 = إيقاف). القيم المتاحة في [preAdhanOptions].
  static const List<int> preAdhanOptions = [0, 5, 10, 15, 20, 30];
  int get preAdhanMinutes {
    final v = _prefs.getInt(_keyPreAdhanMinutes) ?? 0;
    return preAdhanOptions.contains(v) ? v : 0;
  }
  Future<void> setPreAdhanMinutes(int value) => _prefs.setInt(_keyPreAdhanMinutes, value);

  // ——— تذكير سورة الكهف يوم الجمعة (مفعل افتراضياً) ———
  bool get kahfReminder => _prefs.getBool(_keyKahfReminder) ?? true;
  Future<void> setKahfReminder(bool value) => _prefs.setBool(_keyKahfReminder, value);

  // ——— رمضان: تنبيه السحور (دقائق قبل الفجر، 0 = إيقاف) وإزاحة بداية الشهر ———
  static const List<int> suhoorOptions = [0, 30, 45, 60, 90];
  int get suhoorMinutes {
    final v = _prefs.getInt(_keySuhoorMinutes) ?? 45;
    return suhoorOptions.contains(v) ? v : 45;
  }
  Future<void> setSuhoorMinutes(int value) => _prefs.setInt(_keySuhoorMinutes, value);

  /// بداية رمضان قد تختلف يوماً عن تقويم أم القرى حسب إعلان البلد.
  int get ramadanAdjust => (_prefs.getInt(_keyRamadanAdjust) ?? 0).clamp(-1, 1);
  Future<void> setRamadanAdjust(int value) => _prefs.setInt(_keyRamadanAdjust, value.clamp(-1, 1));

  // ——— طلب التقييم: عدد مرات فتح التطبيق، وهل عُرض الطلب ———
  int get launchCount => _prefs.getInt(_keyLaunchCount) ?? 0;
  Future<int> incrementLaunchCount() async {
    final next = launchCount + 1;
    await _prefs.setInt(_keyLaunchCount, next);
    return next;
  }
  bool get ratePromptDone => _prefs.getBool(_keyRatePromptDone) ?? false;
  Future<void> setRatePromptDone() => _prefs.setBool(_keyRatePromptDone, true);
}
