import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../features/notifications/data/notification_service.dart';
import '../../shared/providers/shared_preferences_provider.dart';
import '../../features/notifications/presentation/providers/notification_schedule_provider.dart';
import '../../features/prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../features/prayer_times/presentation/screens/home_screen.dart';
import '../../shared/providers/location_provider.dart';
import '../../features/qibla/presentation/screens/qibla_screen.dart';
import '../../features/quran/data/surahs_data.dart';
import '../../features/quran/presentation/screens/quran_screen.dart';
import '../../features/quran/presentation/screens/surah_reader_screen.dart';
import '../../features/settings/presentation/providers/settings_provider.dart';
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

  IconData get outlinedIcon {
    switch (this) {
      case NavTab.home:
        return Icons.home_outlined;
      case NavTab.qibla:
        return Icons.explore_outlined;
      case NavTab.quran:
        return Icons.menu_book_outlined;
      case NavTab.tasbeeh:
        return Icons.touch_app_outlined;
      case NavTab.settings:
        return Icons.settings_outlined;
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
    NotificationService.instance.surahToOpen.addListener(_openRequestedSurah);
    // طلب صلاحية الموقع مرة واحدة عند أول تشغيل للتطبيق
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestLocationPermissionOnce();
      _checkPendingFlags();
      _openRequestedSurah();
      _maybeAskForRating();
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
    NotificationService.instance.surahToOpen.removeListener(_openRequestedSurah);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  static const String _kPendingLocationUpdate = 'pending_location_update';
  static const String _kPendingOpenSurah = 'pending_open_surah';

  /// أعلام يكتبها الجانب الأصلي عند الضغط على إشعار:
  /// «تحديث الموقع» من إشعار الأذان، أو فتح سورة (مثل الكهف) من تذكير الجمعة.
  Future<void> _checkPendingFlags() async {
    final prefs = ref.read(sharedPreferencesProvider);
    // الجانب الأصلي يكتب مباشرة في الملف، فنعيد التحميل لرؤية القيم الجديدة.
    await prefs.reload();
    if (!mounted) return;
    if (prefs.getBool(_kPendingLocationUpdate) == true) {
      await prefs.remove(_kPendingLocationUpdate);
      ref.invalidate(locationProvider);
      ref.invalidate(prayerTimesForTodayProvider);
      ref.invalidate(prayerTimesTomorrowProvider);
      ref.invalidate(currentAndNextPrayerProvider);
      ref.invalidate(notificationScheduleProvider);
    }
    final surahNumber = prefs.getInt(_kPendingOpenSurah);
    if (surahNumber != null) {
      await prefs.remove(_kPendingOpenSurah);
      _openSurah(surahNumber);
    }
  }

  void _openRequestedSurah() {
    final request = NotificationService.instance.surahToOpen;
    final number = request.value;
    if (number == null || !mounted) return;
    request.value = null;
    _openSurah(number);
  }

  void _openSurah(int number) {
    final matches = surahsList.where((s) => s.number == number);
    if (matches.isEmpty || !mounted) return;
    setState(() => _current = NavTab.quran);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SurahReaderScreen(surah: matches.first)),
    );
  }

  /// طلب تقييم لطيف مرة واحدة فقط، بعد أن يفتح المستخدم التطبيق 5 مرات.
  Future<void> _maybeAskForRating() async {
    if (!Platform.isAndroid) return;
    final repo = ref.read(appSettingsRepositoryProvider);
    final launches = await repo.incrementLaunchCount();
    if (launches < 5 || repo.ratePromptDone) return;
    await Future<void>.delayed(const Duration(seconds: 4));
    if (!mounted) return;
    await repo.setRatePromptDone();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final rate = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.star_rounded, size: 40, color: Color(0xFFD8B46A)),
        title: Text(l10n.rateDialogTitle, textAlign: TextAlign.center),
        content: Text(l10n.rateDialogBody, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.rateDialogLater),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.rateDialogRate),
          ),
        ],
      ),
    );
    if (rate != true) return;
    final market = Uri.parse('market://details?id=${AppConstants.playStoreAppId}');
    final web = Uri.parse('https://play.google.com/store/apps/details?id=${AppConstants.playStoreAppId}');
    try {
      if (await launchUrl(market, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // لا يوجد متجر Google Play على الجهاز: نفتح صفحة الويب.
    }
    await launchUrl(web, mode: LaunchMode.externalApplication);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // عند العودة للتطبيق أعد جدولة الإشعارات لضمان أن أذان المغرب وغيره مجدول حتى لو كان التطبيق مغلقاً
    if (state == AppLifecycleState.resumed) {
      _checkPendingFlags();

      // تحديث الموقع واليوم الحالي ثم إعادة حساب الأوقات والجدولة تلقائياً.
      ref.invalidate(currentDayProvider);
      ref.invalidate(locationProvider);
      ref.invalidate(currentAndNextPrayerProvider);

      ref.invalidate(notificationScheduleProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationScheduleProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: IndexedStack(
        index: _current.index,
        children: NavTab.values.map((t) => t.screen).toList(),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: _current.index,
          onDestinationSelected: (i) => setState(() => _current = NavTab.values[i]),
          destinations: [
            for (final tab in NavTab.values)
              NavigationDestination(
                icon: Icon(tab.outlinedIcon),
                selectedIcon: Icon(tab.icon),
                label: tab.label(context),
              ),
          ],
        ),
      ),
    );
  }
}
