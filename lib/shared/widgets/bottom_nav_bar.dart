import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/theme/app_colors.dart';
import '../../features/notifications/data/notification_service.dart';
import '../../shared/providers/shared_preferences_provider.dart';
import '../../features/notifications/presentation/providers/notification_schedule_provider.dart';
import '../../features/prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../features/prayer_times/presentation/screens/home_screen.dart';
import '../../shared/providers/location_provider.dart';
import '../../features/settings/presentation/providers/settings_provider.dart';
import '../../features/qibla/presentation/screens/qibla_screen.dart';
import '../../features/quran/presentation/screens/quran_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/tasbeeh/presentation/screens/tasbeeh_screen.dart';
import '../../l10n/app_localizations.dart';

enum NavTab { home, qibla, quran, tasbeeh, settings }

extension on NavTab {
  String label(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    switch (this) {
      case NavTab.home:
        return l10n.navHome;
      case NavTab.qibla:
        return l10n.navQibla;
      case NavTab.quran:
        return l10n.navQuran;
      case NavTab.tasbeeh:
        return l10n.navTasbeeh;
      case NavTab.settings:
        return l10n.navSettings;
    }
  }

  IconData get icon {
    switch (this) {
      case NavTab.home:
        return Icons.home_rounded;
      case NavTab.qibla:
        return Icons.explore_rounded;
      case NavTab.quran:
        return Icons.menu_book_rounded;
      case NavTab.tasbeeh:
        return Icons.touch_app_rounded;
      case NavTab.settings:
        return Icons.settings_rounded;
    }
  }

  Widget get screen {
    switch (this) {
      case NavTab.home:
        return const HomeScreen();
      case NavTab.qibla:
        return const QiblaScreen();
      case NavTab.quran:
        return const QuranScreen();
      case NavTab.tasbeeh:
        return const TasbeehScreen();
      case NavTab.settings:
        return const SettingsScreen();
    }
  }
}

class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold>
    with WidgetsBindingObserver {
  NavTab _current = NavTab.home;

  static const String _kLocationPermissionRequestedOnce = 'location_permission_requested_once';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // طلب صلاحية الموقع مرة واحدة عند أول تشغيل للتطبيق
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestLocationPermissionOnce();
    });
    // طلب صلاحية الجدولة الدقيقة مرة واحدة فقط (بعد تأخير لتجنب تعارض مع طلب الإشعارات في MainActivity)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!Platform.isAndroid) return;
      Future.delayed(const Duration(seconds: 4), () async {
        final prefs = ref.read(sharedPreferencesProvider);
        if (prefs.getBool('exact_alarm_permission_requested') == true) return;
        await NotificationService.instance.ensureExactAlarmPermission();
        await prefs.setBool('exact_alarm_permission_requested', true);
      });
    });
  }

  /// يطلب صلاحية الموقع مرة واحدة فقط عند أول تشغيل؛ بعدها لا يُعاد الطلب تلقائياً.
  Future<void> _requestLocationPermissionOnce() async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_kLocationPermissionRequestedOnce) == true) return;
    final status = await Geolocator.checkPermission();
    if (status == LocationPermission.denied) {
      await Future.delayed(const Duration(milliseconds: 800));
      await Geolocator.requestPermission();
    }
    await prefs.setBool(_kLocationPermissionRequestedOnce, true);
    if (mounted) ref.invalidate(locationProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  static const String _kPendingLocationUpdate = 'pending_location_update';

  /// إذا فُتح التطبيق من زر «تحديث الموقع» في إشعار الأذان، نحدّث الموقع ونعيد جدولة الأذان.
  void _checkPendingLocationUpdate(WidgetRef ref) {
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_kPendingLocationUpdate) == true) {
      prefs.remove(_kPendingLocationUpdate);
      ref.invalidate(locationProvider);
      ref.invalidate(prayerTimesForTodayProvider);
      ref.invalidate(prayerTimesTomorrowProvider);
      ref.invalidate(currentAndNextPrayerProvider);
      ref.invalidate(notificationScheduleProvider);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // عند العودة للتطبيق أعد جدولة الإشعارات لضمان أن أذان المغرب وغيره مجدول حتى لو كان التطبيق مغلقاً
    if (state == AppLifecycleState.resumed) {
      _checkPendingLocationUpdate(ref);

      // ربط الموقع بأوقات الصلاة/الإشعارات: عند رجوع التطبيق، إن كانت الإشعارات مفعلة
      // نحدّث الموقع ثم نعيد حساب أوقات الصلاة وجدولة الإشعارات تلقائيا.
      final notificationsEnabled = ref.read(notificationsEnabledProvider);
      if (notificationsEnabled) {
        ref.invalidate(locationProvider);
        ref.invalidate(prayerTimesForTodayProvider);
        ref.invalidate(prayerTimesTomorrowProvider);
        ref.invalidate(currentAndNextPrayerProvider);
      }

      ref.invalidate(notificationScheduleProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(
        index: _current.index,
        children: NavTab.values.map((t) => t.screen).toList(),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: NavTab.values.map((tab) {
                final selected = _current == tab;
                return Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _current = tab),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tab.icon,
                              size: 26,
                              color: selected
                                  ? (isDark ? AppColors.primaryLight : AppColors.primary)
                                  : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tab.label(context),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                                color: selected
                                    ? (isDark ? AppColors.primaryLight : AppColors.primary)
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
