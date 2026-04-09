import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../features/settings/presentation/providers/settings_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/prayer.dart';
import '../../domain/entities/prayer_time.dart';

class PrayerTimetableCard extends ConsumerWidget {
  const PrayerTimetableCard({
    super.key,
    required this.prayerTime,
    this.currentPrayerType,
  });

  final PrayerTime prayerTime;
  final PrayerType? currentPrayerType;

  static Color _colorForPrayer(PrayerType type) {
    switch (type) {
      case PrayerType.fajr:
        return AppColors.fajr;
      case PrayerType.dhuhr:
        return AppColors.dhuhr;
      case PrayerType.asr:
        return AppColors.asr;
      case PrayerType.maghrib:
        return AppColors.maghrib;
      case PrayerType.isha:
        return AppColors.isha;
    }
  }

  static String _prayerName(BuildContext context, PrayerType type) {
    final l10n = AppLocalizations.of(context)!;
    switch (type) {
      case PrayerType.fajr: return l10n.prayerFajr;
      case PrayerType.dhuhr: return l10n.prayerDhuhr;
      case PrayerType.asr: return l10n.prayerAsr;
      case PrayerType.maghrib: return l10n.prayerMaghrib;
      case PrayerType.isha: return l10n.prayerIsha;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final use24 = ref.watch(timeFormat24Provider);
    final locale = Localizations.localeOf(context).languageCode;
    final timeFormat = use24
        ? DateFormat('HH:mm', locale)
        : DateFormat.jm(locale);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: isDark ? 0.2 : 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.2 : 0.08),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.35 : 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          size: 22,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        l10n.prayerTimesTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ...prayerTime.prayers.asMap().entries.map((entry) {
              final p = entry.value;
              final isCurrent = p.type == currentPrayerType;
              final color = _colorForPrayer(p.type);
              final isLast = entry.key == prayerTime.prayers.length - 1;
              return Container(
                margin: EdgeInsets.only(
                  left: 14,
                  right: 14,
                  bottom: isLast ? 14 : 0,
                ),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? color.withValues(alpha: isDark ? 0.2 : 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  border: isCurrent
                      ? Border.all(color: color.withValues(alpha: 0.45), width: 1.5)
                      : null,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 4,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _prayerName(context, p.type),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                            color: isCurrent
                                ? color
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        timeFormat.format(p.time),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
                          color: isCurrent
                              ? color
                              : theme.colorScheme.onSurface.withValues(alpha: 0.85),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
