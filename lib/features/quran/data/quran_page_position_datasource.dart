import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// يحفظ آخر موقع قراءة في السورة (رقم السورة + رقم الصفحة داخل السورة).
class QuranPagePositionDatasource {
  QuranPagePositionDatasource(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'quran_reading_position';

  /// يحمّل آخر صفحة محفوظة لسورة معينة. يرجع null إن لم يُحفظ شيء لهذه السورة.
  int? getSavedPageForSurah(int surahNumber) {
    final json = _prefs.getString(_key);
    if (json == null || json.isEmpty) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final savedSurah = (map['surah'] as num?)?.toInt();
      if (savedSurah != surahNumber) return null;
      final page = (map['page'] as num?)?.toInt();
      return page;
    } catch (_) {
      return null;
    }
  }

  /// آخر سورة وصفحة قُرئت (لزر «متابعة القراءة»).
  ({int surah, int page})? get lastPosition {
    final json = _prefs.getString(_key);
    if (json == null || json.isEmpty) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final surah = (map['surah'] as num?)?.toInt();
      if (surah == null || surah < 1 || surah > 114) return null;
      return (surah: surah, page: (map['page'] as num?)?.toInt() ?? 0);
    } catch (_) {
      return null;
    }
  }

  /// يحفظ رقم السورة ورقم الصفحة الحالية (0-based).
  Future<void> savePosition(int surahNumber, int pageIndex) async {
    await _prefs.setString(
      _key,
      jsonEncode({'surah': surahNumber, 'page': pageIndex}),
    );
  }
}
