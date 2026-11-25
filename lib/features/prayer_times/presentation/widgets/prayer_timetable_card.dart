import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/prayer.dart';
import '../../domain/entities/prayer_time.dart';
import 'prayer_visuals.dart';

/// جدول أوقات اليوم: الصلوات الخمس + الشروق، مع تمييز الصلاة الحالية والقادمة.
class PrayerTimetableCard extends ConsumerWidget {
  const PrayerTimetableCard({
    super.key,
    required this.prayerTime,
    this.currentPrayerType,
    this.nextPrayerTime,
  });

  final PrayerTime prayerTime;
  final PrayerType? currentPrayerType;
  final DateTime? nextPrayerTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final fmt = prayerTimeFormat(context, ref);
    final now = DateTime.now();

    final rows = <(DaySlot, DateTime)>[
      for (final slot in DaySlot.values)
        (
          slot,
          slot == DaySlot.sunrise
              ? prayerTime.sunrise
              : prayerTime.getPrayer(slot.prayerType!)!.time,
        ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, color: scheme.primary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    l10n.prayerTimesTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Text(
                    trText(context, 'اليوم', 'Today'),
                    style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final (slot, time) in rows)
              _PrayerRow(
                slot: slot,
                timeText: fmt.format(time),
                isNext: slot.prayerType != null && time == nextPrayerTime,
                isCurrent: slot.prayerType != null && slot.prayerType == currentPrayerType,
                isPassed: time.isBefore(now) && slot.prayerType != currentPrayerType,
              ),
          ],
        ),
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.slot,
    required this.timeText,
    required this.isNext,
    required this.isCurrent,
    required this.isPassed,
  });

  final DaySlot slot;
  final String timeText;
  final bool isNext;
  final bool isCurrent;
  final bool isPassed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = slot.color;
    final highlight = isNext || isCurrent;
    final fg = isPassed && !highlight ? scheme.onSurfaceVariant : scheme.onSurface;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isNext
            ? scheme.primary.withValues(alpha: 0.10)
            : isCurrent
                ? color.withValues(alpha: 0.08)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: isNext ? Border.all(color: scheme.primary.withValues(alpha: 0.35)) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isPassed && !highlight ? 0.08 : 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              slot.icon,
              size: 20,
              color: isPassed && !highlight ? color.withValues(alpha: 0.55) : color,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    slot.label(context),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
                if (isNext) ...[
                  const SizedBox(width: 8),
                  _Chip(text: trText(context, 'القادمة', 'Next'), color: scheme.primary),
                ] else if (isCurrent) ...[
                  const SizedBox(width: 8),
                  _Chip(text: trText(context, 'الآن', 'Now'), color: color),
                ],
              ],
            ),
          ),
          Text(
            timeText,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              color: isNext ? scheme.primary : fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}
