import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/location_provider.dart';
import '../../../../shared/widgets/shimmer_loading.dart';
import '../../../adhkar/presentation/screens/adhkar_screen.dart';
import '../../../app_update/update_banner.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../../../ramadan/presentation/ramadan_screen.dart';
import '../../../settings/data/calculation_methods_list.dart';
import '../../../settings/presentation/screens/calculation_method_screen.dart';
import '../../../tracker/presentation/tracker_screen.dart';
import '../../../widget/widget_sync.dart';
import '../providers/prayer_times_provider.dart';
import '../widgets/countdown_loading_skeleton.dart';
import '../widgets/next_prayer_countdown.dart';
import '../widgets/prayer_timetable_card.dart';
import '../widgets/prayer_visuals.dart';
import 'prayer_schedule_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prayerTimesAsync = ref.watch(prayerTimesForTodayProvider);
    final currentNextAsync = ref.watch(currentAndNextPrayerProvider);
    final locationAsync = ref.watch(locationProvider);
    ref.watch(notificationScheduleProvider);
    ref.watch(widgetSyncProvider);

    Future<void> refresh() async {
      ref.invalidate(locationProvider);
      ref.invalidate(notificationScheduleProvider);
      try {
        await ref.read(locationProvider.future);
      } catch (_) {}
      await ref.read(prayerTimesForTodayProvider.future);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _TopBar()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                sliver: SliverList.list(
                  children: [
                    currentNextAsync.when(
                      skipLoadingOnRefresh: true,
                      skipLoadingOnReload: true,
                      data: (_) => const NextPrayerCountdown(),
                      loading: () => const CountdownLoadingSkeleton(),
                      error: (e, _) => _ErrorBlock(error: e),
                    ),
                    const UpdateBanner(),
                    if (locationAsync.hasValue && locationAsync.value == null) ...[
                      const SizedBox(height: 12),
                      _LocationBanner(onRetry: refresh),
                    ],
                    const SizedBox(height: 16),
                    prayerTimesAsync.when(
                      skipLoadingOnRefresh: true,
                      skipLoadingOnReload: true,
                      data: (prayerTime) {
                        final cn = currentNextAsync.valueOrNull;
                        return PrayerTimetableCard(
                          prayerTime: prayerTime,
                          currentPrayerType: cn?.current?.type,
                          nextPrayerTime: cn?.nextTime,
                        );
                      },
                      loading: () => const _TimetableSkeleton(),
                      error: (e, _) => _ErrorBlock(error: e),
                    ),
                    const SizedBox(height: 12),
                    const _TrackerTile(),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.nightlight_round,
                      color: AppColors.isha,
                      title: trText(context, 'رمضان', 'Ramadan'),
                      subtitle: trText(
                        context,
                        'الإمساكية وعدّاد الإفطار وتنبيه السحور',
                        'Imsakiya, iftar countdown and suhoor alert',
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const RamadanScreen()),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.calendar_month_rounded,
                      color: AppColors.primary,
                      title: trText(context, 'جدول مواقيت الشهر', 'Monthly timetable'),
                      subtitle: trText(
                        context,
                        'أوقات الصلاة لـ 30 يوماً قادمة حسب موقعك',
                        'Prayer times for the next 30 days at your location',
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const PrayerScheduleScreen()),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.volunteer_activism_rounded,
                      color: AppColors.accent,
                      title: AppLocalizations.of(context)!.homeAdhkarCardTitle,
                      subtitle: AppLocalizations.of(context)!.homeAdhkarCardSubtitle,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const AdhkarScreen()),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _MethodFooter(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? trText(context, 'صباح الخير', 'Good morning')
        : trText(context, 'مساء الخير', 'Good evening');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.heroMid, AppColors.heroEnd],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.mosque_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.appName,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  greeting,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: AppLocalizations.of(context)!.homeShareTooltip,
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              final l10n = AppLocalizations.of(context)!;
              Share.share(
                '${l10n.appName} — ${l10n.aboutDescription}\n'
                'https://play.google.com/store/apps/details?id=${AppConstants.playStoreAppId}',
                subject: l10n.appName,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TrackerTile extends ConsumerWidget {
  const _TrackerTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(prayerLogProvider).doneCount(ref.watch(currentDayProvider));
    return _ActionTile(
      icon: Icons.task_alt_rounded,
      color: AppColors.asr,
      title: trText(context, 'متابعة الصلوات', 'Prayer tracker'),
      subtitle: trText(
        context,
        'سجّلت اليوم {n} من 5',
        '{n} of 5 prayers logged today',
      ).replaceAll('{n}', '$done'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const TrackerScreen()),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.onRetry});
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_off_rounded, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              trText(
                context,
                'تعذّر تحديد موقعك الحالي، الأوقات محسوبة لآخر موقع محفوظ. فعّل الموقع لأوقات دقيقة.',
                'Could not get your location; times use the last saved location. Enable location for accurate times.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurface),
            ),
          ),
          TextButton(
            onPressed: () async {
              final enabled = await Geolocator.isLocationServiceEnabled();
              if (!enabled) {
                await Geolocator.openLocationSettings();
              } else if (await Geolocator.checkPermission() == LocationPermission.deniedForever) {
                await Geolocator.openAppSettings();
              }
              await onRetry();
            },
            child: Text(trText(context, 'تفعيل', 'Enable')),
          ),
        ],
      ),
    );
  }
}

class _MethodFooter extends ConsumerWidget {
  const _MethodFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final methodId = ref.watch(effectiveCalculationMethodIdProvider).valueOrNull;
    if (methodId == null) return const SizedBox.shrink();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Center(
      child: TextButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const CalculationMethodScreen()),
        ),
        icon: const Icon(Icons.tune_rounded, size: 18),
        label: Text(
          '${trText(context, 'طريقة الحساب', 'Method')}: ${getCalculationMethodDisplayName(methodId, isAr)}',
          style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _TimetableSkeleton extends StatelessWidget {
  const _TimetableSkeleton();

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget box(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(8)),
        );
    return ShimmerLoading(
      duration: const Duration(milliseconds: 1600),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: List.generate(6, (_) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [box(38, 38), const SizedBox(width: 14), box(80, 16), const Spacer(), box(56, 16)],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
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
