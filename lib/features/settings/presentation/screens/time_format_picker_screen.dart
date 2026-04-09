import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../providers/settings_provider.dart';

/// اختيار صيغة الوقت: 12 ساعة (ص/م) أو 24 ساعة.
class TimeFormatPickerScreen extends ConsumerWidget {
  const TimeFormatPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final use24 = ref.watch(timeFormat24Provider);
    final options = [
      (value: false, title: l10n.settingsTimeFormat12),
      (value: true, title: l10n.settingsTimeFormat24),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTimeFormat)),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        itemCount: options.length,
        itemBuilder: (context, index) {
          final o = options[index];
          final isSelected = use24 == o.value;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                await ref.read(timeFormat24Provider.notifier).setTimeFormat24(o.value);
                ref.invalidate(notificationScheduleProvider);
                // إعادة جدولة الإشعارات فوراً بالصيغة الجديدة
                await ref.read(notificationScheduleProvider.future);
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
                      child: Text(
                        o.title,
                        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
