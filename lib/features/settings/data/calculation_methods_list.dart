/// معرف الطريقة مع الاسم بالعربية والإنجليزية (لمطابقة adhan_dart).
class CalculationMethodItem {
  const CalculationMethodItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  final String id;
  final String nameAr;
  final String nameEn;
}

/// قائمة طرق حساب أوقات الصلاة المتاحة في التطبيق.
const List<CalculationMethodItem> calculationMethodsList = [
  CalculationMethodItem(
    id: 'auto',
    nameAr: 'تلقائي',
    nameEn: 'Automatic',
  ),
  CalculationMethodItem(
    id: 'jordan',
    nameAr: 'الأردن (عام)',
    nameEn: 'Jordan (General)',
  ),
  CalculationMethodItem(
    id: 'jordanAwqaf',
    nameAr: 'الأردن - وزارة الأوقاف والشؤون والمقدسات الإسلامية',
    nameEn: 'Jordan - Ministry of Awqaf',
  ),
  CalculationMethodItem(
    id: 'muslimWorldLeague',
    nameAr: 'رابطة العالم الإسلامي',
    nameEn: 'Muslim World League',
  ),
  CalculationMethodItem(
    id: 'egyptian',
    nameAr: 'هيئة المساحة المصرية',
    nameEn: 'Egyptian General Authority of Survey',
  ),
  CalculationMethodItem(
    id: 'karachi',
    nameAr: 'جامعة العلوم الإسلامية - كراتشي',
    nameEn: 'University of Islamic Sciences, Karachi',
  ),
  CalculationMethodItem(
    id: 'ummAlQura',
    nameAr: 'ام القرى - مكة',
    nameEn: 'Umm al-Qura University, Makkah',
  ),
  CalculationMethodItem(
    id: 'dubai',
    nameAr: 'دبي',
    nameEn: 'Dubai',
  ),
  CalculationMethodItem(
    id: 'qatar',
    nameAr: 'قطر',
    nameEn: 'Qatar',
  ),
  CalculationMethodItem(
    id: 'kuwait',
    nameAr: 'الكويت',
    nameEn: 'Kuwait',
  ),
  CalculationMethodItem(
    id: 'moonsightingCommittee',
    nameAr: 'لجنة رصد الهلال',
    nameEn: 'Moonsighting Committee',
  ),
  CalculationMethodItem(
    id: 'northAmerica',
    nameAr: 'أمريكا الشمالية (ISNA)',
    nameEn: 'North America (ISNA)',
  ),
  CalculationMethodItem(
    id: 'singapore',
    nameAr: 'سنغافورة',
    nameEn: 'Singapore',
  ),
  CalculationMethodItem(
    id: 'tehran',
    nameAr: 'معهد الجيوفيزياء - جامعة طهران',
    nameEn: 'Institute of Geophysics, University of Tehran',
  ),
  CalculationMethodItem(
    id: 'turkiye',
    nameAr: 'تركيا (ديانيت)',
    nameEn: 'Turkey (Diyanet)',
  ),
  CalculationMethodItem(
    id: 'morocco',
    nameAr: 'المغرب',
    nameEn: 'Morocco',
  ),
  CalculationMethodItem(
    id: 'algeria',
    nameAr: 'الجزائر - وزارة الشؤون الدينية',
    nameEn: 'Algeria',
  ),
  CalculationMethodItem(
    id: 'tunisia',
    nameAr: 'تونس',
    nameEn: 'Tunisia',
  ),
  CalculationMethodItem(
    id: 'oman',
    nameAr: 'سلطنة عُمان',
    nameEn: 'Oman',
  ),
  CalculationMethodItem(
    id: 'other',
    nameAr: 'أخرى (مخصصة)',
    nameEn: 'Other (Custom)',
  ),
];

/// اسم الطريقة حسب اللغة (للعرض في الإعدادات).
String getCalculationMethodDisplayName(String methodId, bool isAr) {
  for (final m in calculationMethodsList) {
    if (m.id == methodId) return isAr ? m.nameAr : m.nameEn;
  }
  return methodId;
}
