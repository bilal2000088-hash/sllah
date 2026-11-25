/// صوت تذكير الأذكار في الإشعارات (مثل: أذكار افتراضي، سبحان الله والحمد لله).
class AdhkarSound {
  const AdhkarSound({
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

  String get channelId => 'adhkar_$id';
  String get channelIdSilent => 'adhkar_${id}_silent';
}

/// قائمة أصوات تذكير الأذكار المتاحة.
/// لإضافة صوت جديد: ضع الملف في android/app/src/main/res/raw/
/// باسم بأحرف صغيرة بدون امتداد، ثم أضفه إلى القائمة أدناه.
abstract class AdhkarSounds {
  /// الافتراضي: سبحان الله والحمد لله والله أكبر (adhkar_subhan.mp3).
  static const String defaultId = 'subhan';

  static const List<AdhkarSound> all = [
    AdhkarSound(
      id: 'subhan',
      nameAr: 'سبحان الله والحمد لله والله أكبر',
      nameEn: 'SubhanAllah, Alhamdulillah, Allahu Akbar',
      rawResource: 'adhkar_subhan',
    ),
    AdhkarSound(
      id: 'subhan1',
      nameAr: 'سبحان الله والحمد لله والله أكبر (1)',
      nameEn: 'SubhanAllah, Alhamdulillah, Allahu Akbar (1)',
      rawResource: 'adhkar_subhan1',
    ),
    AdhkarSound(
      id: 'subhan2',
      nameAr: 'سبحان الله والحمد لله والله أكبر (2)',
      nameEn: 'SubhanAllah, Alhamdulillah, Allahu Akbar (2)',
      rawResource: 'adhkar_subhan2',
    ),
    AdhkarSound(
      id: 'subhan3',
      nameAr: 'سبحان الله والحمد لله والله أكبر (3)',
      nameEn: 'SubhanAllah, Alhamdulillah, Allahu Akbar (3)',
      rawResource: 'adhkar_subhan3',
    ),
    AdhkarSound(
      id: 'silent',
      nameAr: 'بلا صوت',
      nameEn: 'No sound',
      rawResource: '',
    ),
  ];

  /// يعيد true إذا كان هذا الصوت بلا صوت (إشعار فقط).
  static bool isSilent(String id) => id == 'silent';

  static AdhkarSound getById(String id) =>
      all.firstWhere((s) => s.id == id, orElse: () => all.first);
}
