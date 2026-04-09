import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/country_timezone.dart';
import '../../features/prayer_times/domain/repositories/prayer_times_repository.dart';

final locationProvider = FutureProvider<LocationParams?>((ref) async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) return null;

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return null;
  }
  if (permission == LocationPermission.deniedForever) return null;

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
  );

  // مراعاة فرق التوقيت لكل دولة: استخلاص المنطقة الزمنية من رمز الدولة
  String? timeZoneId;
  try {
    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );
    if (placemarks.isNotEmpty) {
      final isoCountry = placemarks.first.isoCountryCode;
      timeZoneId = getTimezoneForCountry(isoCountry);
    }
  } catch (_) {
    // عند الفشل نترك timeZoneId = null فيُستخدم تقدير خط الطول في الحساب
  }

  return LocationParams(
    latitude: position.latitude,
    longitude: position.longitude,
    timeZoneId: timeZoneId,
  );
});

/// اسم منطقة الموقع (مدينة / منطقة / دولة) من الإحداثيات.
final locationPlaceNameProvider = FutureProvider<String?>((ref) async {
  final location = await ref.watch(locationProvider.future);
  if (location == null) return null;
  try {
    final placemarks = await placemarkFromCoordinates(
      location.latitude,
      location.longitude,
    );
    if (placemarks.isEmpty) return null;
    final p = placemarks.first;

    // ترتيب الحقول يساعد على إظهار "القرية/البلدة" عندما تكون متاحة عند geo-coding.
    // - subLocality عادةً يمثّل حي/قرية داخل المدينة.
    // - name قد يحتوي اسم المكان/القرية في بعض الحالات.
    // - locality غالباً يمثّل المدينة.
    // ملاحظة: إذا كانت القرية/البلدة متوفرة (subLocality أو name)، نُسقط "locality" لتجنب عرض المدينة.
    final parts = <String>[];
    void addPart(String? s) {
      final v = s?.trim();
      if (v == null || v.isEmpty) return;
      // تجنب تكرار نفس النص.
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
  } catch (_) {
    return null;
  }
});

/// اسم القرية فقط (عند توفره) من geo-coding.
/// نُفضّل `subLocality` ثم `name` لتجنّب عرض "المدينة".
final locationVillageNameProvider = FutureProvider<String?>((ref) async {
  final location = await ref.watch(locationProvider.future);
  if (location == null) return null;
  try {
    final placemarks = await placemarkFromCoordinates(
      location.latitude,
      location.longitude,
    );
    if (placemarks.isEmpty) return null;
    final p = placemarks.first;

    final subLocality = p.subLocality?.trim();
    if (subLocality != null && subLocality.isNotEmpty) return subLocality;

    final name = p.name?.trim();
    if (name != null && name.isNotEmpty) return name;

    return null;
  } catch (_) {
    return null;
  }
});
