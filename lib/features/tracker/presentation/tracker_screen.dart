import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/tr_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/providers/shared_preferences_provider.dart';
import '../../prayer_times/domain/entities/prayer.dart';
import '../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../prayer_times/presentation/widgets/prayer_visuals.dart';
import '../data/prayer_log.dart';

final prayerLogProvider = StateNotifierProvider<PrayerLogNotifier, PrayerLog>((ref) {
  return PrayerLogNotifier(PrayerLogStore(ref.watch(sharedPreferencesProvider)));
});

class PrayerLogNotifier extends StateNotifier<PrayerLog> {
  PrayerLogNotifier(this._store) : super(_store.load());
  final PrayerLogStore _store;

  Future<void> set(DateTime day, PrayerType type, PrayerStatus status) async {
    state = state.set(day, type, status);
    await _store.save(state);
  }
}

/// متابعة الصلوات: تسجيل اليوم (أو أي يوم من آخر أسبوع) وملخص أسبوعي.
class TrackerScreen extends ConsumerStatefulWidget {
  const TrackerScreen({super.key});

  @override
  ConsumerState<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends ConsumerState<TrackerScreen> {
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final log = ref.watch(prayerLogProvider);
    final today = ref.watch(currentDayProvider);
    final week = PrayerLog.lastWeek(today);
    final day = week.contains(_selected) ? _selected! : today;
    final isToday = day == today;
    final times = ref.watch(prayerTimesForTodayProvider).valueOrNull;
    final totals = log.weekTotals(today);

    // لا تُسجَّل صلاة لم يدخل وقتها بعد.
    bool locked(PrayerType t) {
      final at = times?.getPrayer(t)?.time;
      return isToday && at != null && DateTime.now().isBefore(at);
    }

    Color statusColor(PrayerStatus s) => switch (s) {
          PrayerStatus.onTime => scheme.primary,
          PrayerStatus.qada => AppColors.accent,
          PrayerStatus.none => scheme.outlineVariant,
        };

    return Scaffold(
      appBar: AppBar(title: Text(trText(context, 'متابعة الصلوات', 'Prayer tracker'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Row(
            children: [
              _Stat(
                value: '${((totals.onTime + totals.qada) * 100 / 35).round()}%',
                label: trText(context, 'آخر 7 أيام', 'Last 7 days'),
              ),
              const SizedBox(width: 10),
              _Stat(value: '${totals.onTime}', label: trText(context, 'في وقتها', 'On time')),
              const SizedBox(width: 10),
              _Stat(
                value: '${log.streak(today)}',
                label: trText(context, 'أيام متتالية', 'Day streak'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              child: Row(
                children: [
                  for (final d in week)
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selected = d),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: d == day ? scheme.primary.withValues(alpha: 0.10) : null,
                          ),
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  DateFormat('EEE', lang).format(d),
                                  style: theme.textTheme.labelSmall,
                                ),
                              ),
                              const SizedBox(height: 6),
                              for (final t in PrayerType.values)
                                Container(
                                  width: 12,
                                  height: 12,
                                  margin: const EdgeInsets.symmetric(vertical: 2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: statusColor(log.status(d, t)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isToday
                ? trText(context, 'اليوم', 'Today')
                : DateFormat('EEEE d MMMM', lang).format(day),
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final t in PrayerType.values)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      Icon(DaySlotX.fromPrayer(t).icon, color: DaySlotX.fromPrayer(t).color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          prayerLabel(context, t),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: locked(t) ? scheme.onSurfaceVariant : null,
                          ),
                        ),
                      ),
                      if (locked(t))
                        Text(
                          trText(context, 'لم يحن وقتها', 'Not yet'),
                          style:
                              theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        )
                      else
                        for (final (s, text) in [
                          (PrayerStatus.onTime, trText(context, 'في وقتها', 'On time')),
                          (PrayerStatus.qada, trText(context, 'قضاء', 'Made up')),
                        ])
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 6),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(text),
                              selected: log.status(day, t) == s,
                              onSelected: (on) => ref
                                  .read(prayerLogProvider.notifier)
                                  .set(day, t, on ? s : PrayerStatus.none),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            trText(context, 'السجل محفوظ على هاتفك فقط.', 'Your log stays on this phone only.'),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: theme.textTheme.labelSmall),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
