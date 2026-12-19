import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/tr_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';
import '../../../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../../data/calculation_methods_list.dart';
import '../providers/settings_provider.dart';

/// شاشة اختيار طريقة حساب أوقات الصلاة ومذهب العصر.
class CalculationMethodScreen extends ConsumerWidget {
  const CalculationMethodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final selectedId = ref.watch(calculationMethodIdProvider);
    final hanafi = ref.watch(asrHanafiProvider);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final effectiveId = ref
        .watch(effectiveCalculationMethodIdProvider)
        .valueOrNull;

    final description = selectedId == 'auto'
        ? (trText(context, 'يتم اختيار الجهة الرسمية لحساب الأوقات تلقائياً حسب دولتك.', 'The official calculation authority is chosen automatically for your country.'))
        : l10n.calcDescription;

    void refreshAll() {
      ref.invalidate(notificationScheduleProvider);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.calcTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(description, style: theme.textTheme.bodyMedium),
                      if (selectedId == 'auto' && effectiveId != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${trText(context, 'الطريقة المستخدمة الآن', 'Currently using')}: '
                          '${getCalculationMethodDisplayName(effectiveId, isAr)}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionLabel(trText(context, 'حساب وقت العصر', 'Asr calculation')),
          Card(
            child: RadioGroup<bool>(
              groupValue: hanafi,
              onChanged: (v) async {
                if (v == null) return;
                await ref.read(asrHanafiProvider.notifier).setHanafi(v);
                refreshAll();
              },
              child: Column(
                children: [
                  RadioListTile<bool>(
                    value: false,
                    title: Text(
                      trText(context, 'الجمهور (شافعي، مالكي، حنبلي)', 'Standard (Shafi, Maliki, Hanbali)'),
                    ),
                    subtitle: Text(
                      trText(context, 'ظل الشيء مثله', 'Shadow length = 1×'),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  RadioListTile<bool>(
                    value: true,
                    title: Text(trText(context, 'الحنفي', 'Hanafi')),
                    subtitle: Text(
                      trText(context, 'ظل الشيء مثليه', 'Shadow length = 2×'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _SectionLabel(trText(context, 'طريقة الحساب', 'Calculation method')),
          Card(
            child: Column(
              children: [
                for (final (i, method) in calculationMethodsList.indexed) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(
                      method.id == 'auto'
                          ? Icons.auto_awesome_rounded
                          : Icons.public_rounded,
                      color: selectedId == method.id
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    title: Text(
                      isAr ? method.nameAr : method.nameEn,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: selectedId == method.id
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    trailing: selectedId == method.id
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: scheme.primary,
                          )
                        : null,
                    onTap: () async {
                      await ref
                          .read(calculationMethodIdProvider.notifier)
                          .setCalculationMethodId(method.id);
                      refreshAll();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8, bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
