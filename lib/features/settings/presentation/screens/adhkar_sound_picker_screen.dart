import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/play_stop_sound_button.dart';
import '../../../notifications/data/app_sound_service.dart';
import '../../../notifications/domain/adhkar_sound.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../providers/settings_provider.dart';

/// شاشة اختيار صوت تذكير الأذكار في الإشعارات.
class AdhkarSoundPickerScreen extends ConsumerWidget {
  const AdhkarSoundPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final pref = ref.watch(adhkarPreferenceProvider);
    final selectedId = pref.adhkarSoundId;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) AppSoundService.instance.stop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.settingsAdhkarReminderSoundTitle),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                l10n.settingsAdhkarReminderSoundHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            ...AdhkarSounds.all.map((s) {
              final isSelected = s.id == selectedId;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    AppSoundService.instance.stop();
                    await pref.setAdhkarSoundId(s.id);
                    ref.invalidate(adhkarPreferenceProvider);
                    ref.invalidate(notificationScheduleProvider);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Icon(
                          isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          color: isSelected ? AppColors.primary : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          size: 24,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.nameAr,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.nameEn,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!AdhkarSounds.isSilent(s.id))
                          PlayStopSoundButton(
                            sourceId: adhkarSourceId(s.id),
                            onPlay: () => AppSoundService.instance.playAdhkarSound(
                              s.id,
                              volume: ref.read(volumeProvider),
                            ),
                            size: 32,
                            tooltip: l10n.settingsAdhanPreview,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
