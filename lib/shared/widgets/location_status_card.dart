import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../providers/location_provider.dart';

class LocationStatusCard extends ConsumerWidget {
  const LocationStatusCard({super.key, this.onLocationRefreshed});

  /// Called after location is refreshed (e.g. to invalidate prayer/notification providers).
  final VoidCallback? onLocationRefreshed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locationAsync = ref.watch(locationProvider);
    final placeNameAsync = ref.watch(locationPlaceNameProvider);

    final l10n = AppLocalizations.of(context)!;
    return locationAsync.when(
      data: (location) {
        if (location == null) return _buildNoLocationCard(context, ref, theme, l10n);
        return _buildLocationCard(context, ref, theme, placeNameAsync, l10n);
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => _buildNoLocationCard(context, ref, theme, l10n),
    );
  }

  Widget _buildLocationCard(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AsyncValue<String?> placeNameAsync,
    AppLocalizations l10n,
  ) {
    final placeName = placeNameAsync.valueOrNull;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.location_on_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.locationRegion,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  placeName ?? l10n.locationResolving,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton.filled(
            onPressed: () {
              ref.invalidate(locationProvider);
              ref.invalidate(locationPlaceNameProvider);
              onLocationRefreshed?.call();
            },
            icon: const Icon(Icons.refresh_rounded, size: 22),
            tooltip: l10n.locationRefresh,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary.withValues(alpha: 0.2),
              foregroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoLocationCard(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.location_off_rounded,
                  color: theme.colorScheme.error,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.locationUnavailable,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.locationEnableMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () {
                  ref.invalidate(locationProvider);
                  ref.invalidate(locationPlaceNameProvider);
                  onLocationRefreshed?.call();
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(l10n.locationRetry),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final enabled = await Geolocator.isLocationServiceEnabled();
                  if (!enabled) {
                    await Geolocator.openLocationSettings();
                  } else {
                    await openAppSettings();
                  }
                },
                icon: const Icon(Icons.settings_rounded, size: 18),
                label: Text(l10n.locationSettings),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
