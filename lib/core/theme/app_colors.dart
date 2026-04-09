import 'package:flutter/material.dart';

/// مُنادٍ color palette – works with light and dark themes.
class AppColors {
  AppColors._();

  // Primary – deep teal/green (Islamic aesthetic)
  static const Color primary = Color(0xFF0D7377);
  static const Color primaryLight = Color(0xFF14A3A8);
  static const Color primaryDark = Color(0xFF095456);

  // Accent – gold/amber for highlights
  static const Color accent = Color(0xFFD4A853);
  static const Color accentLight = Color(0xFFE8C97A);

  // Backgrounds
  static const Color backgroundLight = Color(0xFFF5F7F5);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E1E1E);

  // Prayer-specific (optional for cards)
  static const Color fajr = Color(0xFF2C3E50);
  static const Color dhuhr = Color(0xFFE67E22);
  static const Color asr = Color(0xFF3498DB);
  static const Color maghrib = Color(0xFF9B59B6);
  static const Color isha = Color(0xFF1A5276);

  // Text
  static const Color textPrimaryLight = Color(0xFF1A1A1A);
  static const Color textSecondaryLight = Color(0xFF666666);
  static const Color textPrimaryDark = Color(0xFFE8E8E8);
  static const Color textSecondaryDark = Color(0xFFB0B0B0);
}
