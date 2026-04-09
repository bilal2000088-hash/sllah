import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../notifications/presentation/providers/notification_schedule_provider.dart';

/// شاشة تحديد أوقات ظهور إشعارات الأذكار.
class AdhkarScheduleScreen extends ConsumerStatefulWidget {
  const AdhkarScheduleScreen({super.key});

  @override
  ConsumerState<AdhkarScheduleScreen> createState() => _AdhkarScheduleScreenState();
}

class _AdhkarScheduleScreenState extends ConsumerState<AdhkarScheduleScreen> {
  late int _morningOffset;
  late int _afterPrayerOffset;
  late int _sleepHour;
  late int _sleepMinute;
  late int _wakeUpOffset;
  late bool _customReminderEnabled;
  late int _customReminderHour;
  late int _customReminderMinute;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      final pref = ref.read(adhkarPreferenceProvider);
      _morningOffset = pref.morningOffsetMinutes;
      _afterPrayerOffset = pref.afterPrayerOffsetMinutes;
      _sleepHour = pref.sleepHour;
      _sleepMinute = pref.sleepMinute;
      _wakeUpOffset = pref.wakeUpOffsetMinutes;
      _customReminderEnabled = pref.customReminderEnabled;
      _customReminderHour = pref.customReminderHour;
      _customReminderMinute = pref.customReminderMinute;
      _loaded = true;
    }
  }

  Future<void> _save() async {
    final pref = ref.read(adhkarPreferenceProvider);
    await pref.setMorningOffsetMinutes(_morningOffset);
    await pref.setAfterPrayerOffsetMinutes(_afterPrayerOffset);
    await pref.setSleepTime(_sleepHour, _sleepMinute);
    await pref.setWakeUpOffsetMinutes(_wakeUpOffset);
    await pref.setCustomReminderEnabled(_customReminderEnabled);
    await pref.setCustomReminderTime(_customReminderHour, _customReminderMinute);
    ref.invalidate(notificationScheduleProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsAdhkarScheduleTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              l10n.settingsAdhkarScheduleHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          _buildNumberTile(
            l10n.settingsAdhkarMorningOffset,
            _morningOffset,
            0,
            120,
            (v) => setState(() => _morningOffset = v),
          ),
          _buildNumberTile(
            l10n.settingsAdhkarAfterPrayerOffset,
            _afterPrayerOffset,
            1,
            60,
            (v) => setState(() => _afterPrayerOffset = v),
          ),
          _buildTimeTile(
            l10n.settingsAdhkarSleepTime,
            _sleepHour,
            _sleepMinute,
            (v) => setState(() {
              _sleepHour = v.$1;
              _sleepMinute = v.$2;
            }),
          ),
          _buildNumberTile(
            l10n.settingsAdhkarWakeUpOffset,
            _wakeUpOffset,
            0,
            120,
            (v) => setState(() => _wakeUpOffset = v),
          ),
          _buildCustomReminderTile(l10n, theme),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FilledButton.icon(
              onPressed: () async {
                await _save();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.settingsRescheduleAdhanDone),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: Text(l10n.settingsRescheduleAdhanDone),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNumberTile(
    String label,
    int value,
    int min,
    int max,
    ValueChanged<int> onChanged,
  ) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton.filled(
                  onPressed: value > min
                      ? () => onChanged(value - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    '$value',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton.filled(
                  onPressed: value < max
                      ? () => onChanged(value + 1)
                      : null,
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomReminderTile(AppLocalizations l10n, ThemeData theme) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(
              l10n.settingsAdhkarCustomReminder,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              l10n.settingsAdhkarCustomReminderHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            value: _customReminderEnabled,
            onChanged: (v) => setState(() => _customReminderEnabled = v),
            activeColor: AppColors.primary,
          ),
          if (_customReminderEnabled)
            ListTile(
              title: Text(l10n.settingsAdhkarCustomReminderTime),
              trailing: Text(
                '${_customReminderHour.toString().padLeft(2, '0')}:${_customReminderMinute.toString().padLeft(2, '0')}',
                style: theme.textTheme.titleMedium,
              ),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: _customReminderHour, minute: _customReminderMinute),
                );
                if (picked != null) {
                  setState(() {
                    _customReminderHour = picked.hour;
                    _customReminderMinute = picked.minute;
                  });
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildTimeTile(
    String label,
    int hour,
    int minute,
    ValueChanged<(int, int)> onChanged,
  ) {
    final theme = Theme.of(context);
    final time = TimeOfDay(hour: hour, minute: minute);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          label,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Text(
          '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
          style: theme.textTheme.titleMedium,
        ),
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: time,
          );
          if (picked != null) onChanged((picked.hour, picked.minute));
        },
      ),
    );
  }
}
