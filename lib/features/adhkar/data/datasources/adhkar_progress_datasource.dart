import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// يحفظ تقدم الأذكار (العدد المتبقي لكل ذكر) في SharedPreferences ويُحمّل عند فتح التطبيق.
class AdhkarProgressDatasource {
  AdhkarProgressDatasource(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'adhkar_progress';

  Future<Map<String, int>> load() async {
    final json = _prefs.getString(_key);
    if (json == null || json.isEmpty) return {};
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> save(Map<String, int> progress) async {
    await _prefs.setString(_key, jsonEncode(progress));
  }
}
