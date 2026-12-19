import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_id.dart';
import 'app_localizations_tr.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('id'),
    Locale('tr'),
    Locale('ur'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Munadi'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navQibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get navQibla;

  /// No description provided for @navQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get navQuran;

  /// No description provided for @navTasbeeh.
  ///
  /// In en, this message translates to:
  /// **'Tasbeeh'**
  String get navTasbeeh;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @homeAdhkarCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Adhkar'**
  String get homeAdhkarCardTitle;

  /// No description provided for @homeAdhkarCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Morning, evening, after prayer, sleep & more'**
  String get homeAdhkarCardSubtitle;

  /// No description provided for @homeError.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String homeError(Object message);

  /// No description provided for @locationRegion.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationRegion;

  /// No description provided for @locationResolving.
  ///
  /// In en, this message translates to:
  /// **'Getting location...'**
  String get locationResolving;

  /// No description provided for @locationRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh location'**
  String get locationRefresh;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable'**
  String get locationUnavailable;

  /// No description provided for @locationEnableMessage.
  ///
  /// In en, this message translates to:
  /// **'Enable location to see prayer times for your area.'**
  String get locationEnableMessage;

  /// No description provided for @locationRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get locationRetry;

  /// No description provided for @locationSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get locationSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get settingsSectionLocation;

  /// No description provided for @settingsSectionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsSectionNotifications;

  /// No description provided for @settingsSound.
  ///
  /// In en, this message translates to:
  /// **'Notification sound'**
  String get settingsSound;

  /// No description provided for @settingsSoundOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsSoundOn;

  /// No description provided for @settingsSoundMuted.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get settingsSoundMuted;

  /// No description provided for @settingsVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get settingsVolume;

  /// No description provided for @settingsVolumeHint.
  ///
  /// In en, this message translates to:
  /// **'Adhan & adhkar playback volume'**
  String get settingsVolumeHint;

  /// No description provided for @settingsAdhanVoice.
  ///
  /// In en, this message translates to:
  /// **'Adhan voice'**
  String get settingsAdhanVoice;

  /// No description provided for @settingsAdhanPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview adhan'**
  String get settingsAdhanPreview;

  /// No description provided for @settingsFajrAdhanVoice.
  ///
  /// In en, this message translates to:
  /// **'Fajr adhan voice'**
  String get settingsFajrAdhanVoice;

  /// No description provided for @settingsFajrAdhanSameAsDefault.
  ///
  /// In en, this message translates to:
  /// **'Same as default adhan'**
  String get settingsFajrAdhanSameAsDefault;

  /// No description provided for @settingsFajrAdhanTitle.
  ///
  /// In en, this message translates to:
  /// **'Fajr adhan voice'**
  String get settingsFajrAdhanTitle;

  /// No description provided for @settingsAdhkarReminderSoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhkar reminder sound'**
  String get settingsAdhkarReminderSoundTitle;

  /// No description provided for @settingsAdhkarReminderSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Sound played when adhkar notification appears'**
  String get settingsAdhkarReminderSoundHint;

  /// No description provided for @settingsAdhkarReminderSound.
  ///
  /// In en, this message translates to:
  /// **'Adhkar reminder sound'**
  String get settingsAdhkarReminderSound;

  /// No description provided for @settingsAdhkarScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhkar notification times'**
  String get settingsAdhkarScheduleTitle;

  /// No description provided for @settingsAdhkarScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'Set when each adhkar reminder appears'**
  String get settingsAdhkarScheduleHint;

  /// No description provided for @settingsAdhkarMorningOffset.
  ///
  /// In en, this message translates to:
  /// **'Morning: minutes after sunrise'**
  String get settingsAdhkarMorningOffset;

  /// No description provided for @settingsAdhkarAfterPrayerOffset.
  ///
  /// In en, this message translates to:
  /// **'After prayer: minutes after each prayer'**
  String get settingsAdhkarAfterPrayerOffset;

  /// No description provided for @settingsAdhkarSleepTime.
  ///
  /// In en, this message translates to:
  /// **'Sleep adhkar: time'**
  String get settingsAdhkarSleepTime;

  /// No description provided for @settingsAdhkarWakeUpOffset.
  ///
  /// In en, this message translates to:
  /// **'Wake up: minutes after Fajr'**
  String get settingsAdhkarWakeUpOffset;

  /// No description provided for @settingsAdhkarCustomReminder.
  ///
  /// In en, this message translates to:
  /// **'Custom reminder time'**
  String get settingsAdhkarCustomReminder;

  /// No description provided for @settingsAdhkarCustomReminderHint.
  ///
  /// In en, this message translates to:
  /// **'Daily adhkar reminder at a set time'**
  String get settingsAdhkarCustomReminderHint;

  /// No description provided for @settingsAdhkarCustomReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder at'**
  String get settingsAdhkarCustomReminderTime;

  /// No description provided for @settingsPrayerNotifications.
  ///
  /// In en, this message translates to:
  /// **'Adhan & adhkar notifications'**
  String get settingsPrayerNotifications;

  /// No description provided for @settingsAdhanNotifications.
  ///
  /// In en, this message translates to:
  /// **'Adhan notifications'**
  String get settingsAdhanNotifications;

  /// No description provided for @settingsAdhkarNotifications.
  ///
  /// In en, this message translates to:
  /// **'Adhkar notifications'**
  String get settingsAdhkarNotifications;

  /// No description provided for @settingsOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsOn;

  /// No description provided for @settingsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsOff;

  /// No description provided for @settingsOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'App settings (phone)'**
  String get settingsOpenAppSettings;

  /// No description provided for @settingsOpenAppSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'On Samsung and similar devices: open app settings → Battery → set to Unrestricted so adhan notifications work reliably.'**
  String get settingsOpenAppSettingsHint;

  /// No description provided for @settingsTestNotification.
  ///
  /// In en, this message translates to:
  /// **'Test notification'**
  String get settingsTestNotification;

  /// No description provided for @settingsTestNotificationHint.
  ///
  /// In en, this message translates to:
  /// **'Show a test notification now to verify notifications work'**
  String get settingsTestNotificationHint;

  /// No description provided for @settingsTestNotificationSent.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent'**
  String get settingsTestNotificationSent;

  /// No description provided for @settingsRescheduleAdhanNow.
  ///
  /// In en, this message translates to:
  /// **'Reschedule adhan now'**
  String get settingsRescheduleAdhanNow;

  /// No description provided for @settingsRescheduleAdhanNowHint.
  ///
  /// In en, this message translates to:
  /// **'Refresh now. Adhan is also rescheduled automatically every 2 hours and after restart.'**
  String get settingsRescheduleAdhanNowHint;

  /// No description provided for @settingsRescheduleAdhanDone.
  ///
  /// In en, this message translates to:
  /// **'Reschedule complete'**
  String get settingsRescheduleAdhanDone;

  /// No description provided for @settingsSectionPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get settingsSectionPrayer;

  /// No description provided for @settingsCalculationMethod.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get settingsCalculationMethod;

  /// No description provided for @settingsCalculationMethodSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get settingsCalculationMethodSubtitle;

  /// No description provided for @settingsSectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsSectionGeneral;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsLocaleAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get settingsLocaleAr;

  /// No description provided for @settingsLocaleEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLocaleEn;

  /// No description provided for @settingsLocaleSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLocaleSystem;

  /// No description provided for @settingsTimeFormat.
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get settingsTimeFormat;

  /// No description provided for @settingsTimeFormat12.
  ///
  /// In en, this message translates to:
  /// **'12-hour (AM/PM)'**
  String get settingsTimeFormat12;

  /// No description provided for @settingsTimeFormat24.
  ///
  /// In en, this message translates to:
  /// **'24-hour'**
  String get settingsTimeFormat24;

  /// No description provided for @calcTitle.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get calcTitle;

  /// No description provided for @calcMethodName.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get calcMethodName;

  /// No description provided for @calcMethodNameAr.
  ///
  /// In en, this message translates to:
  /// **'Islamic World League'**
  String get calcMethodNameAr;

  /// No description provided for @calcDescription.
  ///
  /// In en, this message translates to:
  /// **'The app currently uses the Muslim World League calculation method for prayer times. More methods may be added in a future update.'**
  String get calcDescription;

  /// No description provided for @localeTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get localeTitle;

  /// No description provided for @localeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get localeSystem;

  /// No description provided for @localeAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get localeAr;

  /// No description provided for @localeEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get localeEn;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @muezzinTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan voice'**
  String get muezzinTitle;

  /// No description provided for @muezzinPreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the play icon to preview the adhan'**
  String get muezzinPreviewHint;

  /// No description provided for @muezzinPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview adhan'**
  String get muezzinPreview;

  /// No description provided for @qiblaTitle.
  ///
  /// In en, this message translates to:
  /// **'Qibla direction'**
  String get qiblaTitle;

  /// No description provided for @qiblaEnableLocation.
  ///
  /// In en, this message translates to:
  /// **'Enable location to get Qibla direction'**
  String get qiblaEnableLocation;

  /// No description provided for @qiblaCompassUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Compass unavailable'**
  String get qiblaCompassUnavailable;

  /// No description provided for @qiblaError.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String qiblaError(Object message);

  /// No description provided for @qiblaLocationError.
  ///
  /// In en, this message translates to:
  /// **'Location error: {message}'**
  String qiblaLocationError(Object message);

  /// No description provided for @qiblaDegreesFromNorth.
  ///
  /// In en, this message translates to:
  /// **'{degrees}° from North'**
  String qiblaDegreesFromNorth(Object degrees);

  /// No description provided for @qiblaHint.
  ///
  /// In en, this message translates to:
  /// **'Point the red needle toward the Kaaba'**
  String get qiblaHint;

  /// No description provided for @quranIndex.
  ///
  /// In en, this message translates to:
  /// **'Quran index'**
  String get quranIndex;

  /// No description provided for @quranBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get quranBookmark;

  /// No description provided for @quranTitle.
  ///
  /// In en, this message translates to:
  /// **'The Holy Quran'**
  String get quranTitle;

  /// No description provided for @quranSurahsCount.
  ///
  /// In en, this message translates to:
  /// **'114 Surahs'**
  String get quranSurahsCount;

  /// No description provided for @quranVerse.
  ///
  /// In en, this message translates to:
  /// **'verses'**
  String get quranVerse;

  /// No description provided for @quranPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String quranPageOf(Object current, Object total);

  /// No description provided for @quranTafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get quranTafsir;

  /// No description provided for @quranSelectVerse.
  ///
  /// In en, this message translates to:
  /// **'Select verse'**
  String get quranSelectVerse;

  /// No description provided for @quranTafsirLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading tafsir...'**
  String get quranTafsirLoading;

  /// No description provided for @quranTafsirError.
  ///
  /// In en, this message translates to:
  /// **'Could not load tafsir'**
  String get quranTafsirError;

  /// No description provided for @quranTajweedColors.
  ///
  /// In en, this message translates to:
  /// **'Tajweed colors'**
  String get quranTajweedColors;

  /// No description provided for @quranReadingCheck.
  ///
  /// In en, this message translates to:
  /// **'Check my reading'**
  String get quranReadingCheck;

  /// No description provided for @quranReadingCheckHint.
  ///
  /// In en, this message translates to:
  /// **'Read the verses then tap to record. We\'ll compare your reading and show errors.'**
  String get quranReadingCheckHint;

  /// No description provided for @quranReadingCheckStart.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get quranReadingCheckStart;

  /// No description provided for @quranReadingCheckStop.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get quranReadingCheckStop;

  /// No description provided for @quranReadingCheckListening.
  ///
  /// In en, this message translates to:
  /// **'Listening... read now'**
  String get quranReadingCheckListening;

  /// No description provided for @quranReadingCheckSuccess.
  ///
  /// In en, this message translates to:
  /// **'Well done! Your reading is correct.'**
  String get quranReadingCheckSuccess;

  /// No description provided for @quranReadingCheckErrors.
  ///
  /// In en, this message translates to:
  /// **'Reading errors detected'**
  String get quranReadingCheckErrors;

  /// No description provided for @quranReadingCheckErrorMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get quranReadingCheckErrorMissing;

  /// No description provided for @quranReadingCheckErrorWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get quranReadingCheckErrorWrong;

  /// No description provided for @quranReadingCheckErrorExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra'**
  String get quranReadingCheckErrorExtra;

  /// No description provided for @quranReadingCheckNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech recognized. Check microphone and try again.'**
  String get quranReadingCheckNoSpeech;

  /// No description provided for @tasbeehTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasbeeh'**
  String get tasbeehTitle;

  /// No description provided for @tasbeehReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get tasbeehReset;

  /// No description provided for @tasbeehRounds.
  ///
  /// In en, this message translates to:
  /// **'{count} rounds'**
  String tasbeehRounds(Object count);

  /// No description provided for @tasbeehTapToCount.
  ///
  /// In en, this message translates to:
  /// **'Tap the bead to count'**
  String get tasbeehTapToCount;

  /// No description provided for @adhkarTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get adhkarTitle;

  /// No description provided for @adhkarLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get adhkarLoading;

  /// No description provided for @adhkarError.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String adhkarError(Object message);

  /// No description provided for @adhkarEmpty.
  ///
  /// In en, this message translates to:
  /// **'No adhkar loaded'**
  String get adhkarEmpty;

  /// No description provided for @adhkarTapToCount.
  ///
  /// In en, this message translates to:
  /// **'Tap to count'**
  String get adhkarTapToCount;

  /// No description provided for @nextPrayerLabel.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextPrayerLabel;

  /// No description provided for @prayerTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTimesTitle;

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @countdownHours.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get countdownHours;

  /// No description provided for @countdownMinutes.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get countdownMinutes;

  /// No description provided for @countdownSeconds.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get countdownSeconds;

  /// No description provided for @dhikrDone.
  ///
  /// In en, this message translates to:
  /// **'Done ✓'**
  String get dhikrDone;

  /// No description provided for @dhikrRemaining.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String dhikrRemaining(Object current, Object total);

  /// No description provided for @settingsSectionApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsSectionApp;

  /// No description provided for @settingsShareApp.
  ///
  /// In en, this message translates to:
  /// **'Share app'**
  String get settingsShareApp;

  /// No description provided for @settingsShareCopiedFallback.
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard. You can paste it to share.'**
  String get settingsShareCopiedFallback;

  /// No description provided for @settingsRateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate app'**
  String get settingsRateApp;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(Object version);

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Prayer times, Qibla direction, Quran, Adhkar & Tasbeeh. Your Islamic companion.'**
  String get aboutDescription;

  /// No description provided for @settingsPreAdhan.
  ///
  /// In en, this message translates to:
  /// **'Alert before adhan'**
  String get settingsPreAdhan;

  /// No description provided for @settingsPreAdhanMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before'**
  String settingsPreAdhanMinutes(int minutes);

  /// No description provided for @settingsKahfReminder.
  ///
  /// In en, this message translates to:
  /// **'Friday Surah Al-Kahf reminder'**
  String get settingsKahfReminder;

  /// No description provided for @settingsKahfReminderHint.
  ///
  /// In en, this message translates to:
  /// **'Every Friday at 9:00 AM'**
  String get settingsKahfReminderHint;

  /// No description provided for @aboutSoundCreditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan recording credits'**
  String get aboutSoundCreditsTitle;

  /// No description provided for @aboutSoundCredits.
  ///
  /// In en, this message translates to:
  /// **'Sabah Fakhri adhan: public domain (Wikimedia Commons).\nAaqib Azeez adhan: uploaded by Atcovi, CC BY-SA 4.0 (Wikimedia Commons).'**
  String get aboutSoundCredits;

  /// No description provided for @rateDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Enjoying Munadi?'**
  String get rateDialogTitle;

  /// No description provided for @rateDialogBody.
  ///
  /// In en, this message translates to:
  /// **'A 5-star rating on Google Play helps others find the app. Thank you!'**
  String get rateDialogBody;

  /// No description provided for @rateDialogRate.
  ///
  /// In en, this message translates to:
  /// **'Rate now'**
  String get rateDialogRate;

  /// No description provided for @rateDialogLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get rateDialogLater;

  /// No description provided for @homeShareTooltip.
  ///
  /// In en, this message translates to:
  /// **'Share the app'**
  String get homeShareTooltip;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'id', 'tr', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
    case 'tr':
      return AppLocalizationsTr();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
