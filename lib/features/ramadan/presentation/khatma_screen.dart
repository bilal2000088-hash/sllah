import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/tr_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/providers/shared_preferences_provider.dart';
import '../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../quran/data/juz_data.dart';
import '../../quran/data/quran_page_position_datasource.dart';
import '../../quran/data/surahs_data.dart';
import '../../quran/presentation/screens/surah_reader_screen.dart';
import '../data/khatma_plan.dart';
import 'ramadan_providers.dart';

/// خطة الختمة: اختيار المدة، ثم متابعة الأجزاء الثلاثين وورد اليوم.
class KhatmaScreen extends ConsumerWidget {
  const KhatmaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(khatmaProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(trText(context, 'ختمة القرآن', 'Quran khatma')),
        actions: [
          if (plan != null)
            IconButton(
              tooltip: trText(context, 'ختمة جديدة', 'New khatma'),
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: () => _confirmRestart(context, ref),
            ),
        ],
      ),
      body: plan == null ? const _PlanPicker() : _PlanView(plan: plan),
    );
  }

  Future<void> _confirmRestart(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(trText(ctx, 'بدء ختمة جديدة؟', 'Start a new khatma?')),
        content: Text(trText(ctx, 'سيُمسح تقدمك في الختمة الحالية.',
            'Your current khatma progress will be cleared.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(trText(ctx, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(trText(ctx, 'ابدأ من جديد', 'Start over')),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(khatmaProvider.notifier).clear();
  }
}

class _PlanPicker extends ConsumerWidget {
  const _PlanPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(ramadanPeriodProvider);
    final today = ref.watch(currentDayProvider);
    final startsToday = trText(context, 'تبدأ اليوم', 'Starts today');
    final upcoming = today.isBefore(period.start);
    // داخل رمضان: نوزّع المصحف على ما تبقّى من الشهر.
    final ramadanDays = period.days - (upcoming ? 0 : (period.dayNumber(today) ?? 1) - 1);

    Widget option(String title, String subtitle, DateTime start, int days) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: const Icon(Icons.auto_stories_rounded, color: AppColors.primary),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => ref.read(khatmaProvider.notifier).start(start, days),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        option(
          trText(context, 'ختمة رمضان', 'Ramadan khatma'),
          upcoming
              ? trText(context, 'تبدأ مع أول يوم من رمضان', 'Starts on the first day of Ramadan')
              : startsToday,
          upcoming ? period.start : today,
          ramadanDays,
        ),
        for (final (days, perDay) in [
          (30, trText(context, 'جزء كل يوم', 'One juz a day')),
          (15, trText(context, 'جزآن كل يوم', 'Two juz a day')),
          (10, trText(context, 'ثلاثة أجزاء كل يوم', 'Three juz a day')),
        ])
          option(
            trText(context, 'ختمة في {n}', 'Khatma in {n}')
                .replaceAll('{n}', trDays(context, days)),
            '$perDay • $startsToday',
            today,
            days,
          ),
      ],
    );
  }
}

class _PlanView extends ConsumerWidget {
  const _PlanView({required this.plan});
  final KhatmaPlan plan;

  void _openJuz(BuildContext context, WidgetRef ref, int juz) {
    final b = juzBoundaries[juz - 1];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          surah: surahsList[b.surah - 1],
          initialVerse: b.ayah,
          positionDatasource: QuranPagePositionDatasource(ref.read(sharedPreferencesProvider)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final today = ref.watch(currentDayProvider);
    final due = plan.dueToday(today);
    // يبقى الزر ظاهراً بعد إتمام الورد حتى لا تقفز شبكة الأجزاء أثناء التأشير.
    final nextJuz = [
      for (var j = 1; j <= KhatmaPlan.totalJuz; j++)
        if (!plan.done.contains(j)) j,
    ].firstOrNull;

    final String headline;
    if (plan.isComplete) {
      headline = trText(context, 'مبارك! أتممت الختمة 🤍', 'Congratulations, khatma complete 🤍');
    } else if (plan.dayIndex(today) < 1) {
      headline = trText(context, 'تبدأ مع أول يوم من رمضان', 'Starts on the first day of Ramadan');
    } else if (due.isEmpty) {
      headline = trText(context, 'أنجزت ورد اليوم', "Today's reading is done");
    } else {
      final sep = isRtlText(context) ? '، ' : ', ';
      headline = '${trText(context, 'ورد اليوم: الجزء', "Today's reading: juz")} ${due.join(sep)}';
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  headline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                LinearProgressIndicator(
                  value: plan.progress,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 8),
                Text('${plan.done.length} / ${KhatmaPlan.totalJuz}',
                    textDirection: TextDirection.ltr),
                if (nextJuz != null) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => _openJuz(context, ref, nextJuz),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(trText(context, 'اقرأ الآن', 'Read now')),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          trText(context, 'اضغط الجزء بعد قراءته، واضغط مطولاً لفتحه',
              'Tap a juz when you finish it; long-press to open it'),
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (var j = 1; j <= KhatmaPlan.totalJuz; j++)
              _JuzCell(
                juz: j,
                done: plan.done.contains(j),
                due: due.contains(j),
                onTap: () => ref.read(khatmaProvider.notifier).toggle(j),
                onLongPress: () => _openJuz(context, ref, j),
              ),
          ],
        ),
      ],
    );
  }
}

class _JuzCell extends StatelessWidget {
  const _JuzCell({
    required this.juz,
    required this.done,
    required this.due,
    required this.onTap,
    required this.onLongPress,
  });

  final int juz;
  final bool done;
  final bool due;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      checked: done,
      child: Material(
        color: done ? scheme.primary : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: due ? const BorderSide(color: AppColors.accent, width: 2) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Center(
            child: Text(
              '$juz',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: done ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
