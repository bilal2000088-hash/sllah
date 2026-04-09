import 'package:equatable/equatable.dart';

/// Qibla direction in degrees from North (0 = North, 90 = East, 180 = South, 270 = West).
class QiblaDirection extends Equatable {
  const QiblaDirection({required this.degrees});

  final double degrees;

  @override
  List<Object?> get props => [degrees];
}
