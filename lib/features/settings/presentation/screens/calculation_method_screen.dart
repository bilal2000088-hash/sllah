import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../data/calculation_methods_list.dart';
import '../providers/settings_provider.dart';

/// شاشة اختيار طريقة حساب أوقات الصلاة.
class CalculationMethodScreen extends ConsumerWidget {
  const CalculationMethodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final selectedId = ref.watch(calculationMethodIdProvider);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final description = selectedId == 'auto'
        ? (isAr
            ? 'يتم اختيار طريقة حساب أوقات الصلاة تلقائيا حسب موقعك/منطقتك الزمنية.'
            : 'Prayer time calculation method is chosen automatically based on your location/timezone.')
        : l10n.calcDescription;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.calcTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              ),
            ),
          ),
          ...calculationMethodsList.map((method) {
            final name = isAr ? method.nameAr : method.nameEn;
            final isSelected = selectedId == method.id;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: isSelected
                    ? Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary, size: 24)
                    : null,
                onTap: () async {
                  await ref.read(calculationMethodIdProvider.notifier).setCalculationMethodId(method.id);
                  ref.invalidate(prayerTimesForTodayProvider);
                  ref.invalidate(prayerTimesTomorrowProvider);
                  ref.invalidate(currentAndNextPrayerProvider);
                  ref.invalidate(notificationScheduleProvider);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
