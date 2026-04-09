import '../../domain/repositories/prayer_times_repository.dart';

abstract class PrayerTimesLocalDatasource {
  Future<LocationParams?> getCachedLocation();
  Future<void> cacheLocation(LocationParams location);
}

/// In-memory cache; replace with Hive box in production.
class PrayerTimesLocalDatasourceImpl implements PrayerTimesLocalDatasource {
  final Map<String, dynamic> _store = {};

  @override
  Future<LocationParams?> getCachedLocation() async {
    final lat = _store['lat'] as double?;
    final lng = _store['lng'] as double?;
    final tzId = _store['tz'] as String?;
    if (lat != null && lng != null) {
      return LocationParams(
        latitude: lat,
        longitude: lng,
        timeZoneId: tzId,
      );
    }
    return null;
  }

  @override
  Future<void> cacheLocation(LocationParams location) async {
    _store['lat'] = location.latitude;
    _store['lng'] = location.longitude;
    if (location.timeZoneId != null) {
      _store['tz'] = location.timeZoneId;
    }
  }
}
