/// مؤذن واحد: معرف + اسم + اسم ملف الصوت في res/raw للأندرويد.
class Muezzin {
  const Muezzin({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.rawResource,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  /// اسم الملف في android/app/src/main/res/raw/ (بدون امتداد، أحرف صغيرة).
  final String rawResource;

  /// قناة إشعارات الأندرويد لهذا المؤذن (لكل مؤذن قناة خاصة لصوت مختلف).
  String get adhanChannelId => 'adhan_$id';
}

/// قائمة المؤذنين المتاحين في التطبيق.
abstract class Muezzins {
  /// المؤذن الافتراضي لجميع الصلوات: أذان المسجد الحرام - مكة.
  static const String defaultId = 'makkah';

  /// المؤذن الافتراضي لأذان الفجر فقط: أذان الحرم المكي – علي بن أحمد ملا.
  static const String defaultFajrId = 'makkah_mulla';

  static const List<Muezzin> all = [
    Muezzin(
      id: 'makkah',
      nameAr: 'أذان المسجد الحرام - مكة',
      nameEn: 'Makkah (Al-Masjid al-Haram)',
      rawResource: 'adhan_makkah',
    ),
    Muezzin(
      id: 'madinah',
      nameAr: 'أذان المسجد النبوي - المدينة',
      nameEn: 'Madinah (Al-Masjid an-Nabawi)',
      rawResource: 'adhan_madinah',
    ),
    Muezzin(
      id: 'cairo',
      nameAr: 'أذان القاهرة',
      nameEn: 'Cairo',
      rawResource: 'adhan_cairo',
    ),
    Muezzin(
      id: 'egypt',
      nameAr: 'أذان مصر (مؤذن عبد الباسط)',
      nameEn: 'Egypt (alternative)',
      rawResource: 'adhan_egypt',
    ),
    Muezzin(
      id: 'jordan',
      nameAr: 'أذان معروف الشريف',
      nameEn: 'Maaroof Al-Shareef',
      rawResource: 'adhan_maaroof',
    ),
    Muezzin(
      id: 'jordan_intro',
      nameAr: 'بداية أذان معروف الشريف',
      nameEn: 'Maaroof Al-Shareef (Intro)',
      rawResource: 'adhan_maaroof_cut',
    ),
    Muezzin(
      id: 'alkweet',
      nameAr: 'أذان مشاري العفاسي',
      nameEn: 'Mishary Alafasy',
      rawResource: 'adhan_mashari',
    ),
    Muezzin(
      id: 'makkah_mulla',
      nameAr: 'أذان الحرم المكي – علي بن أحمد ملا',
      nameEn: 'Makkah Haram – Ali Ahmed Mulla',
      rawResource: 'adhan_makkah_mulla',
    ),
    Muezzin(
      id: 'traboulsi_fajr',
      nameAr: 'أذان الفجر – أحمد الطرابلسي',
      nameEn: 'Fajr – Ahmad Al-Traboulsi',
      rawResource: 'adhan_traboulsi_fajr',
    ),
    Muezzin(
      id: 'abu_ruhaiq_fajr',
      nameAr: 'أذان الفجر – إبراهيم أبو رحيق',
      nameEn: 'Fajr – Ibrahim Abu Ruhaiq',
      rawResource: 'adhan_abu_ruhaiq_fajr',
    ),
    Muezzin(
      id: 'afasy_fajr',
      nameAr: 'أذان الفجر – مشاري بن راشد العفاسي',
      nameEn: 'Fajr – Mishary Rashid Alafasy',
      rawResource: 'adhan_afasy_fajr',
    ),
    Muezzin(
      id: 'sabah_fakhri',
      nameAr: 'أذان صباح فخري – حلب',
      nameEn: 'Sabah Fakhri – Aleppo',
      rawResource: 'adhan_sabah_fakhri',
    ),
    Muezzin(
      id: 'aaqib_azeez',
      nameAr: 'أذان عاقب عزيز',
      nameEn: 'Aaqib Azeez',
      rawResource: 'adhan_aaqib_azeez',
    ),
    Muezzin(
      id: 'silent',
      nameAr: 'بلا صوت',
      nameEn: 'No sound',
      rawResource: '',
    ),
  ];

  /// يعيد true إذا كان هذا المؤذن بلا صوت (إشعار فقط بدون تشغيل أذان).
  static bool isSilent(String id) => id == 'silent';

  static Muezzin getById(String id) =>
      all.firstWhere((m) => m.id == id, orElse: () => all.first);
}
