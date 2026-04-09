import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/play_stop_sound_button.dart';
import '../../../notifications/data/app_sound_service.dart';
import '../../../notifications/domain/muezzin.dart';
import '../../../notifications/presentation/providers/muezzin_provider.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../providers/settings_provider.dart';

/// شاشة اختيار المؤذن (صوت الأذان في الإشعارات والتشغيل داخل التطبيق).
/// تدعم معاينة الأذان قبل الاختيار.
class MuezzinPickerScreen extends ConsumerWidget {
  const MuezzinPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final selectedIdAsync = ref.watch(selectedMuezzinIdProvider);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) AppSoundService.instance.stop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.muezzinTitle),
        ),
        body: selectedIdAsync.when(
        data: (selectedId) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                l10n.muezzinPreviewHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            ...List.generate(Muezzins.all.length, (index) {
              final m = Muezzins.all[index];
              final isSelected = m.id == selectedId;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    AppSoundService.instance.stop();
                    await ref.read(selectedMuezzinIdProvider.notifier).setSelected(m.id);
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
                                m.nameAr,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                m.nameEn,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!Muezzins.isSilent(m.id))
                          Material(
                            color: Colors.transparent,
                            child: PlayStopSoundButton(
                              sourceId: adhanSourceId(m.id),
                              onPlay: () => AppSoundService.instance.playAdhanForMuezzin(
                                m.id,
                                volume: ref.read(volumeProvider),
                              ),
                              size: 32,
                              tooltip: l10n.muezzinPreview,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l10n.adhkarError(e))),
        ),
      ),
    );
  }
}
