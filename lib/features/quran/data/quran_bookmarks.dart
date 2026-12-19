import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

typedef AyahRef = ({int surah, int ayah});

/// علامات الآيات المفضلة، الأحدث أولاً.
class QuranBookmarks {
  QuranBookmarks(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'quran_bookmarks';

  List<AyahRef> all() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          (surah: ((e as List)[0] as num).toInt(), ayah: (e[1] as num).toInt()),
      ];
    } catch (_) {
      return [];
    }
  }

  bool contains(int surah, int ayah) => all().contains((surah: surah, ayah: ayah));

  Set<int> ayahsOf(int surah) => {for (final b in all()) if (b.surah == surah) b.ayah};

  /// يضيف العلامة أو يزيلها، ويعيد true إذا صارت مضافة.
  Future<bool> toggle(int surah, int ayah) async {
    final list = all();
    final ref = (surah: surah, ayah: ayah);
    final removed = list.remove(ref);
    if (!removed) list.insert(0, ref);
    await _prefs.setString(_key, jsonEncode([for (final b in list) [b.surah, b.ayah]]));
    return !removed;
  }
}
