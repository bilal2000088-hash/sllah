import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';

/// خطة حفظ سورة: عدد آيات جديدة كل يوم، مع مراجعة آخر ما حُفظ.
class HifzPlan {
  const HifzPlan({
    required this.surah,
    required this.totalAyahs,
    required this.perDay,
    this.memorized = 0,
    this.lastDone,
    this.completed = const [],
  });

  final int surah;
  final int totalAyahs;
  final int perDay;

  /// عدد الآيات المحفوظة من أول السورة.
  final int memorized;

  /// آخر يوم أُنجز فيه الورد (yyyy-MM-dd).
  final String? lastDone;

  /// السور التي اكتمل حفظها.
  final List<int> completed;

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool get surahComplete => memorized >= totalAyahs;
  bool doneOn(DateTime day) => lastDone == dayKey(day);

  /// الآيات الجديدة التالية (من، إلى)، أو null إذا اكتملت السورة.
  (int, int)? get newRange =>
      surahComplete ? null : (memorized + 1, math.min(memorized + perDay, totalAyahs));

  /// مراجعة آخر ثلاثة أيام من الحفظ.
  (int, int)? get reviewRange =>
      memorized == 0 ? null : (math.max(1, memorized - 3 * perDay + 1), memorized);

  HifzPlan markDone(DateTime day) {
    final range = newRange;
    if (range == null) return this;
    final nowComplete = range.$2 >= totalAyahs;
    return HifzPlan(
      surah: surah,
      totalAyahs: totalAyahs,
      perDay: perDay,
      memorized: range.$2,
      lastDone: dayKey(day),
      completed: nowComplete && !completed.contains(surah) ? [...completed, surah] : completed,
    );
  }

  Map<String, dynamic> toJson() => {
        'surah': surah,
        'total': totalAyahs,
        'perDay': perDay,
        'memorized': memorized,
        'lastDone': lastDone,
        'completed': completed,
      };

  static HifzPlan? fromJsonString(String? s) {
    if (s == null) return null;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      return HifzPlan(
        surah: (m['surah'] as num).toInt(),
        totalAyahs: (m['total'] as num).toInt(),
        perDay: (m['perDay'] as num).toInt(),
        memorized: (m['memorized'] as num).toInt(),
        lastDone: m['lastDone'] as String?,
        completed: [for (final c in m['completed'] as List) (c as num).toInt()],
      );
    } catch (_) {
      return null;
    }
  }
}

class HifzStore {
  HifzStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'hifz_plan';

  HifzPlan? load() => HifzPlan.fromJsonString(_prefs.getString(_key));
  Future<void> save(HifzPlan plan) => _prefs.setString(_key, jsonEncode(plan.toJson()));
}
