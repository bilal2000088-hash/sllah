import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/tr_text.dart';
import 'app_update_provider.dart';

/// بطاقة هادئة في الصفحة الرئيسية؛ لا تحجب المواقيت ولا توقف التطبيق.
class UpdateBanner extends ConsumerWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stage = ref.watch(appUpdateProvider);
    if (stage == UpdateStage.none) return const SizedBox.shrink();
    final notifier = ref.read(appUpdateProvider.notifier);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final (title, body) = switch (stage) {
      UpdateStage.ready => (
          trText(context, 'التحديث جاهز', 'Update ready'),
          trText(context, 'يُعاد تشغيل التطبيق لثوانٍ', 'The app restarts for a few seconds'),
        ),
      UpdateStage.downloading => (
          trText(context, 'جارٍ تنزيل التحديث', 'Downloading update'),
          trText(context, 'يمكنك متابعة استخدام التطبيق', 'You can keep using the app'),
        ),
      _ => (
          trText(context, 'إصدار جديد من مُنادٍ', 'New version of Munadi'),
          trText(context, 'ميزات وإصلاحات جديدة بانتظارك', 'New features and fixes are waiting'),
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.system_update_rounded, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                      Text(body, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (stage == UpdateStage.downloading)
              const LinearProgressIndicator()
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (stage == UpdateStage.available)
                    TextButton(
                      onPressed: notifier.later,
                      child: Text(trText(context, 'لاحقاً', 'Later')),
                    ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: stage == UpdateStage.ready ? notifier.install : notifier.start,
                    child: Text(
                      stage == UpdateStage.ready
                          ? trText(context, 'إعادة التشغيل', 'Restart')
                          : trText(context, 'تحديث', 'Update'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
