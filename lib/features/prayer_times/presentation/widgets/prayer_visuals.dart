import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/entities/prayer.dart';

/// نص حسب لغة الواجهة (للنصوص القليلة غير الموجودة في ملفات الترجمة).
String trText(BuildContext context, String ar, String en) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

/// صفّ في جدول اليوم: إحدى الصلوات الخمس أو الشروق.
enum DaySlot { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension DaySlotX on DaySlot {
  PrayerType? get prayerType => switch (this) {
        DaySlot.fajr => PrayerType.fajr,
        DaySlot.dhuhr => PrayerType.dhuhr,
        DaySlot.asr => PrayerType.asr,
        DaySlot.maghrib => PrayerType.maghrib,
        DaySlot.isha => PrayerType.isha,
        DaySlot.sunrise => null,
      };

  static DaySlot fromPrayer(PrayerType t) => switch (t) {
        PrayerType.fajr => DaySlot.fajr,
        PrayerType.dhuhr => DaySlot.dhuhr,
        PrayerType.asr => DaySlot.asr,
        PrayerType.maghrib => DaySlot.maghrib,
        PrayerType.isha => DaySlot.isha,
      };

  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (this) {
      DaySlot.fajr => l10n.prayerFajr,
      DaySlot.sunrise => trText(context, 'الشروق', 'Sunrise'),
      DaySlot.dhuhr => l10n.prayerDhuhr,
      DaySlot.asr => l10n.prayerAsr,
      DaySlot.maghrib => l10n.prayerMaghrib,
      DaySlot.isha => l10n.prayerIsha,
    };
  }

  IconData get icon => switch (this) {
        DaySlot.fajr => Icons.nights_stay_rounded,
        DaySlot.sunrise => Icons.wb_twilight_rounded,
        DaySlot.dhuhr => Icons.wb_sunny_rounded,
        DaySlot.asr => Icons.light_mode_rounded,
        DaySlot.maghrib => Icons.wb_twilight_rounded,
        DaySlot.isha => Icons.dark_mode_rounded,
      };

  Color get color => switch (this) {
        DaySlot.fajr => AppColors.fajr,
        DaySlot.sunrise => AppColors.sunrise,
        DaySlot.dhuhr => AppColors.dhuhr,
        DaySlot.asr => AppColors.asr,
        DaySlot.maghrib => AppColors.maghrib,
        DaySlot.isha => AppColors.isha,
      };
}

String prayerLabel(BuildContext context, PrayerType type) =>
    DaySlotX.fromPrayer(type).label(context);

/// تنسيق الوقت حسب إعداد 12/24 ساعة ولغة الواجهة.
DateFormat prayerTimeFormat(BuildContext context, WidgetRef ref) {
  final use24 = ref.watch(timeFormat24Provider);
  final locale = Localizations.localeOf(context).languageCode;
  return use24 ? DateFormat('HH:mm', locale) : DateFormat('h:mm a', locale);
}
