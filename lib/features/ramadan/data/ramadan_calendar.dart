import 'package:hijri_date/hijri.dart';

/// رمضان واحد: بدايته وعدد أيامه حسب تقويم أم القرى، مع إزاحة يختارها المستخدم
/// لأن بداية الشهر قد تختلف يوماً حسب رؤية الهلال في كل بلد.
class RamadanPeriod {
  const RamadanPeriod({required this.hijriYear, required this.start, required this.days});

  final int hijriYear;
  final DateTime start;
  final int days;

  DateTime dayAt(int index) => DateTime(start.year, start.month, start.day + index);

  /// رقم اليوم في رمضان (1..days)، أو null خارج الشهر.
  int? dayNumber(DateTime date) {
    final n = _daysBetween(start, date) + 1;
    return n >= 1 && n <= days ? n : null;
  }

  bool contains(DateTime date) => dayNumber(date) != null;

  /// الأيام المتبقية على البداية (0 إذا بدأ).
  int daysUntil(DateTime date) {
    final n = _daysBetween(date, start);
    return n < 0 ? 0 : n;
  }
}

/// فرق الأيام بالتقويم (بتوقيت UTC حتى لا يؤثر التوقيت الصيفي).
int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// رمضان الحالي، أو القادم إن لم نكن فيه.
/// [adjust] إزاحة البداية بالأيام (-1 أو 0 أو 1).
RamadanPeriod ramadanFor(DateTime today, {int adjust = 0}) {
  final h = HijriDate.fromDate(DateTime(today.year, today.month, today.day - adjust));
  final year = h.hMonth > 9 ? h.hYear + 1 : h.hYear;
  final g = h.hijriToGregorian(year, 9, 1);
  return RamadanPeriod(
    hijriYear: year,
    start: DateTime(g.year, g.month, g.day + adjust),
    days: h.getDaysInMonth(year, 9),
  );
}
