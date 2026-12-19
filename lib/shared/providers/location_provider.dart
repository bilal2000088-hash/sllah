import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/utils/device_timezone.dart';
import '../../features/prayer_times/data/datasources/prayer_times_local_datasource.dart';
import '../../features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'shared_preferences_provider.dart';

/// مصدر حفظ آخر موقع (دائم).
final prayerTimesLocalDatasourceProvider = Provider<PrayerTimesLocalDatasource>((ref) {
  return PrayerTimesLocalDatasourceImpl(ref.watch(sharedPreferencesProvider));
});

/// الموقع الحالي للجهاز (GPS) مع المنطقة الزمنية الفعلية ورمز الدولة.
///
/// - يعيد `null` إذا كانت خدمة الموقع معطلة أو الإذن مرفوضاً (لإظهار بطاقة التنبيه)،
///   وفي هذه الحالة تُحسب الأوقات من آخر موقع محفوظ.
/// - عند النجاح يُحفظ الموقع بشكل دائم لاستخدامه دون اتصال.
final locationProvider = FutureProvider<LocationParams?>((ref) async {
  final local = ref.watch(prayerTimesLocalDatasourceProvider);
  final timeZoneId = await DeviceTimeZone.resolve(refresh: true);

  // خدمات Google قد لا تردّ أبداً (أثناء تحديثها مثلاً)، فلكل انتظار مهلة.
  final serviceEnabled = await Geolocator.isLocationServiceEnabled()
      .timeout(const Duration(seconds: 5), onTimeout: () => true);
  if (!serviceEnabled) return null;

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return null;
  }
  if (permission == LocationPermission.deniedForever) return null;

  Position? position;
  try {
    position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  } catch (_) {
    try {
      position = await Geolocator.getLastKnownPosition().timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  final cached = await local.getCachedLocation();
  if (position == null) {
    return cached?.copyWith(timeZoneId: timeZoneId);
  }

  // رمز الدولة لاختيار طريقة الحساب الرسمية. نعيد استخدام المحفوظ إن كان الموقع قريباً.
  String? countryCode;
  final movedFar = cached == null ||
      Geolocator.distanceBetween(
            cached.latitude,
            cached.longitude,
            position.latitude,
            position.longitude,
          ) >
          20000;
  if (!movedFar) countryCode = cached.countryCode;
  if (countryCode == null) {
    try {
      final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude)
          .timeout(const Duration(seconds: 8));
      if (placemarks.isNotEmpty) countryCode = placemarks.first.isoCountryCode;
    } catch (_) {
      countryCode = cached?.countryCode;
    }
  }

  final location = LocationParams(
    latitude: position.latitude,
    longitude: position.longitude,
    timeZoneId: timeZoneId,
    countryCode: countryCode,
  );
  await local.cacheLocation(location);
  return location;
});

/// الموقع الفعّال للحساب: آخر موقع محفوظ فوراً، ثم الحالي عند وصوله.
///
/// لا تتغير القيمة (ولا يُعاد الحساب والجدولة) إلا إذا تحرك الجهاز فعلاً
/// أو تغيّرت منطقته الزمنية أو دولته.
final effectiveLocationProvider =
    AsyncNotifierProvider<EffectiveLocationNotifier, LocationParams?>(EffectiveLocationNotifier.new);

class EffectiveLocationNotifier extends AsyncNotifier<LocationParams?> {
  /// مسافة لا تغيّر أوقات الصلاة بما يُلاحظ.
  static const _samePlaceMeters = 500;

  @override
  Future<LocationParams?> build() async {
    final local = ref.watch(prayerTimesLocalDatasourceProvider);
    ref.listen(locationProvider, (_, next) {
      if (next is AsyncData<LocationParams?>) _onLocation(next.value);
    });
    final cached = await local.getCachedLocation();
    if (cached != null) {
      return cached.copyWith(timeZoneId: await DeviceTimeZone.resolve(refresh: true));
    }
    // أول تشغيل: لا موقع محفوظ، فننتظر الموقع الحالي.
    try {
      return await ref.read(locationProvider.future);
    } catch (_) {
      return null;
    }
  }

  Future<void> _onLocation(LocationParams? fresh) async {
    final old = await future;
    final next = fresh ?? old?.copyWith(timeZoneId: await DeviceTimeZone.resolve());
    if (next == null) return;
    final same = old != null &&
        old.timeZoneId == next.timeZoneId &&
        old.countryCode == next.countryCode &&
        Geolocator.distanceBetween(old.latitude, old.longitude, next.latitude, next.longitude) <
            _samePlaceMeters;
    if (!same) state = AsyncData(next);
  }
}

/// بيانات العنوان (مرة واحدة لكل موقع).
final _placemarkProvider = FutureProvider<Placemark?>((ref) async {
  final location = await ref.watch(effectiveLocationProvider.future);
  if (location == null) return null;
  try {
    final placemarks = await placemarkFromCoordinates(location.latitude, location.longitude)
        .timeout(const Duration(seconds: 8));
    return placemarks.isEmpty ? null : placemarks.first;
  } catch (_) {
    return null;
  }
});

/// اسم منطقة الموقع (مدينة / منطقة / دولة) من الإحداثيات.
final locationPlaceNameProvider = FutureProvider<String?>((ref) async {
  final p = await ref.watch(_placemarkProvider.future);
  if (p == null) return null;

  final parts = <String>[];
  void addPart(String? s) {
    final v = s?.trim();
    if (v == null || v.isEmpty) return;
    final lower = v.toLowerCase();
    if (parts.any((e) => e.toLowerCase() == lower)) return;
    parts.add(v);
  }

  final locality = p.locality?.trim();
  final hasTownLike = (p.subLocality?.trim().isNotEmpty == true) ||
      (p.name?.trim().isNotEmpty == true && p.name!.trim() != locality);

  addPart(p.subLocality);
  addPart(p.name);
  if (!hasTownLike) addPart(p.locality);
  addPart(p.subAdministrativeArea);
  addPart(p.administrativeArea);
  addPart(p.country);

  return parts.isEmpty ? null : parts.join(', ');
});

/// اسم المدينة/القرية المختصر للعرض في الواجهة والإشعارات.
final locationVillageNameProvider = FutureProvider<String?>((ref) async {
  final p = await ref.watch(_placemarkProvider.future);
  if (p == null) return null;
  for (final candidate in [p.subLocality, p.name, p.locality, p.subAdministrativeArea]) {
    final v = candidate?.trim();
    if (v != null && v.isNotEmpty && !RegExp(r'^[\d\s+]+$').hasMatch(v)) return v;
  }
  return null;
});

/// اسم الدولة.
final locationCountryNameProvider = FutureProvider<String?>((ref) async {
  final p = await ref.watch(_placemarkProvider.future);
  final v = p?.country?.trim();
  return (v == null || v.isEmpty) ? null : v;
});
