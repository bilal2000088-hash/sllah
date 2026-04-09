import 'package:equatable/equatable.dart';

class Dhikr extends Equatable {
  const Dhikr({
    required this.id,
    required this.arabic,
    this.translation,
    this.audioPath,
    required this.repeatCount,
    this.transliteration,
  });

  final String id;
  final String arabic;
  final String? translation;
  final String? audioPath;
  final int repeatCount;
  final String? transliteration;

  @override
  List<Object?> get props => [id, arabic, translation, audioPath, repeatCount];
}
