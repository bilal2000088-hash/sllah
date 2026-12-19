import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../prayer_times/domain/entities/prayer.dart';

enum PrayerStatus { none, onTime, qada }

/// سجل الصلوات اليومي: لكل يوم خمس خانات (لم تُسجّل / في وقتها / قضاء).
class PrayerLog {
  const PrayerLog(this._days);

  /// yyyy-MM-dd → خمسة أرقام، رقم لكل صلاة (0 أو 1 أو 2).
  final Map<String, String> _days;

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  PrayerStatus status(DateTime day, PrayerType type) {
    final s = _days[dayKey(day)];
    if (s == null) return PrayerStatus.none;
    return PrayerStatus.values[int.parse(s[type.index])];
  }

  int doneCount(DateTime day) =>
      PrayerType.values.where((t) => status(day, t) != PrayerStatus.none).length;

  PrayerLog set(DateTime day, PrayerType type, PrayerStatus value) {
    final chars = (_days[dayKey(day)] ?? '00000').split('');
    chars[type.index] = '${value.index}';
    return PrayerLog({..._days, dayKey(day): chars.join()});
  }

  /// آخر سبعة أيام، الأقدم أولاً، وآخرها [today].
  static List<DateTime> lastWeek(DateTime today) =>
      [for (var i = 6; i >= 0; i--) DateTime(today.year, today.month, today.day - i)];

  ({int onTime, int qada}) weekTotals(DateTime today) {
    var onTime = 0, qada = 0;
    for (final d in lastWeek(today)) {
      for (final t in PrayerType.values) {
        switch (status(d, t)) {
          case PrayerStatus.onTime:
            onTime++;
          case PrayerStatus.qada:
            qada++;
          case PrayerStatus.none:
        }
      }
    }
    return (onTime: onTime, qada: qada);
  }

  /// أيام متتالية سُجّلت فيها الصلوات الخمس. اليوم الحالي لا يقطع السلسلة قبل أن ينتهي.
  int streak(DateTime today) {
    var n = doneCount(today) == 5 ? 1 : 0;
    for (var i = 1;; i++) {
      if (doneCount(DateTime(today.year, today.month, today.day - i)) < 5) return n;
      n++;
    }
  }
}

class PrayerLogStore {
  PrayerLogStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'prayer_log';
  static const _keepDays = 400;

  PrayerLog load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const PrayerLog({});
    try {
      final valid = RegExp(r'^[012]{5}$');
      return PrayerLog({
        for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
          if (valid.hasMatch('${e.value}')) e.key: '${e.value}',
      });
    } catch (_) {
      return const PrayerLog({});
    }
  }

  Future<void> save(PrayerLog log) {
    final keys = log._days.keys.toList()..sort();
    final kept = keys.length > _keepDays ? keys.sublist(keys.length - _keepDays) : keys;
    return _prefs.setString(_key, jsonEncode({for (final k in kept) k: log._days[k]}));
  }
}
