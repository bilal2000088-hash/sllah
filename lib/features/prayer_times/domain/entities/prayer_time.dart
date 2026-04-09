import 'package:equatable/equatable.dart';
import 'prayer.dart';

/// Represents the full set of prayer times for a single day.
class PrayerTime extends Equatable {
  const PrayerTime({
    required this.date,
    required this.prayers,
    required this.sunrise,
  });

  final DateTime date;
  final List<Prayer> prayers;
  final DateTime sunrise;

  Prayer? getPrayer(PrayerType type) {
    try {
      return prayers.firstWhere((p) => p.type == type);
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [date, prayers, sunrise];
}
