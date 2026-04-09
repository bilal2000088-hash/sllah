import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// قطعة تجويد: نطاق أحرف (start حتى end) وقاعدة التجويد.
class TajweedSegment {
  const TajweedSegment({
    required this.start,
    required this.end,
    required this.rule,
  });

  final int start;
  final int end;
  final String rule;
}

/// ألوان قواعد التجويد (كما في المصاحف الملونة).
/// 🔴 الأحمر — الإدغام | 🔵 الأزرق — المد | 🟢 الأخضر — الغنة | 🟣 البنفسجي — الإخفاء
/// 🟠 البرتقالي — الإقلاب | ⚫ الأسود — الإظهار | 🟡 الأصفر — القلقلة
class TajweedColors {
  TajweedColors._();

  /// لون النص العادي (بدون قاعدة تجويد).
  static Color get defaultColor => const Color(0xFF2C2A26);

  /// 🔴 الإدغام
  static Color get idghaam => const Color(0xFFC62828);

  /// 🔵 المد (جميع أنواع المد)
  static Color get madd => const Color(0xFF1565C0);
  static Color get madd2 => const Color(0xFF1976D2);
  static Color get madd246 => const Color(0xFF42A5F5);
  static Color get madd6 => const Color(0xFF0D47A1);

  /// 🟢 الغنة
  static Color get ghunnah => const Color(0xFF2E7D32);

  /// 🟣 الإخفاء
  static Color get ikhfa => const Color(0xFF7B1FA2);

  /// 🟠 الإقلاب
  static Color get iqlab => const Color(0xFFE65100);

  /// ⚫ الإظهار
  static Color get idhaar => const Color(0xFF212121);

  /// 🟡 القلقلة
  static Color get qalqalah => const Color(0xFFF9A825);

  /// قواعد إضافية (همزة الوصل، لام شمسية، سكون) — ألوان قريبة من القائمة
  static Color get hamzatWasl => const Color(0xFF7B1FA2);
  static Color get lamShamsiyyah => const Color(0xFF7B1FA2);
  static Color get silent => const Color(0xFF455A64);

  static Color forRule(String rule) {
    final r = rule.toLowerCase();
    if (r.contains('idghaam') || r.contains('idgham')) return idghaam;
    if (r.startsWith('madd')) {
      if (r.contains('246')) return madd246;
      if (r.contains('_6') || r == 'madd_6') return madd6;
      if (r.contains('_2') || r == 'madd_2') return madd2;
      return madd;
    }
    if (r.contains('ghunnah') || r.contains('ghunna')) return ghunnah;
    if (r.contains('ikhfa')) return ikhfa;
    if (r.contains('iqlab')) return iqlab;
    if (r.contains('idhaar') || r.contains('izhar')) return idhaar;
    if (r.contains('qalqalah') || r.contains('qlq')) return qalqalah;
    if (r.contains('hamzat') && r.contains('wasl')) return hamzatWasl;
    if (r.contains('lam_shamsiyyah') || r.contains('lam shamsiyyah')) return lamShamsiyyah;
    if (r.contains('silent') || r.contains('waqf')) return silent;
    return defaultColor;
  }
}

/// تحميل بيانات التجويد: إمّا من ملف واحد (جميع السور) أو من ملفات surah_N.json.
class TajweedRepository {
  TajweedRepository._();
  static final TajweedRepository _instance = TajweedRepository._();
  static TajweedRepository get instance => _instance;

  final Map<int, Map<int, List<TajweedSegment>>> _cache = {};
  bool _fullLoaded = false;

  /// يرجع قائمة قطاعات التجويد للآية (رقم السورة، رقم الآية). الفارغ إن لم تُحمّل بيانات.
  List<TajweedSegment> getSegments(int surahNumber, int verseNumber) {
    final surahData = _cache[surahNumber];
    if (surahData == null) return [];
    final segments = surahData[verseNumber];
    return segments ?? [];
  }

  /// يحمّل تجويد السورة. إن وُجد ملف tajweed_full.json يُحمّل مرة واحدة لجميع السور.
  Future<void> loadSurah(int surahNumber) async {
    if (_fullLoaded) return;
    if (_cache.containsKey(surahNumber)) return;

    try {
      final json = await rootBundle.loadString(
        'assets/data/quran/tajweed/tajweed_full.json',
      );
      final list = jsonDecode(json) as List<dynamic>;
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final surah = (m['surah'] as num?)?.toInt() ?? 0;
        final ayah = (m['ayah'] as num?)?.toInt() ?? 0;
        final annotations = m['annotations'] as List<dynamic>?;
        if (surah < 1 || ayah < 1 || annotations == null) continue;
        final segments = annotations.map((e) {
          final a = e as Map<String, dynamic>;
          return TajweedSegment(
            start: (a['start'] as num?)?.toInt() ?? 0,
            end: (a['end'] as num?)?.toInt() ?? 0,
            rule: a['rule'] as String? ?? '',
          );
        }).toList();
        _cache.putIfAbsent(surah, () => {})[ayah] = segments;
      }
      _fullLoaded = true;
    } catch (_) {
      await _loadSurahFromFile(surahNumber);
    }
  }

  /// تحميل تجويد سورة واحدة من ملف surah_N.json (احتياطي).
  Future<void> _loadSurahFromFile(int surahNumber) async {
    if (_cache.containsKey(surahNumber)) return;
    try {
      final json = await rootBundle.loadString(
        'assets/data/quran/tajweed/surah_$surahNumber.json',
      );
      final data = jsonDecode(json) as Map<String, dynamic>;
      final verseMap = data['verse'] as Map<String, dynamic>?;
      if (verseMap == null) {
        _cache[surahNumber] = {};
        return;
      }
      final result = <int, List<TajweedSegment>>{};
      for (final entry in verseMap.entries) {
        final key = entry.key;
        if (!key.startsWith('verse_')) continue;
        final verseNum = int.tryParse(key.replaceFirst('verse_', '')) ?? 0;
        final list = entry.value as List<dynamic>?;
        if (list == null) continue;
        result[verseNum] = list.map((e) {
          final m = e as Map<String, dynamic>;
          return TajweedSegment(
            start: (m['start'] as num?)?.toInt() ?? 0,
            end: (m['end'] as num?)?.toInt() ?? 0,
            rule: m['rule'] as String? ?? '',
          );
        }).toList();
      }
      _cache[surahNumber] = result;
    } catch (_) {
      _cache[surahNumber] = {};
    }
  }

  /// يضمن تحميل تجويد السورة (لا يرمي خطأ إن لم يوجد الملف).
  Future<Map<int, List<TajweedSegment>>> getSurahTajweed(int surahNumber) async {
    await loadSurah(surahNumber);
    return Map.from(_cache[surahNumber] ?? {});
  }
}
