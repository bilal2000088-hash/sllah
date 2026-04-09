import 'package:equatable/equatable.dart';
import 'dhikr.dart';

class DhikrCategory extends Equatable {
  const DhikrCategory({
    required this.id,
    required this.titleEn,
    this.titleAr,
    required this.adhkar,
  });

  final String id;
  final String titleEn;
  final String? titleAr;
  final List<Dhikr> adhkar;

  @override
  List<Object?> get props => [id, titleEn, titleAr, adhkar];
}
