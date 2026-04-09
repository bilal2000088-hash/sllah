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

/// شاشة اختيار صوت أذان الفجر فقط. الخيار الأول «نفس صوت الأذان العام» يلغي التخصيص.
class FajrMuezzinPickerScreen extends ConsumerWidget {
  const FajrMuezzinPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final selectedIdAsync = ref.watch(selectedMuezzinIdProvider);
    final fajrIdAsync = ref.watch(fajrMuezzinIdProvider);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) AppSoundService.instance.stop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.settingsFajrAdhanTitle),
        ),
        body: fajrIdAsync.when(
          data: (fajrId) => selectedIdAsync.when(
            data: (defaultId) {
              final effectiveFajrId = fajrId ?? defaultId;
              return ListView(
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
                  _buildTile(
                    context,
                    ref,
                    theme,
                    l10n,
                    optionId: null,
                    previewSourceId: adhanSourceId(defaultId),
                    titleAr: l10n.settingsFajrAdhanSameAsDefault,
                    titleEn: l10n.settingsFajrAdhanSameAsDefault,
                    isSelected: fajrId == null,
                    onSelect: () async {
                      AppSoundService.instance.stop();
                      await ref.read(fajrMuezzinIdProvider.notifier).setFajrMuezzinId(null);
                      ref.invalidate(notificationScheduleProvider);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    onPreview: () => AppSoundService.instance.playAdhanForMuezzin(
                      defaultId,
                      volume: ref.read(volumeProvider),
                    ),
                  ),
                  ...List.generate(Muezzins.all.length, (index) {
                    final m = Muezzins.all[index];
                    final isSelected = effectiveFajrId == m.id;
                    return _buildTile(
                      context,
                      ref,
                      theme,
                      l10n,
                      optionId: m.id,
                      previewSourceId: Muezzins.isSilent(m.id) ? null : adhanSourceId(m.id),
                      titleAr: m.nameAr,
                      titleEn: m.nameEn,
                      isSelected: isSelected,
                      onSelect: () async {
                        AppSoundService.instance.stop();
                        await ref.read(fajrMuezzinIdProvider.notifier).setFajrMuezzinId(m.id);
                        ref.invalidate(notificationScheduleProvider);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      onPreview: Muezzins.isSilent(m.id)
                      ? null
                      : () => AppSoundService.instance.playAdhanForMuezzin(
                            m.id,
                            volume: ref.read(volumeProvider),
                          ),
                    );
                  }),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(l10n.adhkarError(e))),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(l10n.adhkarError(e))),
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n, {
    required String? optionId,
    String? previewSourceId,
    required String titleAr,
    required String titleEn,
    required bool isSelected,
    required VoidCallback onSelect,
    VoidCallback? onPreview,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelect,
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
                      titleAr,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (optionId != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        titleEn,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onPreview != null && previewSourceId != null)
                Material(
                  color: Colors.transparent,
                  child: PlayStopSoundButton(
                    sourceId: previewSourceId,
                    onPlay: onPreview,
                    size: 32,
                    tooltip: l10n.muezzinPreview,
                  ),
                )
              else if (onPreview != null)
                Material(
                  color: Colors.transparent,
                  child: IconButton(
                    onPressed: onPreview,
                    icon: Icon(
                      Icons.play_circle_outline_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                    tooltip: l10n.muezzinPreview,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
