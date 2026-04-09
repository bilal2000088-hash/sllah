import 'package:flutter/material.dart';
import '../../../../shared/widgets/shimmer_loading.dart';

/// هيكل تحميل لشاشة اتجاه القبلة — شريط الزاوية، البوصلة، وبطاقة التلميح.
class QiblaLoadingSkeleton extends StatelessWidget {
  const QiblaLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = theme.colorScheme.surfaceContainerHighest;

    return ShimmerLoading(
      duration: const Duration(milliseconds: 1600),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            _buildChipSkeleton(fill),
            const SizedBox(height: 28),
            _buildCompassSkeleton(theme, fill),
            const SizedBox(height: 28),
            _buildHintCardSkeleton(theme, fill),
          ],
        ),
      ),
    );
  }

  Widget _buildChipSkeleton(Color fill) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 100,
            height: 18,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompassSkeleton(ThemeData theme, Color fill) {
    const size = 320.0;
    const centerSize = 88.0;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.15),
          width: 2,
        ),
      ),
      child: Container(
        width: centerSize,
        height: centerSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildHintCardSkeleton(ThemeData theme, Color fill) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 160,
            height: 16,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}
