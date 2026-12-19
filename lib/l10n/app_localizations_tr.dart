// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Munadi';

  @override
  String get navHome => 'Ana sayfa';

  @override
  String get navQibla => 'Kıble';

  @override
  String get navQuran => 'Kur’an';

  @override
  String get navTasbeeh => 'Tesbih';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get homeAdhkarCardTitle => 'Günlük zikirler';

  @override
  String get homeAdhkarCardSubtitle =>
      'Sabah, akşam, namaz sonrası, uyku ve dahası';

  @override
  String homeError(Object message) {
    return 'Hata: $message';
  }

  @override
  String get locationRegion => 'Konum';

  @override
  String get locationResolving => 'Konum alınıyor...';

  @override
  String get locationRefresh => 'Konumu yenile';

  @override
  String get locationUnavailable => 'Konum kullanılamıyor';

  @override
  String get locationEnableMessage =>
      'Bölgenizin namaz vakitleri için konumu açın.';

  @override
  String get locationRetry => 'Tekrar dene';

  @override
  String get locationSettings => 'Ayarlar';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsSectionLocation => 'Konum';

  @override
  String get settingsSectionNotifications => 'Bildirimler';

  @override
  String get settingsSound => 'Bildirim sesi';

  @override
  String get settingsSoundOn => 'Açık';

  @override
  String get settingsSoundMuted => 'Sessiz';

  @override
  String get settingsVolume => 'Ses düzeyi';

  @override
  String get settingsVolumeHint => 'Ezan ve zikir ses düzeyi';

  @override
  String get settingsAdhanVoice => 'Ezan sesi';

  @override
  String get settingsAdhanPreview => 'Ezanı dinle';

  @override
  String get settingsFajrAdhanVoice => 'Sabah ezanı sesi';

  @override
  String get settingsFajrAdhanSameAsDefault => 'Varsayılan ezanla aynı';

  @override
  String get settingsFajrAdhanTitle => 'Sabah ezanı sesi';

  @override
  String get settingsAdhkarReminderSoundTitle => 'Zikir hatırlatma sesi';

  @override
  String get settingsAdhkarReminderSoundHint =>
      'Zikir bildirimi geldiğinde çalan ses';

  @override
  String get settingsAdhkarReminderSound => 'Zikir hatırlatma sesi';

  @override
  String get settingsAdhkarScheduleTitle => 'Zikir bildirim saatleri';

  @override
  String get settingsAdhkarScheduleHint =>
      'Her zikir hatırlatmasının zamanını ayarlayın';

  @override
  String get settingsAdhkarMorningOffset => 'Sabah: güneşten sonra dakika';

  @override
  String get settingsAdhkarAfterPrayerOffset =>
      'Namaz sonrası: her namazdan sonra dakika';

  @override
  String get settingsAdhkarSleepTime => 'Uyku zikirleri: saat';

  @override
  String get settingsAdhkarWakeUpOffset => 'Uyanış: fecirden sonra dakika';

  @override
  String get settingsAdhkarCustomReminder => 'Özel hatırlatma saati';

  @override
  String get settingsAdhkarCustomReminderHint =>
      'Belirli saatte günlük zikir hatırlatması';

  @override
  String get settingsAdhkarCustomReminderTime => 'Hatırlatma saati';

  @override
  String get settingsPrayerNotifications => 'Ezan ve zikir bildirimleri';

  @override
  String get settingsAdhanNotifications => 'Ezan bildirimleri';

  @override
  String get settingsAdhkarNotifications => 'Zikir bildirimleri';

  @override
  String get settingsOn => 'Açık';

  @override
  String get settingsOff => 'Kapalı';

  @override
  String get settingsOpenAppSettings => 'Uygulama ayarları (telefon)';

  @override
  String get settingsOpenAppSettingsHint =>
      'Samsung ve benzeri cihazlarda: uygulama ayarları → Pil → Kısıtlanmamış seçin; ezan bildirimleri güvenilir çalışır.';

  @override
  String get settingsTestNotification => 'Bildirimi dene';

  @override
  String get settingsTestNotificationHint =>
      'Bildirimlerin çalıştığını görmek için şimdi dene';

  @override
  String get settingsTestNotificationSent => 'Deneme bildirimi gönderildi';

  @override
  String get settingsRescheduleAdhanNow => 'Ezanı şimdi yeniden planla';

  @override
  String get settingsRescheduleAdhanNowHint =>
      'Şimdi yenile. Ezan her 2 saatte bir ve yeniden başlatınca otomatik planlanır.';

  @override
  String get settingsRescheduleAdhanDone => 'Yeniden planlandı';

  @override
  String get settingsSectionPrayer => 'Namaz';

  @override
  String get settingsCalculationMethod => 'Hesaplama yöntemi';

  @override
  String get settingsCalculationMethodSubtitle => 'Dünya İslam Birliği';

  @override
  String get settingsSectionGeneral => 'Genel';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsAppearance => 'Görünüm';

  @override
  String get settingsThemeDark => 'Koyu';

  @override
  String get settingsThemeLight => 'Açık';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsLocaleAr => 'العربية';

  @override
  String get settingsLocaleEn => 'English';

  @override
  String get settingsLocaleSystem => 'Sistem';

  @override
  String get settingsTimeFormat => 'Saat biçimi';

  @override
  String get settingsTimeFormat12 => '12 saat (ÖÖ/ÖS)';

  @override
  String get settingsTimeFormat24 => '24 saat';

  @override
  String get calcTitle => 'Hesaplama yöntemi';

  @override
  String get calcMethodName => 'Dünya İslam Birliği';

  @override
  String get calcMethodNameAr => 'Dünya İslam Birliği';

  @override
  String get calcDescription =>
      'Ülkenizdeki resmî kurumun kullandığı yöntemi seçin.';

  @override
  String get localeTitle => 'Dil';

  @override
  String get localeSystem => 'Sistem varsayılanı';

  @override
  String get localeAr => 'العربية';

  @override
  String get localeEn => 'English';

  @override
  String get appearanceTitle => 'Görünüm';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get muezzinTitle => 'Ezan sesi';

  @override
  String get muezzinPreviewHint =>
      'Ezanı dinlemek için oynat simgesine dokunun';

  @override
  String get muezzinPreview => 'Ezanı dinle';

  @override
  String get qiblaTitle => 'Kıble yönü';

  @override
  String get qiblaEnableLocation => 'Kıble yönü için konumu açın';

  @override
  String get qiblaCompassUnavailable => 'Pusula kullanılamıyor';

  @override
  String qiblaError(Object message) {
    return 'Hata: $message';
  }

  @override
  String qiblaLocationError(Object message) {
    return 'Konum hatası: $message';
  }

  @override
  String qiblaDegreesFromNorth(Object degrees) {
    return 'Kuzeyden $degrees°';
  }

  @override
  String get qiblaHint => 'Kırmızı ibreyi Kâbe’ye doğrultun';

  @override
  String get quranIndex => 'Kur’an fihristi';

  @override
  String get quranBookmark => 'Yer imleri';

  @override
  String get quranTitle => 'Kur’an-ı Kerim';

  @override
  String get quranSurahsCount => '114 sure';

  @override
  String get quranVerse => 'ayet';

  @override
  String quranPageOf(Object current, Object total) {
    return 'Sayfa $current / $total';
  }

  @override
  String get quranTafsir => 'Tefsir';

  @override
  String get quranSelectVerse => 'Ayet seç';

  @override
  String get quranTafsirLoading => 'Tefsir yükleniyor...';

  @override
  String get quranTafsirError => 'Tefsir yüklenemedi';

  @override
  String get quranTajweedColors => 'Tecvid renkleri';

  @override
  String get quranReadingCheck => 'Okuyuşumu kontrol et';

  @override
  String get quranReadingCheckHint =>
      'Ayetleri okuyup kayda dokunun. Okuyuşunuz karşılaştırılır ve hatalar gösterilir.';

  @override
  String get quranReadingCheckStart => 'Kaydı başlat';

  @override
  String get quranReadingCheckStop => 'Kaydı durdur';

  @override
  String get quranReadingCheckListening => 'Dinleniyor... şimdi okuyun';

  @override
  String get quranReadingCheckSuccess => 'Aferin! Okuyuşunuz doğru.';

  @override
  String get quranReadingCheckErrors => 'Okuma hataları bulundu';

  @override
  String get quranReadingCheckErrorMissing => 'Eksik';

  @override
  String get quranReadingCheckErrorWrong => 'Yanlış';

  @override
  String get quranReadingCheckErrorExtra => 'Fazla';

  @override
  String get quranReadingCheckNoSpeech =>
      'Ses algılanmadı. Mikrofonu kontrol edip tekrar deneyin.';

  @override
  String get tasbeehTitle => 'Tesbih';

  @override
  String get tasbeehReset => 'Sıfırla';

  @override
  String tasbeehRounds(Object count) {
    return '$count tur';
  }

  @override
  String get tasbeehTapToCount => 'Saymak için taneye dokunun';

  @override
  String get adhkarTitle => 'Zikirler';

  @override
  String get adhkarLoading => 'Yükleniyor...';

  @override
  String adhkarError(Object message) {
    return 'Hata: $message';
  }

  @override
  String get adhkarEmpty => 'Zikir yok';

  @override
  String get adhkarTapToCount => 'Saymak için dokunun';

  @override
  String get nextPrayerLabel => 'Sıradaki';

  @override
  String get prayerTimesTitle => 'Namaz vakitleri';

  @override
  String get prayerFajr => 'Sabah';

  @override
  String get prayerDhuhr => 'Öğle';

  @override
  String get prayerAsr => 'İkindi';

  @override
  String get prayerMaghrib => 'Akşam';

  @override
  String get prayerIsha => 'Yatsı';

  @override
  String get countdownHours => 'sa';

  @override
  String get countdownMinutes => 'dk';

  @override
  String get countdownSeconds => 'sn';

  @override
  String get dhikrDone => 'Tamam ✓';

  @override
  String dhikrRemaining(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String get settingsSectionApp => 'Uygulama';

  @override
  String get settingsShareApp => 'Uygulamayı paylaş';

  @override
  String get settingsShareCopiedFallback =>
      'Bağlantı kopyalandı. Yapıştırarak paylaşabilirsiniz.';

  @override
  String get settingsRateApp => 'Uygulamayı değerlendir';

  @override
  String get settingsAbout => 'Hakkında';

  @override
  String get aboutTitle => 'Hakkında';

  @override
  String aboutVersion(Object version) {
    return 'Sürüm $version';
  }

  @override
  String get aboutDescription =>
      'Namaz vakitleri, kıble, Kur’an, zikir ve tesbih. İbadet yol arkadaşınız.';

  @override
  String get settingsPreAdhan => 'Ezandan önce uyarı';

  @override
  String settingsPreAdhanMinutes(int minutes) {
    return '$minutes dk önce';
  }

  @override
  String get settingsKahfReminder => 'Cuma günü Kehf suresi hatırlatması';

  @override
  String get settingsKahfReminderHint => 'Her cuma saat 09.00';

  @override
  String get aboutSoundCreditsTitle => 'Ezan kayıtları';

  @override
  String get aboutSoundCredits =>
      'Sabah Fakhri adhan: public domain (Wikimedia Commons).\nAaqib Azeez adhan: uploaded by Atcovi, CC BY-SA 4.0 (Wikimedia Commons).';

  @override
  String get rateDialogTitle => 'Munadi’yi beğendiniz mi?';

  @override
  String get rateDialogBody =>
      'Google Play’de 5 yıldız, başkalarının uygulamayı bulmasına yardımcı olur. Teşekkürler!';

  @override
  String get rateDialogRate => 'Şimdi değerlendir';

  @override
  String get rateDialogLater => 'Daha sonra';

  @override
  String get homeShareTooltip => 'Uygulamayı paylaş';
}
