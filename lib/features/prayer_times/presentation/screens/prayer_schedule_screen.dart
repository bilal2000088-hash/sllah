import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri_date/hijri.dart';
import 'package:intl/intl.dart';
import '../../../../shared/providers/location_provider.dart';
import '../../../settings/data/calculation_methods_list.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/entities/prayer_time.dart';
import '../providers/prayer_times_provider.dart';
import '../widgets/prayer_visuals.dart';

/// جدول مواقيت الصلاة لـ 30 يوماً قادمة (يتحدث تلقائياً كل يوم وحسب الموقع).
class PrayerScheduleScreen extends ConsumerWidget {
  const PrayerScheduleScreen({super.key});

  static const int days = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final async = ref.watch(prayerTimesRangeProvider(days));
    final place = ref.watch(locationPlaceNameProvider).valueOrNull;
    final methodId = ref.watch(effectiveCalculationMethodIdProvider).valueOrNull;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(title: Text(trText(context, 'جدول مواقيت الصلاة', 'Prayer timetable'))),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
          children: [
            if (place != null || methodId != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (place != null) _InfoPill(icon: Icons.location_on_rounded, text: place),
                    if (methodId != null)
                      _InfoPill(
                        icon: Icons.calculate_rounded,
                        text: getCalculationMethodDisplayName(methodId, isAr),
                      ),
                  ],
                ),
              ),
            Card(
              child: Column(
                children: [
                  _HeaderRow(),
                  for (final (i, day) in list.indexed) ...[
                    if (i > 0) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.6)),
                    _DayRow(day: day, isToday: i == 0),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

const _dateFlex = 5;
const _cellFlex = 4;

class _HeaderRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      color: scheme.primary.withValues(alpha: 0.08),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: _dateFlex,
            child: Text(
              trText(context, 'اليوم', 'Day'),
              style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          for (final slot in DaySlot.values)
            Expanded(
              flex: _cellFlex,
              child: Column(
                children: [
                  Icon(slot.icon, size: 16, color: slot.color),
                  const SizedBox(height: 2),
                  FittedBox(
                    child: Text(
                      slot.label(context),
                      style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayRow extends ConsumerWidget {
  const _DayRow({required this.day, required this.isToday});
  final PrayerTime day;
  final bool isToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final use24 = ref.watch(timeFormat24Provider);
    final fmt = DateFormat(use24 ? 'HH:mm' : 'h:mm', lang);
    HijriDate.setLocal(lang);
    final hijri = HijriDate.fromDate(day.date);

    final times = [
      day.prayers[0].time,
      day.sunrise,
      day.prayers[1].time,
      day.prayers[2].time,
      day.prayers[3].time,
      day.prayers[4].time,
    ];

    return Container(
      color: isToday ? scheme.primary.withValues(alpha: 0.10) : null,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: _dateFlex,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEE d/M', lang).format(day.date),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: isToday ? scheme.primary : null,
                  ),
                ),
                Text(
                  '${hijri.hDay} ${hijri.toFormat('MMMM')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          for (final t in times)
            Expanded(
              flex: _cellFlex,
              child: Center(
                child: FittedBox(
                  child: Text(
                    fmt.format(t),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
