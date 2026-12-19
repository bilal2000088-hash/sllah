import 'package:adhan_dart/adhan_dart.dart' hide Prayer;
import 'package:adhan_dart/adhan_dart.dart' as adhan show Prayer;
import '../../../ramadan/data/ramadan_calendar.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../settings/data/app_settings_repository.dart';
import '../../domain/entities/prayer.dart' as domain;
import '../../domain/entities/prayer_time.dart';
import '../../domain/repositories/prayer_times_repository.dart';
import '../datasources/prayer_times_local_datasource.dart';

/// حساب أوقات الصلاة محلياً (بدون إنترنت) باستخدام adhan_dart.
///
/// - الأوقات تُحسب لتاريخ اليوم المحلي وتُحوَّل من UTC إلى توقيت الجهاز
///   (فتطابق `DateTime.now()` دائماً ويتم احترام التوقيت الصيفي تلقائياً).
/// - الطريقة «تلقائي» تختار الجهة الرسمية حسب الدولة (أم القرى، الأوقاف الأردنية، المصرية...).
/// - الأوقات مقرّبة لأقرب دقيقة كما في التقاويم الرسمية.
class PrayerTimesRepositoryImpl implements PrayerTimesRepository {
  PrayerTimesRepositoryImpl(this._local, this._settings);

  final PrayerTimesLocalDatasource _local;
  final AppSettingsRepository _settings;

  /// اختيار طريقة الحساب الرسمية من رمز الدولة، ثم من المنطقة الزمنية كاحتياط.
  static String resolveAutoCalculationMethodId(LocationParams? location) {
    final cc = location?.countryCode?.toUpperCase();
    if (cc != null) {
      switch (cc) {
        case 'SA':
        case 'YE':
        case 'BH':
          return 'ummAlQura';
        case 'JO':
        case 'PS':
          return 'jordanAwqaf';
        case 'EG':
        case 'SD':
        case 'LY':
        case 'SY':
        case 'LB':
        case 'IQ':
          return 'egyptian';
        case 'KW':
          return 'kuwait';
        case 'QA':
          return 'qatar';
        case 'AE':
          return 'dubai';
        case 'OM':
          return 'oman';
        case 'TR':
          return 'turkiye';
        case 'MA':
          return 'morocco';
        case 'DZ':
          return 'algeria';
        case 'TN':
          return 'tunisia';
        case 'PK':
        case 'IN':
        case 'BD':
        case 'AF':
          return 'karachi';
        case 'IR':
          return 'tehran';
        case 'SG':
        case 'MY':
        case 'BN':
        case 'ID':
          return 'singapore';
        case 'US':
        case 'CA':
          return 'northAmerica';
        case 'GB':
        case 'IE':
          return 'moonsightingCommittee';
        default:
          return 'muslimWorldLeague';
      }
    }

    switch (location?.timeZoneId) {
      case 'Asia/Riyadh':
      case 'Asia/Aden':
      case 'Asia/Bahrain':
        return 'ummAlQura';
      case 'Asia/Amman':
      case 'Asia/Hebron':
      case 'Asia/Gaza':
        return 'jordanAwqaf';
      case 'Africa/Cairo':
      case 'Africa/Khartoum':
      case 'Asia/Damascus':
      case 'Asia/Beirut':
      case 'Asia/Baghdad':
        return 'egyptian';
      case 'Asia/Kuwait':
        return 'kuwait';
      case 'Asia/Qatar':
        return 'qatar';
      case 'Asia/Dubai':
        return 'dubai';
      case 'Asia/Muscat':
        return 'oman';
      case 'Europe/Istanbul':
        return 'turkiye';
      case 'Africa/Casablanca':
        return 'morocco';
      case 'Africa/Algiers':
        return 'algeria';
      case 'Africa/Tunis':
        return 'tunisia';
      case 'Asia/Karachi':
      case 'Asia/Kolkata':
      case 'Asia/Dhaka':
        return 'karachi';
      case 'Asia/Tehran':
        return 'tehran';
      case 'Asia/Singapore':
      case 'Asia/Kuala_Lumpur':
      case 'Asia/Jakarta':
        return 'singapore';
      default:
        final tzId = location?.timeZoneId ?? '';
        if (tzId.startsWith('America/')) return 'northAmerica';
        return 'muslimWorldLeague';
    }
  }

  /// المعرّف الفعلي للطريقة المستخدمة (بعد حلّ «تلقائي»).
  String effectiveMethodId(LocationParams? location) {
    final id = _settings.calculationMethodId;
    return id == 'auto' ? resolveAutoCalculationMethodId(location) : id;
  }

