import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/providers/location_provider.dart';
import '../../domain/entities/qibla_direction.dart';

/// Qibla angle from North (degrees) for current location.
final qiblaAngleProvider = FutureProvider<QiblaDirection?>((ref) async {
  final location = await ref.watch(locationProvider.future);
  if (location == null) return null;
  final coordinates = Coordinates(location.latitude, location.longitude);
  final degrees = Qibla.qibla(coordinates);
  return QiblaDirection(degrees: degrees);
});

/// Device compass heading stream (0–360). Used to rotate compass needle toward Qibla.
final compassHeadingProvider = StreamProvider<double?>((ref) {
  final events = FlutterCompass.events;
  if (events == null) return Stream.value(null);
  return events
      .where((e) => e.heading != null)
      .map((e) => e.heading!);
});
