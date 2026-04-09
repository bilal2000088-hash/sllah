import 'package:adhan_dart/adhan_dart.dart' hide Prayer;
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import '../../../../core/constants/app_constants.dart';
import '../../../settings/data/app_settings_repository.dart';
import '../../domain/entities/prayer.dart' as domain;
import '../../domain/entities/prayer_time.dart';
import '../../domain/repositories/prayer_times_repository.dart';
import '../datasources/prayer_times_local_datasource.dart';

/// حساب أوقات الصلاة باستخدام adhan_dart.
/// يستخدم الطريقة المختارة في الإعدادات (رابطة العالم الإسلامي، هيئة مصر، إلخ).
class PrayerTimesRepositoryImpl implements PrayerTimesRepository {
  PrayerTimesRepositoryImpl(this._local, this._settings);

  final PrayerTimesLocalDatasource _local;
  final AppSettingsRepository _settings;

  static bool _tzInitialized = false;

  static void _ensureTimezoneInitialized() {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
  }

  static String _resolveAutoCalculationMethodId(LocationParams? location) {
    // نستخدم المنطقة الزمنية كمدخل تقريبي لاختيار طريقة الحساب المناسبة.
    // يمكن لاحقاً تحسينها بربط مباشر برمز الدولة إذا توفّر.
    final tzId = location?.timeZoneId;
    if (tzId == null) return 'muslimWorldLeague';

    switch (tzId) {
      case 'Asia/Riyadh':
      case 'Asia/Aden':
        return 'ummAlQura';
      case 'Africa/Cairo':
        return 'egyptian';
      case 'Asia/Amman':
        return 'jordan';
      case 'Europe/Istanbul':
        return 'turkiye';
      case 'Africa/Casablanca':
        return 'morocco';
      case 'Asia/Karachi':
        return 'karachi';
      case 'Asia/Kuwait':
        return 'kuwait';
      case 'Asia/Qatar':
        return 'qatar';
      case 'Asia/Dubai':
        return 'dubai';
      case 'Asia/Singapore':
        return 'singapore';
      case 'Asia/Tehran':
        return 'tehran';
      case 'America/New_York':
      case 'America/Toronto':
      case 'America/Mexico_City':
      case 'America/Sao_Paulo':
      case 'America/Argentina/Buenos_Aires':
        return 'northAmerica';
      default:
        return 'muslimWorldLeague';
    }
  }

  static CalculationParameters _calculationParamsFor(String methodId, LocationParams? location) {
    final effectiveMethodId =
        methodId == 'auto' ? _resolveAutoCalculationMethodId(location) : methodId;

    switch (effectiveMethodId) {
      case 'jordan':
        // لا توجد طريقة "Jordan" ضمن adhan_dart، فنستخدم أقرب طريقة شائعة.
        return CalculationMethodParameters.muslimWorldLeague();
      case 'dubai':
        return CalculationMethodParameters.dubai();
      case 'egyptian':
        return CalculationMethodParameters.egyptian();
      case 'karachi':
        return CalculationMethodParameters.karachi();
      case 'kuwait':
        return CalculationMethodParameters.kuwait();
      case 'moonsightingCommittee':
        return CalculationMethodParameters.moonsightingCommittee();
      case 'morocco':
        return CalculationMethodParameters.morocco();
      case 'northAmerica':
        return CalculationMethodParameters.northAmerica();
      case 'other':
        return CalculationMethodParameters.other();
      case 'qatar':
        return CalculationMethodParameters.qatar();
      case 'singapore':
        return CalculationMethodParameters.singapore();
      case 'tehran':
        return CalculationMethodParameters.tehran();
      case 'turkiye':
        return CalculationMethodParameters.turkiye();
      case 'ummAlQura':
        return CalculationMethodParameters.ummAlQura();
      case 'muslimWorldLeague':
      default:
        return CalculationMethodParameters.muslimWorldLeague();
    }
  }

  @override
  Future<PrayerTime> getPrayerTimes(DateTime date, LocationParams? location) async {
    _ensureTimezoneInitialized();
    final params = await _resolveLocation(location);
    final coordinates = Coordinates(params.latitude, params.longitude);
    final calculationParams =
        _calculationParamsFor(_settings.calculationMethodId, location);

    final prayerTimes = PrayerTimes(
      coordinates: coordinates,
      date: date,
      calculationParameters: calculationParams,
      precision: true,
    );

    // تحويل أوقات UTC إلى وقت الموقع: إما بمعرف المنطقة أو بإزاحة من خط الطول
    DateTime toLocationTime(DateTime utc) {
      if (params.timeZoneId != null) {
        final location = tz.getLocation(params.timeZoneId!);
        final tzDt = tz.TZDateTime.from(utc, location);
        return DateTime(
          tzDt.year,
          tzDt.month,
          tzDt.day,
          tzDt.hour,
          tzDt.minute,
          tzDt.second,
        );
      }
      // عند عدم وجود معرف المنطقة: استخدام إزاحة UTC من خط طول الموقع (تقريب شائع)
      final offsetHours = (params.longitude / 15.0).round();
      return utc.add(Duration(hours: offsetHours));
    }

    final prayers = [
      domain.Prayer(type: domain.PrayerType.fajr, time: toLocationTime(prayerTimes.fajr)),
      domain.Prayer(type: domain.PrayerType.dhuhr, time: toLocationTime(prayerTimes.dhuhr)),
      domain.Prayer(type: domain.PrayerType.asr, time: toLocationTime(prayerTimes.asr)),
      domain.Prayer(type: domain.PrayerType.maghrib, time: toLocationTime(prayerTimes.maghrib)),
      domain.Prayer(type: domain.PrayerType.isha, time: toLocationTime(prayerTimes.isha)),
    ];

    return PrayerTime(
      date: date,
      prayers: prayers,
      sunrise: toLocationTime(prayerTimes.sunrise),
    );
  }

  @override
  Future<({domain.Prayer? current, domain.Prayer? next, DateTime? nextTime})> getCurrentAndNext(
    DateTime now,
    LocationParams? location,
  ) async {
    final prayerTime = await getPrayerTimes(now, location);
    final list = prayerTime.prayers;
    domain.Prayer? current;
    domain.Prayer? next;
    DateTime? nextTime;

    for (var i = 0; i < list.length; i++) {
      if (now.isBefore(list[i].time)) {
        next = list[i];
        nextTime = list[i].time;
        if (i > 0) current = list[i - 1];
        break;
      }
    }
    if (next == null && list.isNotEmpty) {
      current = list.last;
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final tomorrowTimes = await getPrayerTimes(tomorrow, location);
      next = tomorrowTimes.prayers.first;
      nextTime = next.time;
    }

    return (current: current, next: next, nextTime: nextTime);
  }

  @override
  Future<void> cacheLocation(LocationParams location) async {
    await _local.cacheLocation(location);
  }

  Future<LocationParams> _resolveLocation(LocationParams? location) async {
    if (location != null) {
      await cacheLocation(location);
      return location;
    }
    final cached = await _local.getCachedLocation();
    return cached ??
        const LocationParams(
          latitude: AppConstants.defaultLatitude,
          longitude: AppConstants.defaultLongitude,
        );
  }
}
