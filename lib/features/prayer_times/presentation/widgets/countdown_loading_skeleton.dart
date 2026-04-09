import 'package:flutter/material.dart';
import '../../../../shared/widgets/shimmer_loading.dart';

/// هيكل تحميل لعرض عدّاد الصلاة القادمة — يُستخدم في الصفحة الرئيسية وعدّاد الصلاة.
class CountdownLoadingSkeleton extends StatelessWidget {
  const CountdownLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fill = theme.colorScheme.surfaceContainerHighest;

    return ShimmerLoading(
      duration: const Duration(milliseconds: 1600),
      child: Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: isDark ? 0.12 : 0.06),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _box(fill, 100, 20),
                const Spacer(),
                _box(fill, 70, 20),
              ],
            ),
            const SizedBox(height: 22),
            _box(fill, 140, 28),
            const SizedBox(height: 12),
            _box(fill, 100, 18),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _box(fill, 52, 36),
                _box(fill, 52, 36),
                _box(fill, 52, 36),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _box(Color fill, double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
