import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/tr_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../widget/widget_sync.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/location_status_card.dart';
import '../../../../shared/widgets/play_stop_sound_button.dart';
import '../../../notifications/data/app_sound_service.dart';
import '../../../notifications/data/notification_service.dart';
import '../../../notifications/domain/muezzin.dart';
import '../../../notifications/presentation/providers/muezzin_provider.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../data/app_settings_repository.dart';
import '../../data/calculation_methods_list.dart';
import '../providers/settings_provider.dart';
import 'about_screen.dart';
import 'calculation_method_screen.dart';
import 'locale_picker_screen.dart';
import 'adhkar_schedule_screen.dart';
import 'adhkar_sound_picker_screen.dart';
import 'fajr_muezzin_picker_screen.dart';
import 'muezzin_picker_screen.dart';
import 'theme_mode_picker_screen.dart';
import 'time_format_picker_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final selectedMuezzin = ref.watch(selectedMuezzinProvider);
    final fajrMuezzinIdAsync = ref.watch(fajrMuezzinIdProvider);
    final soundEnabled = ref.watch(soundEnabledProvider);
    final volume = ref.watch(volumeProvider);
    final adhanNotificationsEnabled = ref.watch(adhanNotificationsEnabledProvider);
    final adhkarNotificationsEnabled = ref.watch(adhkarNotificationsEnabledProvider);
    final themeMode = ref.watch(themeModeProvider);
    final localeCode = ref.watch(localeCodeProvider);
    final timeFormat24 = ref.watch(timeFormat24Provider);
    final calculationMethodId = ref.watch(calculationMethodIdProvider);
    final preAdhanMinutes = ref.watch(preAdhanMinutesProvider);
    final kahfReminder = ref.watch(kahfReminderProvider);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    String themeModeSubtitle() {
      switch (themeMode) {
        case ThemeMode.dark: return l10n.settingsThemeDark;
        case ThemeMode.light: return l10n.settingsThemeLight;
        case ThemeMode.system: return l10n.settingsThemeSystem;
      }
    }
    String localeSubtitle() {
      if (localeCode == 'ar') return l10n.settingsLocaleAr;
      if (localeCode == 'en') return l10n.settingsLocaleEn;
      return kExtraLocales[localeCode] ?? l10n.settingsLocaleSystem;
    }
    String timeFormatSubtitle() =>
        timeFormat24 ? l10n.settingsTimeFormat24 : l10n.settingsTimeFormat12;

    final isDark = theme.brightness == Brightness.dark;
    final sectionCardColor = isDark
        ? theme.colorScheme.surfaceContainerHigh
        : theme.colorScheme.surface;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _buildSectionHeader(theme, l10n.settingsSectionLocation, Icons.location_on_rounded),
          const SizedBox(height: 10),
          LocationStatusCard(
            onLocationRefreshed: () {
              ref.invalidate(notificationScheduleProvider);
            },
          ),
          const SizedBox(height: 28),
          _buildSection(
            theme,
            sectionCardColor,
            l10n.settingsSectionNotifications,
            Icons.notifications_rounded,
            [
              _SettingsTile(
                icon: Icons.volume_up_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsSound,
                subtitle: soundEnabled ? l10n.settingsSoundOn : l10n.settingsSoundMuted,
                trailingWidget: Switch(
                  value: soundEnabled,
                  onChanged: (v) async {
                    await ref.read(soundEnabledProvider.notifier).setEnabled(v);
                    ref.invalidate(notificationScheduleProvider);
                  },
                ),
                onTap: () async {
                  await ref.read(soundEnabledProvider.notifier).setEnabled(!soundEnabled);
                  ref.invalidate(notificationScheduleProvider);
                },
              ),
              _SettingsTile(
                icon: Icons.graphic_eq_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsVolume,
                subtitle: '${(volume * 100).round()}%',
                trailingWidget: SizedBox(
                  width: 120,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
                      thumbColor: AppColors.primary,
                    ),
                    child: Slider(
                      value: volume,
                      onChanged: (v) {
                        // تحديث القيمة + مزامنة مستوى صوت المعاينة مباشرة.
                        ref.read(volumeProvider.notifier).setVolume(v);
                        AppSoundService.instance.setPlaybackVolume(v);
                      },
                    ),
                  ),
                ),
                onTap: () {},
              ),
              _SettingsTile(
                icon: Icons.record_voice_over_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsAdhanVoice,
                subtitle: selectedMuezzin.nameAr,
                trailingWidget: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayStopSoundButton(
                      sourceId: adhanSourceId(selectedMuezzin.id),
                      onPlay: () => AppSoundService.instance.playAdhanForMuezzin(
                        selectedMuezzin.id,
                        volume: ref.read(volumeProvider),
                      ),
                      size: 26,
                      tooltip: l10n.settingsAdhanPreview,
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MuezzinPickerScreen()),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.wb_twilight_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsFajrAdhanVoice,
                subtitle: fajrMuezzinIdAsync.when(
                  data: (id) => id == null ? l10n.settingsFajrAdhanSameAsDefault : Muezzins.getById(id).nameAr,
                  loading: () => l10n.settingsFajrAdhanSameAsDefault,
                  error: (_, __) => l10n.settingsFajrAdhanSameAsDefault,
                ),
                trailingWidget: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayStopSoundButton(
                      sourceId: adhanSourceId(fajrMuezzinIdAsync.valueOrNull ?? selectedMuezzin.id),
                      onPlay: () => AppSoundService.instance.playAdhanForMuezzin(
                        fajrMuezzinIdAsync.valueOrNull ?? selectedMuezzin.id,
                        volume: ref.read(volumeProvider),
                      ),
                      size: 26,
                      tooltip: l10n.settingsAdhanPreview,
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const FajrMuezzinPickerScreen()),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.notification_important_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsAdhkarReminderSound,
                subtitle: ref.watch(adhkarPreferenceProvider).adhkarSound.nameAr,
                trailingWidget: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PlayStopSoundButton(
                      sourceId: adhkarSourceId(ref.read(adhkarPreferenceProvider).adhkarSoundId),
                      onPlay: () => AppSoundService.instance.playAdhkarSound(
                        ref.read(adhkarPreferenceProvider).adhkarSoundId,
                        volume: ref.read(volumeProvider),
                      ),
                      size: 26,
                      tooltip: l10n.settingsAdhanPreview,
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdhkarSoundPickerScreen()),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.schedule_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsAdhkarScheduleTitle,
                subtitle: l10n.settingsAdhkarScheduleHint,
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdhkarScheduleScreen()),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.mosque_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsAdhanNotifications,
                subtitle: adhanNotificationsEnabled ? l10n.settingsOn : l10n.settingsOff,
                trailingWidget: Switch(
                  value: adhanNotificationsEnabled,
                  onChanged: (v) async {
                    await ref.read(adhanNotificationsEnabledProvider.notifier).setEnabled(v);
                    ref.invalidate(notificationScheduleProvider);
                  },
                ),
                onTap: () async {
                  await ref.read(adhanNotificationsEnabledProvider.notifier).setEnabled(!adhanNotificationsEnabled);
                  ref.invalidate(notificationScheduleProvider);
                },
              ),
              _SettingsTile(
                icon: Icons.menu_book_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsAdhkarNotifications,
                subtitle: adhkarNotificationsEnabled ? l10n.settingsOn : l10n.settingsOff,
                trailingWidget: Switch(
                  value: adhkarNotificationsEnabled,
                  onChanged: (v) async {
                    await ref.read(adhkarNotificationsEnabledProvider.notifier).setEnabled(v);
                    ref.invalidate(notificationScheduleProvider);
                  },
                ),
                onTap: () async {
                  await ref.read(adhkarNotificationsEnabledProvider.notifier).setEnabled(!adhkarNotificationsEnabled);
                  ref.invalidate(notificationScheduleProvider);
                },
              ),
              _SettingsTile(
                icon: Icons.alarm_rounded,
                iconColor: AppColors.accent,
                title: l10n.settingsPreAdhan,
                subtitle: preAdhanMinutes == 0
                    ? l10n.settingsOff
                    : l10n.settingsPreAdhanMinutes(preAdhanMinutes),
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () async {
                  final picked = await showModalBottomSheet<int>(
                    context: context,
                    showDragHandle: true,
                    builder: (sheetContext) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final m in AppSettingsRepository.preAdhanOptions)
                            ListTile(
                              leading: Icon(
                                m == preAdhanMinutes
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: AppColors.primary,
                              ),
                              title: Text(m == 0 ? l10n.settingsOff : l10n.settingsPreAdhanMinutes(m)),
                              onTap: () => Navigator.of(sheetContext).pop(m),
                            ),
                        ],
                      ),
                    ),
                  );
                  if (picked == null || picked == preAdhanMinutes) return;
                  await ref.read(preAdhanMinutesProvider.notifier).setMinutes(picked);
                  ref.invalidate(notificationScheduleProvider);
                },
              ),
              _SettingsTile(
                icon: Icons.auto_stories_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsKahfReminder,
                subtitle: kahfReminder ? l10n.settingsKahfReminderHint : l10n.settingsOff,
                trailingWidget: Switch(
                  value: kahfReminder,
                  onChanged: (v) async {
                    await ref.read(kahfReminderProvider.notifier).setEnabled(v);
                    ref.invalidate(notificationScheduleProvider);
                  },
                ),
                onTap: () async {
                  await ref.read(kahfReminderProvider.notifier).setEnabled(!kahfReminder);
                  ref.invalidate(notificationScheduleProvider);
                },
              ),
              _SettingsTile(
                icon: Icons.notification_add_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsTestNotification,
                subtitle: l10n.settingsTestNotificationHint,
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () async {
                  try {
                    await NotificationService.instance.showTestNotification(
                      channelId: selectedMuezzin.adhanChannelId,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.settingsTestNotificationSent),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${l10n.settingsOff}: $e'),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: theme.colorScheme.error,
                        ),
                      );
                    }
                  }
                },
              ),
              _SettingsTile(
                icon: Icons.schedule_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsRescheduleAdhanNow,
                subtitle: l10n.settingsRescheduleAdhanNowHint,
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  ref.invalidate(notificationScheduleProvider);
                  ref.invalidate(prayerTimesForTodayProvider);
                  ref.invalidate(prayerTimesTomorrowProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.settingsRescheduleAdhanDone),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              if (Platform.isAndroid)
                _SettingsTile(
                  icon: Icons.settings_applications_rounded,
                  iconColor: theme.colorScheme.primary,
                  title: l10n.settingsOpenAppSettings,
                  subtitle: l10n.settingsOpenAppSettingsHint,
                  trailing: Icons.arrow_forward_ios_rounded,
                  onTap: () => openAppSettings(),
                ),
            ],
          ),
          _buildSection(
            theme,
            sectionCardColor,
            l10n.settingsSectionPrayer,
            Icons.mosque_rounded,
            [
              _SettingsTile(
                icon: Icons.calculate_rounded,
                iconColor: AppColors.asr,
                title: l10n.settingsCalculationMethod,
                subtitle: getCalculationMethodDisplayName(calculationMethodId, isAr),
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const CalculationMethodScreen()),
                  );
                },
              ),
            ],
          ),
          _buildSection(
            theme,
            sectionCardColor,
            l10n.settingsSectionGeneral,
            Icons.tune_rounded,
            [
              _SettingsTile(
                icon: Icons.language_rounded,
                iconColor: AppColors.accent,
                title: l10n.settingsLanguage,
                subtitle: localeSubtitle(),
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const LocalePickerScreen()),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.widgets_rounded,
                iconColor: AppColors.primary,
                title: trText(context, 'ويدجت الشاشة الرئيسية', 'Home screen widget'),
                subtitle: trText(context, 'الصلاة القادمة والعدّاد على شاشة هاتفك',
                    'Next prayer and countdown on your home screen'),
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final hint = trText(
                    context,
                    'اضغط مطولاً على الشاشة الرئيسية، ثم «الأدوات»، واختر مُنادٍ.',
                    'Long-press your home screen, tap Widgets, then choose Munadi.',
                  );
                  if (!await requestPinWidget()) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(hint), behavior: SnackBarBehavior.floating),
                    );
                  }
                },
              ),
              _SettingsTile(
                icon: Icons.dark_mode_rounded,
                iconColor: AppColors.maghrib,
                title: l10n.settingsAppearance,
                subtitle: themeModeSubtitle(),
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ThemeModePickerScreen()),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.schedule_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsTimeFormat,
                subtitle: timeFormatSubtitle(),
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TimeFormatPickerScreen()),
                  );
                },
              ),
            ],
          ),
          _buildSection(
            theme,
            sectionCardColor,
            l10n.settingsSectionApp,
            Icons.apps_rounded,
            [
              _SettingsTile(
                icon: Icons.share_rounded,
                iconColor: AppColors.primary,
                title: l10n.settingsShareApp,
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () async {
                  final storeUrl = Platform.isAndroid
                      ? 'https://play.google.com/store/apps/details?id=${AppConstants.playStoreAppId}'
                      : 'https://apps.apple.com/app/salatify';
                  final text = '${l10n.appName} - ${l10n.aboutDescription}\n$storeUrl';
                  try {
                    await Share.share(text, subject: l10n.appName);
                  } catch (_) {
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            l10n.settingsShareCopiedFallback,
                            textDirection: TextDirection.ltr,
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
              ),
              _SettingsTile(
                icon: Icons.star_rounded,
                iconColor: AppColors.accent,
                title: l10n.settingsRateApp,
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () async {
                  final uri = Platform.isAndroid
                      ? Uri.parse(
                          'https://play.google.com/store/apps/details?id=${AppConstants.playStoreAppId}',
                        )
                      : Uri.parse('https://apps.apple.com/app/salatify');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                iconColor: AppColors.asr,
                title: l10n.settingsAbout,
                trailing: Icons.arrow_forward_ios_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary.withValues(alpha: 0.9)),
          const SizedBox(width: 8),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    ThemeData theme,
    Color cardColor,
    String title,
    IconData sectionIcon,
    List<Widget> tiles,
  ) {
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(theme, title, sectionIcon),
        const SizedBox(height: 10),
        Material(
          color: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: isDark
                  ? null
                  : Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.08),
                      width: 1,
                    ),
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 78,
                      endIndent: 20,
                      color: theme.colorScheme.outline.withValues(alpha: 0.08),
                    ),
                  tiles[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.trailingWidget,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final IconData? trailing;
  final Widget? trailingWidget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
        highlightColor: theme.colorScheme.primary.withValues(alpha: 0.04),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: theme.brightness == Brightness.dark ? 0.25 : 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingWidget != null)
                  trailingWidget!
                else if (trailing != null)
                  Icon(
                    trailing,
                    size: 18,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
