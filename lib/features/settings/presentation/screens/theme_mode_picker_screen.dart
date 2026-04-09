import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/settings_provider.dart';

/// اختيار مظهر التطبيق: تلقائي، فاتح، غامق.
class ThemeModePickerScreen extends ConsumerWidget {
  const ThemeModePickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final current = ref.watch(themeModeProvider);
    final options = [
      (mode: ThemeMode.system, title: l10n.themeSystem),
      (mode: ThemeMode.light, title: l10n.themeLight),
      (mode: ThemeMode.dark, title: l10n.themeDark),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appearanceTitle)),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        itemCount: options.length,
        itemBuilder: (context, index) {
          final o = options[index];
          final isSelected = current == o.mode;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                await ref.read(themeModeProvider.notifier).setThemeMode(o.mode);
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
