import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/tr_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../prayer_times/domain/entities/prayer.dart';
import '../../prayer_times/domain/entities/prayer_time.dart';
import '../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../prayer_times/presentation/widgets/prayer_visuals.dart';
import '../../settings/data/app_settings_repository.dart';
import '../../settings/presentation/providers/settings_provider.dart';
import '../data/ramadan_calendar.dart';
import 'khatma_screen.dart';
import 'ramadan_providers.dart';

/// الإمساك قبل الفجر بعشر دقائق احتياطاً، كما في الإمساكيات المطبوعة.
const Duration kImsakBeforeFajr = Duration(minutes: 10);

class RamadanScreen extends ConsumerWidget {
  const RamadanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(ramadanPeriodProvider);
    final times = ref.watch(ramadanTimesProvider);
    final khatma = ref.watch(khatmaProvider);
    final suhoor = ref.watch(suhoorMinutesProvider);
    final adjust = ref.watch(ramadanAdjustProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(trText(context, 'رمضان', 'Ramadan'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          _Hero(period: period),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: const Icon(Icons.auto_stories_rounded, color: AppColors.accent),
              title: Text(
                trText(context, 'ختمة القرآن', 'Quran khatma'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: khatma == null
                  ? Text(trText(
                      context, 'وزّع المصحف على أيام الشهر', 'Spread the Quran over the month'))
                  : Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(
                        value: khatma.progress,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const KhatmaScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Label(trText(context, 'تنبيه السحور قبل الفجر', 'Suhoor alert before Fajr')),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final m in AppSettingsRepository.suhoorOptions)
                        ChoiceChip(
                          label: Text(m == 0
                              ? trText(context, 'إيقاف', 'Off')
                              : trText(context, '{n} د', '{n} min').replaceAll('{n}', '$m')),
                          selected: suhoor == m,
                          onSelected: (_) => ref.read(suhoorMinutesProvider.notifier).set(m),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Label(trText(context, 'بداية رمضان في بلدك', 'Ramadan start in your country')),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (v, text) in [
                        (-1, trText(context, 'قبل بيوم', '1 day earlier')),
                        (0, trText(context, 'حسب التقويم', 'By calendar')),
                        (1, trText(context, 'بعد بيوم', '1 day later')),
                      ])
                        ChoiceChip(
                          label: Text(text),
                          selected: adjust == v,
                          onSelected: (_) => ref.read(ramadanAdjustProvider.notifier).set(v),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trText(
                      context,
                      'التاريخ محسوب بتقويم أم القرى، والمعتمد هو إعلان الجهة الرسمية في بلدك.',
                      'Dates use the Umm al-Qura calendar; follow the official announcement in your country.',
                    ),
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          times.when(
            skipLoadingOnRefresh: true,
            skipLoadingOnReload: true,
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Center(child: Text('$e')),
            data: (days) => _Imsakiya(days: days),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      );
}

/// خارج رمضان: الأيام المتبقية. داخله: عدّاد حي للإفطار أو للفجر.
class _Hero extends ConsumerStatefulWidget {
  const _Hero({required this.period});
  final RamadanPeriod period;

  @override
  ConsumerState<_Hero> createState() => _HeroState();
}

class _HeroState extends ConsumerState<_Hero> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final period = widget.period;
    final lang = Localizations.localeOf(context).languageCode;
    final today = ref.watch(prayerTimesForTodayProvider).valueOrNull;
    final tomorrow = ref.watch(prayerTimesTomorrowProvider).valueOrNull;
    final dayNumber = period.dayNumber(now);

    final String title;
    final String big;
    String? small;
    if (dayNumber == null) {
      title = trText(context, 'باقي على رمضان', 'Until Ramadan');
      big = trDays(context, period.daysUntil(now));
      small = DateFormat('EEEE d MMMM y', lang).format(period.start);
    } else {
      title = trText(context, '{n} رمضان', 'Ramadan day {n}').replaceAll('{n}', '$dayNumber');
      final next = nextFastingEvent(now, today, tomorrow);
      big = next == null ? '—' : _hms(next.time.difference(now));
      if (next != null) {
        small = next.isIftar
            ? trText(context, 'باقي على الإفطار', 'Until iftar')
            : trText(context, 'باقي على أذان الفجر', 'Until Fajr');
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [AppColors.heroStart, AppColors.heroMid, AppColors.heroEnd],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        children: [
          const Icon(Icons.nightlight_round, color: AppColors.accentLight, size: 34),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 4),
          Text(
            big,
            textDirection: dayNumber == null ? null : TextDirection.ltr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (small != null) ...[
            const SizedBox(height: 4),
            Text(small, style: const TextStyle(color: AppColors.accentLight, fontSize: 15)),
          ],
        ],
      ),
    );
  }

  static String _hms(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }
}

/// الحدث القادم للصائم: الفجر، أو المغرب (الإفطار) إن كنا في النهار.
({DateTime time, bool isIftar})? nextFastingEvent(
  DateTime now,
  PrayerTime? today,
  PrayerTime? tomorrow,
) {
  if (today == null) return null;
  final fajr = today.getPrayer(PrayerType.fajr)!.time;
  final maghrib = today.getPrayer(PrayerType.maghrib)!.time;
  if (now.isBefore(fajr)) return (time: fajr, isIftar: false);
  if (now.isBefore(maghrib)) return (time: maghrib, isIftar: true);
  if (tomorrow == null) return null;
  return (time: tomorrow.getPrayer(PrayerType.fajr)!.time, isIftar: false);
}

class _Imsakiya extends ConsumerWidget {
  const _Imsakiya({required this.days});
  final List<PrayerTime> days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat(ref.watch(timeFormat24Provider) ? 'HH:mm' : 'h:mm', lang);
    final now = DateTime.now();

    Widget cell(String text, {int flex = 4, bool bold = false, Color? color}) => Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        );

    Widget row(int i, PrayerTime d) {
      final isToday = DateUtils.isSameDay(d.date, now);
      final fajr = d.getPrayer(PrayerType.fajr)!.time;
      return Container(
        color: isToday
            ? AppColors.accent.withValues(alpha: 0.18)
            : i.isOdd
                ? scheme.primary.withValues(alpha: 0.03)
                : null,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            cell('${i + 1}', flex: 2, bold: true, color: scheme.primary),
            cell(DateFormat('EEE d/M', lang).format(d.date), flex: 6),
            cell(fmt.format(fajr.subtract(kImsakBeforeFajr))),
            cell(fmt.format(fajr)),
            cell(
              fmt.format(d.getPrayer(PrayerType.maghrib)!.time),
              bold: true,
              color: scheme.primary,
            ),
            cell(fmt.format(d.getPrayer(PrayerType.isha)!.time)),
          ],
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: scheme.primary.withValues(alpha: 0.10),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              children: [
                cell('#', flex: 2, bold: true),
                cell(trText(context, 'التاريخ', 'Date'), flex: 6, bold: true),
                cell(trText(context, 'الإمساك', 'Imsak'), bold: true),
                cell(prayerLabel(context, PrayerType.fajr), bold: true),
                cell(trText(context, 'الإفطار', 'Iftar'), bold: true),
                cell(prayerLabel(context, PrayerType.isha), bold: true),
              ],
            ),
          ),
          for (final (i, d) in days.indexed) row(i, d),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              trText(
                context,
                'الإمساك احتياط قبل الفجر بـ 10 دقائق، ويبدأ الصيام من أذان الفجر.',
                'Imsak is a 10-minute precaution; fasting begins at Fajr.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
