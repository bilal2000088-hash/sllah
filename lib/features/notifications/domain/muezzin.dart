/// مؤذن واحد: معرف + اسم + اسم الملف للأندرويد والـ assets.
class Muezzin {
  const Muezzin({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.rawResource,
    required this.assetPath,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  /// اسم الملف في android/app/src/main/res/raw/ (بدون امتداد، أحرف صغيرة).
  final String rawResource;
  /// المسار في الـ assets مثل sounds/adhan_makkah.mp3
  final String assetPath;

  /// قناة إشعارات الأندرويد لهذا المؤذن (لكل مؤذن قناة خاصة لصوت مختلف).
  String get adhanChannelId => 'adhan_$id';
}

/// قائمة المؤذنين المتاحين في التطبيق.
abstract class Muezzins {
  /// المؤذن الافتراضي لجميع الصلوات: أذان المسجد الحرام - مكة.
  static const String defaultId = 'makkah';

  /// المؤذن الافتراضي لأذان الفجر فقط: أذان الحرم المكي – علي بن أحمد ملا.
  static const String defaultFajrId = 'makkah_mulla';

  /// مسار مجلد الأصوات في الـ assets (مطابق لـ pubspec.yaml).
  static const String _soundPrefix = 'assets/sounds/';

  static const List<Muezzin> all = [
    Muezzin(
      id: 'makkah',
      nameAr: 'أذان المسجد الحرام - مكة',
      nameEn: 'Makkah (Al-Masjid al-Haram)',
      rawResource: 'adhan_makkah',
      assetPath: '${_soundPrefix}adhan_makkah.mp3',
    ),
    Muezzin(
      id: 'madinah',
      nameAr: 'أذان المسجد النبوي - المدينة',
      nameEn: 'Madinah (Al-Masjid an-Nabawi)',
      rawResource: 'adhan_madinah',
      assetPath: '${_soundPrefix}adhan_madinah.mp3',
    ),
    Muezzin(
      id: 'cairo',
      nameAr: 'أذان القاهرة',
      nameEn: 'Cairo',
      rawResource: 'adhan_cairo',
      assetPath: '${_soundPrefix}adhan_cairo.mp3',
    ),
    Muezzin(
      id: 'egypt',
      nameAr: 'أذان مصر (مؤذن عبد الباسط)',
      nameEn: 'Egypt (alternative)',
      rawResource: 'adhan_egypt',
      assetPath: '${_soundPrefix}adhan_egypt.mp3',
    ),
    Muezzin(
      id: 'jordan',
      nameAr: 'أذان معروف الشريف',
      nameEn: 'Maaroof Al-Shareef',
      rawResource: 'adhan_maaroof',
      assetPath: '${_soundPrefix}adhan_maaroof.mp3',
    ),
    Muezzin(
      id: 'jordan_intro',
      nameAr: 'بداية أذان معروف الشريف',
      nameEn: 'Maaroof Al-Shareef (Intro)',
      rawResource: 'adhan_maaroof_cut',
      assetPath: '${_soundPrefix}adhan_maaroof_cut.mp3',
    ),
    Muezzin(
      id: 'alkweet',
      nameAr: 'أذان مشاري العفاسي',
      nameEn: 'Mishary Alafasy',
      rawResource: 'adhan_mashari',
      assetPath: '${_soundPrefix}adhan_mashari.mp3',
    ),
    Muezzin(
      id: 'makkah_mulla',
      nameAr: 'أذان الحرم المكي – علي بن أحمد ملا',
      nameEn: 'Makkah Haram – Ali Ahmed Mulla',
      rawResource: 'adhan_makkah_mulla',
      assetPath: '${_soundPrefix}adhan_makkah_mulla.mp3',
    ),
    Muezzin(
      id: 'traboulsi_fajr',
      nameAr: 'أذان الفجر – أحمد الطرابلسي',
      nameEn: 'Fajr – Ahmad Al-Traboulsi',
      rawResource: 'adhan_traboulsi_fajr',
      assetPath: '${_soundPrefix}adhan_traboulsi_fajr.mp3',
    ),
    Muezzin(
      id: 'abu_ruhaiq_fajr',
      nameAr: 'أذان الفجر – إبراهيم أبو رحيق',
      nameEn: 'Fajr – Ibrahim Abu Ruhaiq',
      rawResource: 'adhan_abu_ruhaiq_fajr',
      assetPath: '${_soundPrefix}adhan_abu_ruhaiq_fajr.mp3',
    ),
    Muezzin(
      id: 'afasy_fajr',
      nameAr: 'أذان الفجر – مشاري بن راشد العفاسي',
      nameEn: 'Fajr – Mishary Rashid Alafasy',
      rawResource: 'adhan_afasy_fajr',
      assetPath: '${_soundPrefix}adhan_afasy_fajr.mp3',
    ),
    Muezzin(
      id: 'silent',
      nameAr: 'بلا صوت',
      nameEn: 'No sound',
      rawResource: '',
      assetPath: '',
    ),
  ];

  /// يعيد true إذا كان هذا المؤذن بلا صوت (إشعار فقط بدون تشغيل أذان).
  static bool isSilent(String id) => id == 'silent';

  static Muezzin getById(String id) =>
      all.firstWhere((m) => m.id == id, orElse: () => all.first);
}
