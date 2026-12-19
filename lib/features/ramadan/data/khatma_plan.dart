import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// خطة ختمة: توزيع 30 جزءاً على عدد من الأيام (لا يزيد عن 30).
class KhatmaPlan {
  const KhatmaPlan({required this.start, required this.days, this.done = const {}});

  final DateTime start;
  final int days;

  /// الأجزاء المقروءة (1..30).
  final Set<int> done;

  static const int totalJuz = 30;

  bool get isComplete => done.length >= totalJuz;
  double get progress => done.length / totalJuz;

  /// رقم اليوم في الخطة (يبدأ من 1؛ صفر أو أقل قبل البداية).
  int dayIndex(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays +
      1;

  /// أجزاء اليوم رقم [day] من الخطة.
  List<int> juzForDay(int day) {
    if (day < 1 || day > days) return const [];
    final from = totalJuz * (day - 1) ~/ days + 1;
    final to = totalJuz * day ~/ days;
    return [for (var j = from; j <= to; j++) j];
  }

  /// المطلوب اليوم: ورد اليوم وما فات من الأيام السابقة ولم يُقرأ.
  List<int> dueToday(DateTime now) {
    final day = dayIndex(now).clamp(0, days);
    final target = totalJuz * day ~/ days;
    return [for (var j = 1; j <= target; j++) if (!done.contains(j)) j];
  }

  KhatmaPlan toggle(int juz) {
    final next = {...done};
    if (!next.remove(juz)) next.add(juz);
    return KhatmaPlan(start: start, days: days, done: next);
  }

  Map<String, dynamic> toJson() => {
        'start': start.toIso8601String(),
        'days': days,
        'done': done.toList()..sort(),
      };

  static KhatmaPlan? fromJsonString(String? s) {
    if (s == null) return null;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      final days = (m['days'] as num).toInt();
      if (days < 1 || days > totalJuz) return null;
      return KhatmaPlan(
        start: DateTime.parse(m['start'] as String),
        days: days,
        done: {for (final j in m['done'] as List) (j as num).toInt()},
      );
    } catch (_) {
      return null;
    }
  }
}

class KhatmaStore {
  KhatmaStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'khatma_plan';

  KhatmaPlan? load() => KhatmaPlan.fromJsonString(_prefs.getString(_key));
  Future<void> save(KhatmaPlan plan) => _prefs.setString(_key, jsonEncode(plan.toJson()));
  Future<void> clear() => _prefs.remove(_key);
}
