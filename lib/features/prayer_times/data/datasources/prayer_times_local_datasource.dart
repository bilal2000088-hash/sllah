import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/repositories/prayer_times_repository.dart';

abstract class PrayerTimesLocalDatasource {
  Future<LocationParams?> getCachedLocation();
  Future<void> cacheLocation(LocationParams location);
}

const String _kLat = 'prayer_cache_lat';
const String _kLng = 'prayer_cache_lng';
const String _kTz = 'prayer_cache_tz';
const String _kCountry = 'prayer_cache_country';

/// حفظ آخر موقع معروف بشكل دائم (SharedPreferences) حتى تبقى الأوقات صحيحة
/// بعد إعادة تشغيل التطبيق أو عند تعذّر الحصول على الموقع.
class PrayerTimesLocalDatasourceImpl implements PrayerTimesLocalDatasource {
  PrayerTimesLocalDatasourceImpl(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<LocationParams?> getCachedLocation() async {
    final lat = _prefs.getDouble(_kLat);
    final lng = _prefs.getDouble(_kLng);
    if (lat == null || lng == null) return null;
    return LocationParams(
      latitude: lat,
      longitude: lng,
      timeZoneId: _prefs.getString(_kTz),
      countryCode: _prefs.getString(_kCountry),
    );
  }

  @override
  Future<void> cacheLocation(LocationParams location) async {
    await _prefs.setDouble(_kLat, location.latitude);
    await _prefs.setDouble(_kLng, location.longitude);
    if (location.timeZoneId != null) {
      await _prefs.setString(_kTz, location.timeZoneId!);
    }
    if (location.countryCode != null) {
      await _prefs.setString(_kCountry, location.countryCode!);
    }
  }
}
