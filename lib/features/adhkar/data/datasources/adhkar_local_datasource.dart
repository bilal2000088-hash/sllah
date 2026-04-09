import 'dart:convert';
import 'package:flutter/services.dart';
import '../../domain/entities/dhikr.dart';
import '../../domain/entities/dhikr_category.dart';

/// Loads adhkar from bundled JSON. Fallback to hardcoded list if asset missing.
class AdhkarLocalDatasource {
  static const _assetPaths = {
    'morning': 'assets/data/adhkar/morning.json',
    'evening': 'assets/data/adhkar/evening.json',
    'after_prayer': 'assets/data/adhkar/after_prayer.json',
    'sleep': 'assets/data/adhkar/sleep.json',
    'wake_up': 'assets/data/adhkar/wake_up.json',
  };

  Future<List<DhikrCategory>> loadAll() async {
    final list = <DhikrCategory>[];
    for (final entry in _assetPaths.entries) {
      try {
        final json = await rootBundle.loadString(entry.value);
        final map = jsonDecode(json) as Map<String, dynamic>;
        list.add(_parseCategory(entry.key, map));
      } catch (_) {
        list.add(_fallbackCategory(entry.key));
      }
    }
    return list;
  }

  DhikrCategory _parseCategory(String id, Map<String, dynamic> map) {
    final titleEn = map['title_en'] as String? ?? id;
    final titleAr = map['title_ar'] as String?;
    final list = (map['adhkar'] as List<dynamic>?)
            ?.map((e) => _parseDhikr(e as Map<String, dynamic>))
            .toList() ??
        [];
    return DhikrCategory(
      id: id,
      titleEn: titleEn,
      titleAr: titleAr,
      adhkar: list,
    );
  }

  Dhikr _parseDhikr(Map<String, dynamic> map) {
    return Dhikr(
      id: map['id'] as String? ?? '',
      arabic: map['arabic'] as String? ?? '',
      translation: map['translation'] as String?,
      audioPath: map['audio_path'] as String?,
      repeatCount: (map['repeat_count'] as num?)?.toInt() ?? 33,
      transliteration: map['transliteration'] as String?,
    );
  }

  DhikrCategory _fallbackCategory(String id) {
    final adhkar = _defaultAdhkar(id);
    final titles = {
      'morning': ('Morning Adhkar', 'أذكار الصباح'),
      'evening': ('Evening Adhkar', 'أذكار المساء'),
      'after_prayer': ('After Prayer Adhkar', 'أذكار بعد الصلاة'),
      'sleep': ('Sleep Adhkar', 'أذكار النوم'),
      'wake_up': ('Wake Up Adhkar', 'أذكار الاستيقاظ'),
    };
    final t = titles[id] ?? (id, null);
    return DhikrCategory(
      id: id,
      titleEn: t.$1,
      titleAr: t.$2,
      adhkar: adhkar,
    );
  }

  List<Dhikr> _defaultAdhkar(String categoryId) {
    const base = [
      ('subhanallah', 'سُبْحَانَ اللَّهِ', 'Glory be to Allah', 33),
      ('alhamdulillah', 'الْحَمْدُ لِلَّهِ', 'Praise be to Allah', 33),
      ('allahu_akbar', 'اللَّهُ أَكْبَرُ', 'Allah is the Greatest', 34),
    ];
    return base
        .asMap()
        .entries
        .map((e) {
          final r = e.value;
          return Dhikr(
            id: '${categoryId}_${e.key}',
            arabic: r.$2,
            translation: r.$3,
            repeatCount: r.$4,
          );
        })
        .toList();
  }
}
