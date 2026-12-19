// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Munadi';

  @override
  String get navHome => 'Beranda';

  @override
  String get navQibla => 'Kiblat';

  @override
  String get navQuran => 'Al-Qur’an';

  @override
  String get navTasbeeh => 'Tasbih';

  @override
  String get navSettings => 'Pengaturan';

  @override
  String get homeAdhkarCardTitle => 'Zikir harian';

  @override
  String get homeAdhkarCardSubtitle =>
      'Pagi, petang, setelah salat, tidur & lainnya';

  @override
  String homeError(Object message) {
    return 'Kesalahan: $message';
  }

  @override
  String get locationRegion => 'Lokasi';

  @override
  String get locationResolving => 'Mencari lokasi...';

  @override
  String get locationRefresh => 'Perbarui lokasi';

  @override
  String get locationUnavailable => 'Lokasi tidak tersedia';

  @override
  String get locationEnableMessage =>
      'Aktifkan lokasi untuk melihat waktu salat di daerah Anda.';

  @override
  String get locationRetry => 'Coba lagi';

  @override
  String get locationSettings => 'Pengaturan';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsSectionLocation => 'Lokasi';

  @override
  String get settingsSectionNotifications => 'Notifikasi';

  @override
  String get settingsSound => 'Suara notifikasi';

  @override
  String get settingsSoundOn => 'Aktif';

  @override
  String get settingsSoundMuted => 'Senyap';

  @override
  String get settingsVolume => 'Volume';

  @override
  String get settingsVolumeHint => 'Volume azan & zikir';

  @override
  String get settingsAdhanVoice => 'Suara azan';

  @override
  String get settingsAdhanPreview => 'Dengarkan azan';

  @override
  String get settingsFajrAdhanVoice => 'Suara azan Subuh';

  @override
  String get settingsFajrAdhanSameAsDefault => 'Sama dengan azan utama';

  @override
  String get settingsFajrAdhanTitle => 'Suara azan Subuh';

  @override
  String get settingsAdhkarReminderSoundTitle => 'Suara pengingat zikir';

  @override
  String get settingsAdhkarReminderSoundHint =>
      'Suara saat notifikasi zikir muncul';

  @override
  String get settingsAdhkarReminderSound => 'Suara pengingat zikir';

  @override
  String get settingsAdhkarScheduleTitle => 'Waktu notifikasi zikir';

  @override
  String get settingsAdhkarScheduleHint =>
      'Atur kapan setiap pengingat zikir muncul';

  @override
  String get settingsAdhkarMorningOffset => 'Pagi: menit setelah terbit';

  @override
  String get settingsAdhkarAfterPrayerOffset =>
      'Setelah salat: menit setelah setiap salat';

  @override
  String get settingsAdhkarSleepTime => 'Zikir tidur: waktu';

  @override
  String get settingsAdhkarWakeUpOffset => 'Bangun tidur: menit setelah Subuh';

  @override
  String get settingsAdhkarCustomReminder => 'Waktu pengingat khusus';

  @override
  String get settingsAdhkarCustomReminderHint =>
      'Pengingat zikir harian pada waktu tertentu';

  @override
  String get settingsAdhkarCustomReminderTime => 'Pengingat pukul';

  @override
  String get settingsPrayerNotifications => 'Notifikasi azan & zikir';

  @override
  String get settingsAdhanNotifications => 'Notifikasi azan';

  @override
  String get settingsAdhkarNotifications => 'Notifikasi zikir';

  @override
  String get settingsOn => 'Aktif';

  @override
  String get settingsOff => 'Mati';

  @override
  String get settingsOpenAppSettings => 'Pengaturan aplikasi (ponsel)';

  @override
  String get settingsOpenAppSettingsHint =>
      'Di Samsung dan sejenisnya: buka pengaturan aplikasi → Baterai → Tidak dibatasi agar notifikasi azan andal.';

  @override
  String get settingsTestNotification => 'Uji notifikasi';

  @override
  String get settingsTestNotificationHint =>
      'Tampilkan notifikasi uji sekarang';

  @override
  String get settingsTestNotificationSent => 'Notifikasi uji terkirim';

  @override
  String get settingsRescheduleAdhanNow => 'Jadwalkan ulang azan sekarang';

  @override
  String get settingsRescheduleAdhanNowHint =>
      'Perbarui sekarang. Azan juga dijadwalkan ulang otomatis setiap 2 jam dan setelah ponsel dinyalakan ulang.';

  @override
  String get settingsRescheduleAdhanDone => 'Penjadwalan ulang selesai';

  @override
  String get settingsSectionPrayer => 'Salat';

  @override
  String get settingsCalculationMethod => 'Metode perhitungan';

  @override
  String get settingsCalculationMethodSubtitle => 'Liga Muslim Dunia';

  @override
  String get settingsSectionGeneral => 'Umum';

  @override
  String get settingsLanguage => 'Bahasa';

  @override
  String get settingsAppearance => 'Tampilan';

  @override
  String get settingsThemeDark => 'Gelap';

  @override
  String get settingsThemeLight => 'Terang';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsLocaleAr => 'العربية';

  @override
  String get settingsLocaleEn => 'English';

  @override
  String get settingsLocaleSystem => 'Sistem';

  @override
  String get settingsTimeFormat => 'Format waktu';

  @override
  String get settingsTimeFormat12 => '12 jam (AM/PM)';

  @override
  String get settingsTimeFormat24 => '24 jam';

  @override
  String get calcTitle => 'Metode perhitungan';

  @override
  String get calcMethodName => 'Liga Muslim Dunia';

  @override
  String get calcMethodNameAr => 'Liga Muslim Dunia';

  @override
  String get calcDescription =>
      'Pilih metode yang dipakai lembaga resmi di negara Anda.';

  @override
  String get localeTitle => 'Bahasa';

  @override
  String get localeSystem => 'Ikuti sistem';

  @override
  String get localeAr => 'العربية';

  @override
  String get localeEn => 'English';

  @override
  String get appearanceTitle => 'Tampilan';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get muezzinTitle => 'Suara azan';

  @override
  String get muezzinPreviewHint => 'Ketuk ikon putar untuk mendengarkan azan';

  @override
  String get muezzinPreview => 'Dengarkan azan';

  @override
  String get qiblaTitle => 'Arah kiblat';

  @override
  String get qiblaEnableLocation => 'Aktifkan lokasi untuk arah kiblat';

  @override
  String get qiblaCompassUnavailable => 'Kompas tidak tersedia';

  @override
  String qiblaError(Object message) {
    return 'Kesalahan: $message';
  }

  @override
  String qiblaLocationError(Object message) {
    return 'Kesalahan lokasi: $message';
  }

  @override
  String qiblaDegreesFromNorth(Object degrees) {
    return '$degrees° dari utara';
  }

  @override
  String get qiblaHint => 'Arahkan jarum merah ke Ka’bah';

  @override
  String get quranIndex => 'Indeks Al-Qur’an';

  @override
  String get quranBookmark => 'Penanda';

  @override
  String get quranTitle => 'Al-Qur’an Al-Karim';

  @override
  String get quranSurahsCount => '114 surah';

  @override
  String get quranVerse => 'ayat';

  @override
  String quranPageOf(Object current, Object total) {
    return 'Halaman $current dari $total';
  }

  @override
  String get quranTafsir => 'Tafsir';

  @override
  String get quranSelectVerse => 'Pilih ayat';

  @override
  String get quranTafsirLoading => 'Memuat tafsir...';

  @override
  String get quranTafsirError => 'Tafsir gagal dimuat';

  @override
  String get quranTajweedColors => 'Warna tajwid';

  @override
  String get quranReadingCheck => 'Periksa bacaan saya';

  @override
  String get quranReadingCheckHint =>
      'Baca ayat lalu ketuk untuk merekam. Bacaan Anda dibandingkan dan kesalahannya ditampilkan.';

  @override
  String get quranReadingCheckStart => 'Mulai merekam';

  @override
  String get quranReadingCheckStop => 'Berhenti merekam';

  @override
  String get quranReadingCheckListening => 'Mendengarkan... silakan baca';

  @override
  String get quranReadingCheckSuccess => 'Bagus! Bacaan Anda benar.';

  @override
  String get quranReadingCheckErrors => 'Ditemukan kesalahan bacaan';

  @override
  String get quranReadingCheckErrorMissing => 'Terlewat';

  @override
  String get quranReadingCheckErrorWrong => 'Salah';

  @override
  String get quranReadingCheckErrorExtra => 'Tambahan';

  @override
  String get quranReadingCheckNoSpeech =>
      'Suara tidak terdeteksi. Periksa mikrofon lalu coba lagi.';

  @override
  String get tasbeehTitle => 'Tasbih';

  @override
  String get tasbeehReset => 'Atur ulang';

  @override
  String tasbeehRounds(Object count) {
    return '$count putaran';
  }

  @override
  String get tasbeehTapToCount => 'Ketuk manik untuk menghitung';

  @override
  String get adhkarTitle => 'Zikir';

  @override
  String get adhkarLoading => 'Memuat...';

  @override
  String adhkarError(Object message) {
    return 'Kesalahan: $message';
  }

  @override
  String get adhkarEmpty => 'Tidak ada zikir';

  @override
  String get adhkarTapToCount => 'Ketuk untuk menghitung';

  @override
  String get nextPrayerLabel => 'Berikutnya';

  @override
  String get prayerTimesTitle => 'Waktu salat';

  @override
  String get prayerFajr => 'Subuh';

  @override
  String get prayerDhuhr => 'Zuhur';

  @override
  String get prayerAsr => 'Asar';

  @override
  String get prayerMaghrib => 'Magrib';

  @override
  String get prayerIsha => 'Isya';

  @override
  String get countdownHours => 'j';

  @override
  String get countdownMinutes => 'm';

  @override
  String get countdownSeconds => 'd';

  @override
  String get dhikrDone => 'Selesai ✓';

  @override
  String dhikrRemaining(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String get settingsSectionApp => 'Aplikasi';

  @override
  String get settingsShareApp => 'Bagikan aplikasi';

  @override
  String get settingsShareCopiedFallback =>
      'Tautan disalin. Tempel untuk membagikan.';

  @override
  String get settingsRateApp => 'Beri nilai';

  @override
  String get settingsAbout => 'Tentang';

  @override
  String get aboutTitle => 'Tentang';

  @override
  String aboutVersion(Object version) {
    return 'Versi $version';
  }

  @override
  String get aboutDescription =>
      'Waktu salat, arah kiblat, Al-Qur’an, zikir & tasbih. Sahabat ibadah Anda.';

  @override
  String get settingsPreAdhan => 'Pengingat sebelum azan';

  @override
  String settingsPreAdhanMinutes(int minutes) {
    return '$minutes mnt sebelumnya';
  }

  @override
  String get settingsKahfReminder => 'Pengingat Surah Al-Kahfi hari Jumat';

  @override
  String get settingsKahfReminderHint => 'Setiap Jumat pukul 09.00';

  @override
  String get aboutSoundCreditsTitle => 'Kredit rekaman azan';

  @override
  String get aboutSoundCredits =>
      'Sabah Fakhri adhan: public domain (Wikimedia Commons).\nAaqib Azeez adhan: uploaded by Atcovi, CC BY-SA 4.0 (Wikimedia Commons).';

  @override
  String get rateDialogTitle => 'Suka Munadi?';

  @override
  String get rateDialogBody =>
      'Penilaian bintang 5 di Google Play membantu orang lain menemukan aplikasi ini. Terima kasih!';

  @override
  String get rateDialogRate => 'Beri nilai';

  @override
  String get rateDialogLater => 'Nanti';

  @override
  String get homeShareTooltip => 'Bagikan aplikasi';
}
