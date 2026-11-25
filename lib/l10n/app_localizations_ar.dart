// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'مُنادٍ';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navQibla => 'القبلة';

  @override
  String get navQuran => 'القرآن';

  @override
  String get navTasbeeh => 'التسبيح';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get homeAdhkarCardTitle => 'أذكار يومية';

  @override
  String get homeAdhkarCardSubtitle =>
      'أذكار الصباح والمساء وبعد الصلاة والنوم والمزيد';

  @override
  String homeError(Object message) {
    return 'خطأ: $message';
  }

  @override
  String get locationRegion => 'منطقة الموقع';

  @override
  String get locationResolving => 'جاري تحديد الموقع...';

  @override
  String get locationRefresh => 'تحديث الموقع';

  @override
  String get locationUnavailable => 'الموقع غير متاح';

  @override
  String get locationEnableMessage =>
      'تفعيل الموقع لعرض أوقات الصلاة حسب مكانك.';

  @override
  String get locationRetry => 'إعادة المحاولة';

  @override
  String get locationSettings => 'الإعدادات';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsSectionLocation => 'الموقع';

  @override
  String get settingsSectionNotifications => 'الإشعارات';

  @override
  String get settingsSound => 'صوت الإشعارات';

  @override
  String get settingsSoundOn => 'تشغيل';

  @override
  String get settingsSoundMuted => 'كتم';

  @override
  String get settingsVolume => 'مستوى الصوت';

  @override
  String get settingsVolumeHint => 'مستوى تشغيل الأذان والأذكار';

  @override
  String get settingsAdhanVoice => 'صوت الأذان';

  @override
  String get settingsAdhanPreview => 'معاينة الأذان';

  @override
  String get settingsFajrAdhanVoice => 'صوت أذان الفجر';

  @override
  String get settingsFajrAdhanSameAsDefault => 'نفس صوت الأذان العام';

  @override
  String get settingsFajrAdhanTitle => 'صوت أذان الفجر';

  @override
  String get settingsAdhkarReminderSoundTitle => 'صوت تذكير الأذكار';

  @override
  String get settingsAdhkarReminderSoundHint =>
      'الصوت الذي يُشغّل عند ظهور إشعار الأذكار';

  @override
  String get settingsAdhkarReminderSound => 'صوت تذكير الأذكار';

  @override
  String get settingsAdhkarScheduleTitle => 'أوقات إشعارات الأذكار';

  @override
  String get settingsAdhkarScheduleHint => 'حدد وقت ظهور كل تذكير أذكار';

  @override
  String get settingsAdhkarMorningOffset => 'الصباح: دقائق بعد الشروق';

  @override
  String get settingsAdhkarAfterPrayerOffset => 'بعد الصلاة: دقائق بعد كل صلاة';

  @override
  String get settingsAdhkarSleepTime => 'أذكار النوم: الوقت';

  @override
  String get settingsAdhkarWakeUpOffset => 'الاستيقاظ: دقائق بعد الفجر';

  @override
  String get settingsAdhkarCustomReminder => 'وقت تذكير مخصص';

  @override
  String get settingsAdhkarCustomReminderHint => 'تذكير أذكار يومي في وقت محدد';

  @override
  String get settingsAdhkarCustomReminderTime => 'التذكير الساعة';

  @override
  String get settingsPrayerNotifications => 'إشعارات الأذان والأذكار';

  @override
  String get settingsAdhanNotifications => 'إشعارات الأذان';

  @override
  String get settingsAdhkarNotifications => 'إشعارات الأذكار';

  @override
  String get settingsOn => 'مفعّلة';

  @override
  String get settingsOff => 'معطّلة';

  @override
  String get settingsOpenAppSettings => 'إعدادات التطبيق في الهاتف';

  @override
  String get settingsOpenAppSettingsHint =>
      'على أجهزة مثل سامسونج: افتح إعدادات التطبيق → البطارية → اختر «بدون قيود» لضمان وصول إشعارات الأذان.';

  @override
  String get settingsTestNotification => 'تجربة الإشعار';

  @override
  String get settingsTestNotificationHint =>
      'إظهار إشعار تجريبي الآن للتأكد من عمل الإشعارات';

  @override
  String get settingsTestNotificationSent => 'تم إرسال إشعار تجريبي';

  @override
  String get settingsRescheduleAdhanNow => 'إعادة جدولة الأذان الآن';

  @override
  String get settingsRescheduleAdhanNowHint =>
      'تحديث فوري. الأذان يُعاد جدولته تلقائياً كل ساعتين وبعد إعادة التشغيل.';

  @override
  String get settingsRescheduleAdhanDone => 'تمت إعادة الجدولة';

  @override
  String get settingsSectionPrayer => 'الصلاة';

  @override
  String get settingsCalculationMethod => 'طريقة الحساب';

  @override
  String get settingsCalculationMethodSubtitle => 'رابطة العالم الإسلامي';

  @override
  String get settingsSectionGeneral => 'عام';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsAppearance => 'المظهر';

  @override
  String get settingsThemeDark => 'غامق';

  @override
  String get settingsThemeLight => 'فاتح';

  @override
  String get settingsThemeSystem => 'تلقائي';

  @override
  String get settingsLocaleAr => 'العربية';

  @override
  String get settingsLocaleEn => 'English';

  @override
  String get settingsLocaleSystem => 'تلقائي (حسب الجهاز)';

  @override
  String get settingsTimeFormat => 'صيغة الوقت';

  @override
  String get settingsTimeFormat12 => '12 ساعة (ص/م)';

  @override
  String get settingsTimeFormat24 => '24 ساعة';

  @override
  String get calcTitle => 'طريقة الحساب';

  @override
  String get calcMethodName => 'Muslim World League';

  @override
  String get calcMethodNameAr => 'رابطة العالم الإسلامي';

  @override
  String get calcDescription =>
      'يستخدم التطبيق حالياً طريقة رابطة العالم الإسلامي لحساب أوقات الصلاة. قد تُضاف طرق أخرى لاحقاً.';

  @override
  String get localeTitle => 'اللغة';

  @override
  String get localeSystem => 'تلقائي (حسب الجهاز)';

  @override
  String get localeAr => 'العربية';

  @override
  String get localeEn => 'English';

  @override
  String get appearanceTitle => 'المظهر';

  @override
  String get themeSystem => 'تلقائي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'غامق';

  @override
  String get muezzinTitle => 'صوت الأذان';

  @override
  String get muezzinPreviewHint => 'اضغط على أيقونة التشغيل لمعاينة الأذان';

  @override
  String get muezzinPreview => 'معاينة الأذان';

  @override
  String get qiblaTitle => 'اتجاه القبلة';

  @override
  String get qiblaEnableLocation => 'تفعيل الموقع للحصول على اتجاه القبلة';

  @override
  String get qiblaCompassUnavailable => 'البوصلة غير متاحة';

  @override
  String qiblaError(Object message) {
    return 'خطأ: $message';
  }

  @override
  String qiblaLocationError(Object message) {
    return 'خطأ الموقع: $message';
  }

  @override
  String qiblaDegreesFromNorth(Object degrees) {
    return '$degrees° من الشمال';
  }

  @override
  String get qiblaHint => 'وجّه الإبرة الحمراء نحو الكعبة المشرفة';

  @override
  String get quranIndex => 'فهرس المصحف';

  @override
  String get quranBookmark => 'المرجعية';

  @override
  String get quranTitle => 'القرآن الكريم';

  @override
  String get quranSurahsCount => '١١٤ سورة';

  @override
  String get quranVerse => 'آية';

  @override
  String quranPageOf(Object current, Object total) {
    return 'صفحة $current من $total';
  }

  @override
  String get quranTafsir => 'التفسير';

  @override
  String get quranSelectVerse => 'اختر آية';

  @override
  String get quranTafsirLoading => 'جاري تحميل التفسير...';

  @override
  String get quranTafsirError => 'لم يتم تحميل التفسير';

  @override
  String get quranTajweedColors => 'ألوان التجويد';

  @override
  String get quranReadingCheck => 'تحقق من قراءتي';

  @override
  String get quranReadingCheckHint =>
      'اقرأ الآيات ثم اضغط للتسجيل. سنقارن قراءتك بالنص ونوضح الأخطاء.';

  @override
  String get quranReadingCheckStart => 'بدء التسجيل';

  @override
  String get quranReadingCheckStop => 'إيقاف التسجيل';

  @override
  String get quranReadingCheckListening => 'جاري الاستماع... اقرأ الآن';

  @override
  String get quranReadingCheckSuccess => 'ممتاز! قراءتك صحيحة.';

  @override
  String get quranReadingCheckErrors => 'تم اكتشاف أخطاء في القراءة';

  @override
  String get quranReadingCheckErrorMissing => 'ناقص';

  @override
  String get quranReadingCheckErrorWrong => 'خطأ';

  @override
  String get quranReadingCheckErrorExtra => 'زائد';

  @override
  String get quranReadingCheckNoSpeech =>
      'لم يتم التعرف على كلام. تأكد من الميكروفون وحاول مجدداً.';

  @override
  String get tasbeehTitle => 'التسبيح';

  @override
  String get tasbeehReset => 'إعادة';

  @override
  String tasbeehRounds(Object count) {
    return '$count دورة';
  }

  @override
  String get tasbeehTapToCount => 'اضغط على الحبة للعد';

  @override
  String get adhkarTitle => 'الأذكار';

  @override
  String get adhkarLoading => 'جاري التحميل...';

  @override
  String adhkarError(Object message) {
    return 'خطأ: $message';
  }

  @override
  String get adhkarEmpty => 'لم يتم تحميل أذكار';

  @override
  String get adhkarTapToCount => 'اضغط للعد';

  @override
  String get nextPrayerLabel => 'القادمة';

  @override
  String get prayerTimesTitle => 'أوقات الصلاة';

  @override
  String get prayerFajr => 'الفجر';

  @override
  String get prayerDhuhr => 'الظهر';

  @override
  String get prayerAsr => 'العصر';

  @override
  String get prayerMaghrib => 'المغرب';

  @override
  String get prayerIsha => 'العشاء';

  @override
  String get countdownHours => 'س';

  @override
  String get countdownMinutes => 'د';

  @override
  String get countdownSeconds => 'ث';

  @override
  String get dhikrDone => 'تم ✓';

  @override
  String dhikrRemaining(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String get settingsSectionApp => 'التطبيق';

  @override
  String get settingsShareApp => 'مشاركة التطبيق';

  @override
  String get settingsShareCopiedFallback =>
      'تم نسخ الرابط. يمكنك لصقه للمشاركة.';

  @override
  String get settingsRateApp => 'تقييم التطبيق';

  @override
  String get settingsAbout => 'المعلومات';

  @override
  String get aboutTitle => 'المعلومات';

  @override
  String aboutVersion(Object version) {
    return 'الإصدار $version';
  }

  @override
  String get aboutDescription =>
      'أوقات الصلاة، اتجاه القبلة، القرآن، الأذكار والتسبيح. رفيقك الإسلامي.';

  @override
  String get settingsPreAdhan => 'تنبيه قبل الأذان';

  @override
  String settingsPreAdhanMinutes(int minutes) {
    return 'قبل $minutes دقيقة';
  }

  @override
  String get settingsKahfReminder => 'تذكير سورة الكهف يوم الجمعة';

  @override
  String get settingsKahfReminderHint => 'كل جمعة الساعة 9 صباحاً';

  @override
  String get aboutSoundCreditsTitle => 'مصادر تسجيلات الأذان';

  @override
  String get aboutSoundCredits =>
      'أذان صباح فخري: ملكية عامة (ويكيميديا كومنز).\nأذان عاقب عزيز: رفع Atcovi، رخصة CC BY-SA 4.0 (ويكيميديا كومنز).';

  @override
  String get rateDialogTitle => 'هل أعجبك مُنادٍ؟';

  @override
  String get rateDialogBody =>
      'تقييمك ⭐⭐⭐⭐⭐ على Google Play يساعد غيرك على الوصول إلى التطبيق، والدال على الخير كفاعله.';

  @override
  String get rateDialogRate => 'قيّم الآن';

  @override
  String get rateDialogLater => 'لاحقاً';

  @override
  String get homeShareTooltip => 'شارك التطبيق';
}