  static CalculationParameters _calculationParamsFor(String methodId) {
    switch (methodId) {
      case 'jordanAwqaf':
      case 'jordan':
        // وزارة الأوقاف الأردنية: فجر 18°، عشاء 18°، المغرب بعد الغروب بـ 5 دقائق.
        final params = CalculationMethodParameters.other();
        params.fajrAngle = 18;
        params.ishaAngle = 18;
        params.methodAdjustments = {adhan.Prayer.maghrib: 5};
        return params;
      case 'algeria':
        // وزارة الشؤون الدينية الجزائرية: فجر 18°، عشاء 17°، المغرب +3 د.
        final params = CalculationMethodParameters.other();
        params.fajrAngle = 18;
        params.ishaAngle = 17;
        params.methodAdjustments = {adhan.Prayer.maghrib: 3};
        return params;
      case 'tunisia':
        final params = CalculationMethodParameters.other();
        params.fajrAngle = 18;
        params.ishaAngle = 18;
        return params;
      case 'oman':
        // وزارة الأوقاف العُمانية: فجر 18°، عشاء 18°.
        final params = CalculationMethodParameters.other();
        params.fajrAngle = 18;
        params.ishaAngle = 18;
        return params;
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
        final params = CalculationMethodParameters.other();
        params.fajrAngle = 18;
        params.ishaAngle = 17;
        return params;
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

  CalculationParameters _paramsFor(LocationParams location) {
    final params = _calculationParamsFor(effectiveMethodId(location));
    params.madhab = _settings.asrHanafi ? Madhab.hanafi : Madhab.shafi;
    // خطوط العرض العالية (أوروبا الشمالية...): قاعدة السُبع تعطي أوقاتاً معقولة للفجر والعشاء.
    if (location.latitude.abs() >= 48) {
      params.highLatitudeRule = HighLatitudeRule.seventhOfTheNight;
    }
    return params;
  }

  @override
  Future<PrayerTime> getPrayerTimes(DateTime date, LocationParams? location) async {
    final loc = await _resolveLocation(location);
    return _compute(
      DateTime(date.year, date.month, date.day),
      loc,
      _paramsFor(loc),
      ishaExtra: _ramadanIshaExtra(loc),
    );
  }

  /// تقويم أم القرى يجعل العشاء بعد المغرب بـ 120 دقيقة في رمضان (90 في بقية السنة).
  /// يعيد دالة تعطي الدقائق الإضافية لكل يوم؛ صفر لبقية طرق الحساب.
  int Function(DateTime day) _ramadanIshaExtra(LocationParams loc) {
    if (effectiveMethodId(loc) != 'ummAlQura') return (_) => 0;
    final adjust = _settings.ramadanAdjust;
    return (day) => ramadanFor(day, adjust: adjust).contains(day) ? 30 : 0;
  }

  PrayerTime _compute(
    DateTime day,
    LocationParams loc,
    CalculationParameters params, {
    required int Function(DateTime day) ishaExtra,
  }) {
    final prayerTimes = PrayerTimes(
      coordinates: Coordinates(loc.latitude, loc.longitude),
      date: day,
      calculationParameters: params,
      // تقريب لأقرب دقيقة (مطابق للتقاويم الرسمية).
      precision: false,
    );

    // adhan_dart يعيد الأوقات بتوقيت UTC؛ نحولها لتوقيت الجهاز.
    DateTime local(DateTime utc) => utc.toLocal();

    final prayers = [
      domain.Prayer(type: domain.PrayerType.fajr, time: local(prayerTimes.fajr)),
      domain.Prayer(type: domain.PrayerType.dhuhr, time: local(prayerTimes.dhuhr)),
      domain.Prayer(type: domain.PrayerType.asr, time: local(prayerTimes.asr)),
      domain.Prayer(type: domain.PrayerType.maghrib, time: local(prayerTimes.maghrib)),
      domain.Prayer(type: domain.PrayerType.isha, time: local(prayerTimes.isha).add(Duration(minutes: ishaExtra(day)))),
    ];

    return PrayerTime(
      date: day,
      prayers: prayers,
      sunrise: local(prayerTimes.sunrise),
    );
  }

  @override
  Future<List<PrayerTime>> getPrayerTimesRange(
    DateTime start,
    int days,
    LocationParams? location,
  ) async {
    final loc = await _resolveLocation(location);
    final params = _paramsFor(loc);
    final ishaExtra = _ramadanIshaExtra(loc);
    final result = <PrayerTime>[];
    for (var i = 0; i < days; i++) {
      result.add(_compute(
        DateTime(start.year, start.month, start.day + i),
        loc,
        params,
        ishaExtra: ishaExtra,
      ));
    }
    return result;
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
        // قبل الفجر: الصلاة الحالية هي عشاء الأمس.
        current = i > 0 ? list[i - 1] : null;
        break;
      }
    }
    if (next == null && list.isNotEmpty) {
      current = list.last;
      final tomorrowTimes =
          await getPrayerTimes(DateTime(now.year, now.month, now.day + 1), location);
      next = tomorrowTimes.prayers.first;
      nextTime = next.time;
    }

    return (current: current, next: next, nextTime: nextTime);
  }

  @override
  Future<void> cacheLocation(LocationParams location) => _local.cacheLocation(location);

  @override
  Future<LocationParams?> getCachedLocation() => _local.getCachedLocation();

  Future<LocationParams> _resolveLocation(LocationParams? location) async {
    if (location != null) return location;
    final cached = await _local.getCachedLocation();
    return cached ??
        const LocationParams(
          latitude: AppConstants.defaultLatitude,
          longitude: AppConstants.defaultLongitude,
          countryCode: 'SA',
        );
  }
}
