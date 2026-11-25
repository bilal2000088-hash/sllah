import '../entities/prayer_time.dart';
import '../entities/prayer.dart';

/// Coordinates (lat/lng), optional IANA timezone and ISO country code for calculation.
class LocationParams {
  const LocationParams({
    required this.latitude,
    required this.longitude,
    this.timeZoneId,
    this.countryCode,
  });

  final double latitude;
  final double longitude;

  /// معرّف المنطقة الزمنية (IANA) للجهاز عند تحديد الموقع، مثل Asia/Amman.
  final String? timeZoneId;

  /// رمز الدولة ISO (مثل JO, SA, EG) لاختيار طريقة الحساب الرسمية تلقائياً.
  final String? countryCode;

  LocationParams copyWith({String? timeZoneId, String? countryCode}) => LocationParams(
        latitude: latitude,
        longitude: longitude,
        timeZoneId: timeZoneId ?? this.timeZoneId,
        countryCode: countryCode ?? this.countryCode,
      );
}

abstract class PrayerTimesRepository {
  /// Get prayer times for [date] at [location].
  /// Uses the persisted last known coordinates if location is null (offline / no permission).
  Future<PrayerTime> getPrayerTimes(DateTime date, LocationParams? location);

  /// أوقات الصلاة لـ [days] يوماً بدءاً من [start] (شامل اليوم الأول).
  Future<List<PrayerTime>> getPrayerTimesRange(
    DateTime start,
    int days,
    LocationParams? location,
  );

  /// Get current prayer and next prayer for countdown.
  Future<({Prayer? current, Prayer? next, DateTime? nextTime})> getCurrentAndNext(
    DateTime now,
    LocationParams? location,
  );

  /// Persist last used location for offline use.
  Future<void> cacheLocation(LocationParams location);

  /// آخر موقع محفوظ (إن وجد).
  Future<LocationParams?> getCachedLocation();
}
