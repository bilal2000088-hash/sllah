// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Munadi';

  @override
  String get navHome => 'Home';

  @override
  String get navQibla => 'Qibla';

  @override
  String get navQuran => 'Quran';

  @override
  String get navTasbeeh => 'Tasbeeh';

  @override
  String get navSettings => 'Settings';

  @override
  String get homeAdhkarCardTitle => 'Daily Adhkar';

  @override
  String get homeAdhkarCardSubtitle =>
      'Morning, evening, after prayer, sleep & more';

  @override
  String homeError(Object message) {
    return 'Error: $message';
  }

  @override
  String get locationRegion => 'Location';

  @override
  String get locationResolving => 'Getting location...';

  @override
  String get locationRefresh => 'Refresh location';

  @override
  String get locationUnavailable => 'Location unavailable';

  @override
  String get locationEnableMessage =>
      'Enable location to see prayer times for your area.';

  @override
  String get locationRetry => 'Retry';

  @override
  String get locationSettings => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionLocation => 'Location';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSound => 'Notification sound';

  @override
  String get settingsSoundOn => 'On';

  @override
  String get settingsSoundMuted => 'Muted';

  @override
  String get settingsVolume => 'Volume';

  @override
  String get settingsVolumeHint => 'Adhan & adhkar playback volume';

  @override
  String get settingsAdhanVoice => 'Adhan voice';

  @override
  String get settingsAdhanPreview => 'Preview adhan';

  @override
  String get settingsFajrAdhanVoice => 'Fajr adhan voice';

  @override
  String get settingsFajrAdhanSameAsDefault => 'Same as default adhan';

  @override
  String get settingsFajrAdhanTitle => 'Fajr adhan voice';

  @override
  String get settingsAdhkarReminderSoundTitle => 'Adhkar reminder sound';

  @override
  String get settingsAdhkarReminderSoundHint =>
      'Sound played when adhkar notification appears';

  @override
  String get settingsAdhkarReminderSound => 'Adhkar reminder sound';

  @override
  String get settingsAdhkarScheduleTitle => 'Adhkar notification times';

  @override
  String get settingsAdhkarScheduleHint =>
      'Set when each adhkar reminder appears';

  @override
  String get settingsAdhkarMorningOffset => 'Morning: minutes after sunrise';

  @override
  String get settingsAdhkarAfterPrayerOffset =>
      'After prayer: minutes after each prayer';

  @override
  String get settingsAdhkarSleepTime => 'Sleep adhkar: time';

  @override
  String get settingsAdhkarWakeUpOffset => 'Wake up: minutes after Fajr';

  @override
  String get settingsAdhkarCustomReminder => 'Custom reminder time';

  @override
  String get settingsAdhkarCustomReminderHint =>
      'Daily adhkar reminder at a set time';

  @override
  String get settingsAdhkarCustomReminderTime => 'Reminder at';

  @override
  String get settingsPrayerNotifications => 'Adhan & adhkar notifications';

  @override
  String get settingsAdhanNotifications => 'Adhan notifications';

  @override
  String get settingsAdhkarNotifications => 'Adhkar notifications';

  @override
  String get settingsOn => 'On';

  @override
  String get settingsOff => 'Off';

  @override
  String get settingsOpenAppSettings => 'App settings (phone)';

  @override
  String get settingsOpenAppSettingsHint =>
      'On Samsung and similar devices: open app settings → Battery → set to Unrestricted so adhan notifications work reliably.';

  @override
  String get settingsTestNotification => 'Test notification';

  @override
  String get settingsTestNotificationHint =>
      'Show a test notification now to verify notifications work';

  @override
  String get settingsTestNotificationSent => 'Test notification sent';

  @override
  String get settingsRescheduleAdhanNow => 'Reschedule adhan now';

  @override
  String get settingsRescheduleAdhanNowHint =>
      'Refresh now. Adhan is also rescheduled automatically every 2 hours and after restart.';

  @override
  String get settingsRescheduleAdhanDone => 'Reschedule complete';

  @override
  String get settingsSectionPrayer => 'Prayer';

  @override
  String get settingsCalculationMethod => 'Calculation method';

  @override
  String get settingsCalculationMethodSubtitle => 'Muslim World League';

  @override
  String get settingsSectionGeneral => 'General';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsLocaleAr => 'Arabic';

  @override
  String get settingsLocaleEn => 'English';

  @override
  String get settingsLocaleSystem => 'System';

  @override
  String get settingsTimeFormat => 'Time format';

  @override
  String get settingsTimeFormat12 => '12-hour (AM/PM)';

  @override
  String get settingsTimeFormat24 => '24-hour';

  @override
  String get calcTitle => 'Calculation method';

  @override
  String get calcMethodName => 'Muslim World League';

  @override
  String get calcMethodNameAr => 'Islamic World League';

  @override
  String get calcDescription =>
      'The app currently uses the Muslim World League calculation method for prayer times. More methods may be added in a future update.';

  @override
  String get localeTitle => 'Language';

  @override
  String get localeSystem => 'System default';

  @override
  String get localeAr => 'Arabic';

  @override
  String get localeEn => 'English';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get muezzinTitle => 'Adhan voice';

  @override
  String get muezzinPreviewHint => 'Tap the play icon to preview the adhan';

  @override
  String get muezzinPreview => 'Preview adhan';

  @override
  String get qiblaTitle => 'Qibla direction';

  @override
  String get qiblaEnableLocation => 'Enable location to get Qibla direction';

  @override
  String get qiblaCompassUnavailable => 'Compass unavailable';

  @override
  String qiblaError(Object message) {
    return 'Error: $message';
  }

  @override
  String qiblaLocationError(Object message) {
    return 'Location error: $message';
  }

  @override
  String qiblaDegreesFromNorth(Object degrees) {
    return '$degrees° from North';
  }

  @override
  String get qiblaHint => 'Point the red needle toward the Kaaba';

  @override
  String get quranIndex => 'Quran index';

  @override
  String get quranBookmark => 'Bookmarks';

  @override
  String get quranTitle => 'The Holy Quran';

  @override
  String get quranSurahsCount => '114 Surahs';

  @override
  String get quranVerse => 'verses';

  @override
  String quranPageOf(Object current, Object total) {
    return 'Page $current of $total';
  }

  @override
  String get quranTafsir => 'Tafsir';

  @override
  String get quranSelectVerse => 'Select verse';

  @override
  String get quranTafsirLoading => 'Loading tafsir...';

  @override
  String get quranTafsirError => 'Could not load tafsir';

  @override
  String get quranTajweedColors => 'Tajweed colors';

  @override
  String get quranReadingCheck => 'Check my reading';

  @override
  String get quranReadingCheckHint =>
      'Read the verses then tap to record. We\'ll compare your reading and show errors.';

  @override
  String get quranReadingCheckStart => 'Start recording';

  @override
  String get quranReadingCheckStop => 'Stop recording';

  @override
  String get quranReadingCheckListening => 'Listening... read now';

  @override
  String get quranReadingCheckSuccess => 'Well done! Your reading is correct.';

  @override
  String get quranReadingCheckErrors => 'Reading errors detected';

  @override
  String get quranReadingCheckErrorMissing => 'Missing';

  @override
  String get quranReadingCheckErrorWrong => 'Wrong';

  @override
  String get quranReadingCheckErrorExtra => 'Extra';

  @override
  String get quranReadingCheckNoSpeech =>
      'No speech recognized. Check microphone and try again.';

  @override
  String get tasbeehTitle => 'Tasbeeh';

  @override
  String get tasbeehReset => 'Reset';

  @override
  String tasbeehRounds(Object count) {
    return '$count rounds';
  }

  @override
  String get tasbeehTapToCount => 'Tap the bead to count';

  @override
  String get adhkarTitle => 'Adhkar';

  @override
  String get adhkarLoading => 'Loading...';

  @override
  String adhkarError(Object message) {
    return 'Error: $message';
  }

  @override
  String get adhkarEmpty => 'No adhkar loaded';

  @override
  String get adhkarTapToCount => 'Tap to count';

  @override
  String get nextPrayerLabel => 'Next';

  @override
  String get prayerTimesTitle => 'Prayer times';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get countdownHours => 'h';

  @override
  String get countdownMinutes => 'm';

  @override
  String get countdownSeconds => 's';

  @override
  String get dhikrDone => 'Done ✓';

  @override
  String dhikrRemaining(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String get settingsSectionApp => 'App';

  @override
  String get settingsShareApp => 'Share app';

  @override
  String get settingsShareCopiedFallback =>
      'Link copied to clipboard. You can paste it to share.';

  @override
  String get settingsRateApp => 'Rate app';

  @override
  String get settingsAbout => 'About';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get aboutDescription =>
      'Prayer times, Qibla direction, Quran, Adhkar & Tasbeeh. Your Islamic companion.';

  @override
  String get settingsPreAdhan => 'Alert before adhan';

  @override
  String settingsPreAdhanMinutes(int minutes) {
    return '$minutes min before';
  }

  @override
  String get settingsKahfReminder => 'Friday Surah Al-Kahf reminder';

  @override
  String get settingsKahfReminderHint => 'Every Friday at 9:00 AM';

  @override
  String get aboutSoundCreditsTitle => 'Adhan recording credits';

  @override
  String get aboutSoundCredits =>
      'Sabah Fakhri adhan: public domain (Wikimedia Commons).\nAaqib Azeez adhan: uploaded by Atcovi, CC BY-SA 4.0 (Wikimedia Commons).';

  @override
  String get rateDialogTitle => 'Enjoying Munadi?';

  @override
  String get rateDialogBody =>
      'A 5-star rating on Google Play helps others find the app. Thank you!';

  @override
  String get rateDialogRate => 'Rate now';

  @override
  String get rateDialogLater => 'Later';

  @override
  String get homeShareTooltip => 'Share the app';
}
