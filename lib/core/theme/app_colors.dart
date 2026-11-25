import 'package:flutter/material.dart';

/// لوحة ألوان مُنادٍ — زمرّدي عميق مع لمسات ذهبية، متناسقة في الوضعين الفاتح والداكن.
class AppColors {
  AppColors._();

  // Primary – deep emerald
  static const Color primary = Color(0xFF0B6E5F);
  static const Color primaryLight = Color(0xFF3FBFA5);
  static const Color primaryDark = Color(0xFF053F37);

  // Hero gradient (night sky → emerald)
  static const Color heroStart = Color(0xFF06302B);
  static const Color heroMid = Color(0xFF0A5A4E);
  static const Color heroEnd = Color(0xFF12806D);

  // Accent – warm gold
  static const Color accent = Color(0xFFC9A24B);
  static const Color accentLight = Color(0xFFE6C77E);

  // Backgrounds
  static const Color backgroundLight = Color(0xFFF4F6F3);
  static const Color backgroundDark = Color(0xFF0C1412);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF15201D);
  static const Color surfaceDarkHigh = Color(0xFF1C2A26);

  // Prayer-specific accents
  static const Color fajr = Color(0xFF5B6CC9);
  static const Color sunrise = Color(0xFFE59A3C);
  static const Color dhuhr = Color(0xFFD9A21B);
  static const Color asr = Color(0xFF2E9BC6);
  static const Color maghrib = Color(0xFFD9645A);
  static const Color isha = Color(0xFF6B4FB8);

  // Text
  static const Color textPrimaryLight = Color(0xFF14211E);
  static const Color textSecondaryLight = Color(0xFF5E6B67);
  static const Color textPrimaryDark = Color(0xFFE7EEEC);
  static const Color textSecondaryDark = Color(0xFFA3B2AE);
}
