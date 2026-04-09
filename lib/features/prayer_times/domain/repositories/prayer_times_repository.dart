import '../entities/prayer_time.dart';
import '../entities/prayer.dart';

/// Coordinates (lat/lng) and optional timezone identifier for calculation.
class LocationParams {
  const LocationParams({
    required this.latitude,
    required this.longitude,
    this.timeZoneId,
  });

  final double latitude;
  final double longitude;
  final String? timeZoneId;
}

abstract class PrayerTimesRepository {
  /// Get prayer times for [date] at [location].
  /// Uses cached coordinates if location is null (offline).
  Future<PrayerTime> getPrayerTimes(DateTime date, LocationParams? location);

  /// Get current prayer and next prayer for countdown.
  Future<({Prayer? current, Prayer? next, DateTime? nextTime})> getCurrentAndNext(
    DateTime now,
    LocationParams? location,
  );

  /// Cache last used location for offline use.
  Future<void> cacheLocation(LocationParams location);
}
