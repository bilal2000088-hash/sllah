import 'dart:convert';
import 'package:flutter/services.dart';
import 'surahs_data.dart';

/// One verse: number and Uthmani text.
class QuranVerse {
  const QuranVerse({required this.number, required this.text});
  final int number;
  final String text;
}

/// Loads full Quran from bundled JSON.
/// Supports: (1) risan format { "1": [{ "chapter", "verse", "text" }], ... }
///           (2) npm array format [{ "id", "verses": [{ "id", "text" }] }, ...]
class QuranRepository {
  QuranRepository._();
  static final QuranRepository _instance = QuranRepository._();
  static QuranRepository get instance => _instance;

  dynamic _cache;

  Future<dynamic> _load() async {
    if (_cache != null) return _cache!;
    final json = await rootBundle.loadString(
      'assets/data/quran/quran_uthmani.json',
    );
    _cache = jsonDecode(json);
    return _cache!;
  }

  /// Get verses for surah [surahNumber] (1–114).
  Future<List<QuranVerse>> getVerses(int surahNumber) async {
    final data = await _load();

    // Format 1: Map with string keys "1", "2", ...
    if (data is Map<String, dynamic>) {
      final list = data[surahNumber.toString()] as List<dynamic>?;
      if (list == null) return [];
      return list.map((e) {
        final m = e as Map<String, dynamic>;
        return QuranVerse(
          number: (m['verse'] as num?)?.toInt() ?? 0,
          text: m['text'] as String? ?? '',
        );
      }).toList();
    }

    // Format 2: Array of surahs with id and verses
    if (data is List<dynamic>) {
      if (surahNumber < 1 || surahNumber > data.length) return [];
      final surah = data[surahNumber - 1] as Map<String, dynamic>;
      final verses = surah['verses'] as List<dynamic>?;
      if (verses == null) return [];
      return verses.map((e) {
        final m = e as Map<String, dynamic>;
        return QuranVerse(
          number: (m['id'] as num?)?.toInt() ?? 0,
          text: m['text'] as String? ?? '',
        );
      }).toList();
    }

    return [];
  }

  /// Whether Bismillah should be shown at start of this surah (all except 1 and 9).
  static bool showBismillahForSurah(int surahNumber) {
    return surahNumber != 1 && surahNumber != 9;
  }

  static const String bismillah = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';
}
