import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri_date/hijri.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/location_provider.dart';
import '../providers/prayer_times_provider.dart';
import 'countdown_loading_skeleton.dart';
import 'prayer_visuals.dart';

/// بطاقة الواجهة الرئيسية: الموقع والتاريخ والصلاة القادمة مع عدّاد تنازلي وشريط تقدّم.
class NextPrayerCountdown extends ConsumerStatefulWidget {
  const NextPrayerCountdown({super.key});

  @override
  ConsumerState<NextPrayerCountdown> createState() => _NextPrayerCountdownState();
}

class _NextPrayerCountdownState extends ConsumerState<NextPrayerCountdown> {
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
    final theme = Theme.of(context);
    final async = ref.watch(currentAndNextPrayerProvider);
    final place = ref.watch(locationVillageNameProvider).valueOrNull;

    return async.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: (data) {
        final next = data.next;
        final nextTime = data.nextTime;
        if (next == null || nextTime == null) return const CountdownLoadingSkeleton();

        final now = DateTime.now();
        var remaining = nextTime.difference(now);
        if (remaining.isNegative) remaining = Duration.zero;
        final start = data.current?.time ?? DateTime(now.year, now.month, now.day);
        final total = nextTime.difference(start).inSeconds;
        final progress = total <= 0
            ? 0.0
            : (now.difference(start).inSeconds / total).clamp(0.0, 1.0);

        final slot = DaySlotX.fromPrayer(next.type);
        // أرقام العدّاد بنفس نوع أرقام الأوقات حسب لغة التطبيق.
        final zero = DateFormat('m', Localizations.localeOf(context).languageCode)
            .format(DateTime(2000))
            .codeUnitAt(0);
        String two(int v) => String.fromCharCodes(
              v.toString().padLeft(2, '0').codeUnits.map((c) => zero + (c - 0x30)),
            );
        final hh = two(remaining.inHours);
        final mm = two(remaining.inMinutes % 60);
        final ss = two(remaining.inSeconds % 60);

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [AppColors.heroStart, AppColors.heroMid, AppColors.heroEnd],
              stops: [0.0, 0.55, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.heroMid.withValues(alpha: 0.35),
                blurRadius: 30,
                offset: const Offset(0, 14),
                spreadRadius: -6,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Stack(
              children: [
                // زخارف خفيفة
                PositionedDirectional(
                  end: -40,
                  top: -40,
                  child: _Glow(size: 180, color: AppColors.accentLight.withValues(alpha: 0.10)),
                ),
                PositionedDirectional(
                  start: -60,
                  bottom: -70,
                  child: _Glow(size: 200, color: Colors.white.withValues(alpha: 0.06)),
                ),
                PositionedDirectional(
                  end: 18,
                  bottom: 70,
                  child: Icon(
                    Icons.mosque_rounded,
                    size: 110,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HeaderRow(place: place),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(slot.icon, size: 18, color: AppColors.accentLight),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppLocalizations.of(context)!.nextPrayerLabel,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              slot.label(context),
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                          ),
                          Text(
                            prayerTimeFormat(context, ref).format(nextTime),
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: AppColors.accentLight,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  trText(context, 'متبقٍ', 'Remaining'),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.75),
                                  ),
                                ),
                                const Spacer(),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    '$hh:$mm:$ss',
                                    style: theme.textTheme.headlineMedium?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                                backgroundColor: Colors.white.withValues(alpha: 0.12),
                                valueColor: const AlwaysStoppedAnimation(AppColors.accentLight),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const CountdownLoadingSkeleton(),
      error: (e, _) => _ErrorCard(error: e),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.place});
  final String? place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final gregorian =
        DateFormat(lang == 'ar' ? 'EEEE، d MMMM' : 'EEEE, d MMMM', lang).format(now);
    HijriDate.setLocal(lang);
    final hijri = HijriDate.now();
    final hijriStr = '${hijri.toFormat('dd MMMM yyyy')} ${switch (lang) {
      'ar' => 'هـ',
      'ur' => 'ھ',
      'id' => 'H',
      'tr' => 'H.',
      _ => 'AH',
    }}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                gregorian,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hijriStr,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.accentLight.withValues(alpha: 0.95),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (place != null && place!.trim().isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxWidth: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    place!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: theme.colorScheme.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.homeError(error),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
