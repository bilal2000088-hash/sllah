import 'package:shared_preferences/shared_preferences.dart';
import '../domain/adhkar_sound.dart';

const String _keyAdhkarSoundId = 'adhkar_sound_id';
const String _keyMorningOffsetMin = 'adhkar_morning_offset_min';
const String _keyAfterPrayerOffsetMin = 'adhkar_after_prayer_offset_min';
const String _keySleepHour = 'adhkar_sleep_hour';
const String _keySleepMinute = 'adhkar_sleep_minute';
const String _keyWakeUpOffsetMin = 'adhkar_wake_up_offset_min';
const String _keyCustomReminderEnabled = 'adhkar_custom_reminder_enabled';
const String _keyCustomReminderHour = 'adhkar_custom_reminder_hour';
const String _keyCustomReminderMinute = 'adhkar_custom_reminder_minute';

/// إعدادات إشعارات الأذكار: الصوت وأوقات كل ظهور.
class AdhkarPreference {
  AdhkarPreference(this._prefs);

  final SharedPreferences _prefs;

  String get adhkarSoundId =>
      _prefs.getString(_keyAdhkarSoundId) ?? AdhkarSounds.defaultId;

  Future<void> setAdhkarSoundId(String id) async {
    await _prefs.setString(_keyAdhkarSoundId, id);
  }

  AdhkarSound get adhkarSound => AdhkarSounds.getById(adhkarSoundId);

  /// دقائق بعد الشروق لإشعار أذكار الصباح (افتراضي 10).
  int get morningOffsetMinutes => _prefs.getInt(_keyMorningOffsetMin) ?? 10;

  Future<void> setMorningOffsetMinutes(int minutes) async {
    await _prefs.setInt(_keyMorningOffsetMin, minutes);
  }

  /// دقائق بعد كل صلاة لإشعار أذكار بعد الصلاة (افتراضي 5).
  int get afterPrayerOffsetMinutes => _prefs.getInt(_keyAfterPrayerOffsetMin) ?? 5;

  Future<void> setAfterPrayerOffsetMinutes(int minutes) async {
    await _prefs.setInt(_keyAfterPrayerOffsetMin, minutes);
  }

  /// ساعة إشعار أذكار النوم (افتراضي 21).
  int get sleepHour => _prefs.getInt(_keySleepHour) ?? 21;

  /// دقيقة إشعار أذكار النوم (افتراضي 0).
  int get sleepMinute => _prefs.getInt(_keySleepMinute) ?? 0;

  Future<void> setSleepTime(int hour, int minute) async {
    await _prefs.setInt(_keySleepHour, hour);
    await _prefs.setInt(_keySleepMinute, minute);
  }

  /// دقائق بعد الفجر لإشعار أذكار الاستيقاظ (افتراضي 10).
  int get wakeUpOffsetMinutes => _prefs.getInt(_keyWakeUpOffsetMin) ?? 10;

  Future<void> setWakeUpOffsetMinutes(int minutes) async {
    await _prefs.setInt(_keyWakeUpOffsetMin, minutes);
  }

  /// تفعيل تذكير أذكار في وقت مخصص يومياً.
  bool get customReminderEnabled => _prefs.getBool(_keyCustomReminderEnabled) ?? false;

  Future<void> setCustomReminderEnabled(bool value) async {
    await _prefs.setBool(_keyCustomReminderEnabled, value);
  }

  /// ساعة وقت التذكير المخصص (0–23). افتراضي 8.
  int get customReminderHour => _prefs.getInt(_keyCustomReminderHour) ?? 8;

  /// دقيقة وقت التذكير المخصص (0–59). افتراضي 0.
  int get customReminderMinute => _prefs.getInt(_keyCustomReminderMinute) ?? 0;

  Future<void> setCustomReminderTime(int hour, int minute) async {
    await _prefs.setInt(_keyCustomReminderHour, hour);
    await _prefs.setInt(_keyCustomReminderMinute, minute);
  }
}
