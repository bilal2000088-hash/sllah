import 'package:shared_preferences/shared_preferences.dart';
import '../domain/muezzin.dart';

const String _keySelectedMuezzinId = 'selected_muezzin_id';
const String _keyFajrMuezzinId = 'fajr_muezzin_id';

/// حفظ واسترجاع المؤذن (صوت الأذان) المختار. يُحفظ في SharedPreferences ويُحمّل عند فتح التطبيق.
class MuezzinPreference {
  MuezzinPreference(this._prefs);

  final SharedPreferences _prefs;

  String get selectedMuezzinId =>
      _prefs.getString(_keySelectedMuezzinId) ?? Muezzins.defaultId;

  Future<void> setSelectedMuezzinId(String id) async {
    await _prefs.setString(_keySelectedMuezzinId, id);
  }

  Muezzin get selectedMuezzin => Muezzins.getById(selectedMuezzinId);

  /// مؤذن أذان الفجر فقط.
  /// عند عدم التخصيص يُستخدم [Muezzins.defaultFajrId] (علي بن أحمد ملا).
  /// عند اختيار «نفس صوت الأذان العام» يُخزّن قيمة فارغة وتُرجع null في الجدولة لاستخدام المؤذن العام.
  String? get fajrMuezzinId {
    final v = _prefs.getString(_keyFajrMuezzinId);
    if (v == null) return Muezzins.defaultFajrId; // أول استخدام: افتراضي الفجر
    if (v.isEmpty) return null; // المستخدم اختار نفس الأذان العام
    return v;
  }

  Future<void> setFajrMuezzinId(String? id) async {
    if (id == null) {
      await _prefs.setString(_keyFajrMuezzinId, ''); // فارغ = نفس الأذان العام
    } else {
      await _prefs.setString(_keyFajrMuezzinId, id);
    }
  }
}
