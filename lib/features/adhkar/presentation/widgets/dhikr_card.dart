import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/dhikr.dart';
import '../providers/adhkar_provider.dart';

class DhikrCard extends ConsumerStatefulWidget {
  const DhikrCard({
    super.key,
    required this.dhikr,
    this.initialRemaining,
  });

  final Dhikr dhikr;
  final int? initialRemaining;

  @override
  ConsumerState<DhikrCard> createState() => _DhikrCardState();
}

class _DhikrCardState extends ConsumerState<DhikrCard> {
  late int _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.initialRemaining ?? widget.dhikr.repeatCount;
  }

  @override
  void didUpdateWidget(DhikrCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dhikr.id != widget.dhikr.id ||
        oldWidget.initialRemaining != widget.initialRemaining) {
      _remaining = widget.initialRemaining ?? widget.dhikr.repeatCount;
    }
  }

  void _onTap() {
    if (_remaining <= 0) return;
    setState(() => _remaining--);
    ref.read(adhkarRepositoryProvider).saveRemainingCount(widget.dhikr.id, _remaining);
    ref.invalidate(adhkarProgressMapProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isComplete = _remaining <= 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isComplete
                  ? theme.colorScheme.primary.withValues(alpha: 0.4)
                  : theme.colorScheme.outline.withValues(alpha: 0.15),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.dhikr.arabic,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  height: 1.6,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (widget.dhikr.translation != null) ...[
                const SizedBox(height: 10),
                Text(
                  widget.dhikr.translation!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: isComplete
                          ? AppColors.primary.withValues(alpha: 0.15)
                          : AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isComplete)
                          Icon(
                            Icons.touch_app_rounded,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                        if (!isComplete) const SizedBox(width: 8),
                        Text(
                          isComplete ? l10n.dhikrDone : l10n.dhikrRemaining(_remaining, widget.dhikr.repeatCount),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isComplete
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!isComplete) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.adhkarTapToCount,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
