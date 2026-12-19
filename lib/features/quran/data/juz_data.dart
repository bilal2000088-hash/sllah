/// نقاط بداية الأجزاء في المصحف (السورة، رقم الآية، رقم الجزء).
const List<({int surah, int ayah, int juz})> juzBoundaries = [
  (surah: 1, ayah: 1, juz: 1),
  (surah: 2, ayah: 142, juz: 2),
  (surah: 2, ayah: 253, juz: 3),
  (surah: 3, ayah: 93, juz: 4),
  (surah: 4, ayah: 24, juz: 5),
  (surah: 4, ayah: 148, juz: 6),
  (surah: 5, ayah: 82, juz: 7),
  (surah: 6, ayah: 111, juz: 8),
  (surah: 7, ayah: 88, juz: 9),
  (surah: 8, ayah: 41, juz: 10),
  (surah: 9, ayah: 93, juz: 11),
  (surah: 11, ayah: 6, juz: 12),
  (surah: 12, ayah: 53, juz: 13),
  (surah: 15, ayah: 1, juz: 14),
  (surah: 17, ayah: 1, juz: 15),
  (surah: 18, ayah: 75, juz: 16),
  (surah: 21, ayah: 1, juz: 17),
  (surah: 23, ayah: 1, juz: 18),
  (surah: 25, ayah: 21, juz: 19),
  (surah: 27, ayah: 56, juz: 20),
  (surah: 29, ayah: 46, juz: 21),
  (surah: 33, ayah: 31, juz: 22),
  (surah: 36, ayah: 28, juz: 23),
  (surah: 39, ayah: 32, juz: 24),
  (surah: 41, ayah: 47, juz: 25),
  (surah: 46, ayah: 1, juz: 26),
  (surah: 51, ayah: 31, juz: 27),
  (surah: 58, ayah: 1, juz: 28),
  (surah: 67, ayah: 1, juz: 29),
  (surah: 78, ayah: 1, juz: 30),
];

/// يعيد رقم الجزء لآية معينة (أو null إن لم تُعرف).
int? juzNumberOf(int surah, int ayah) {
  // نبحث من النهاية حتى نجد آخر حد يسبق (السورة، الآية).
  for (var i = juzBoundaries.length - 1; i >= 0; i--) {
    final b = juzBoundaries[i];
    if (surah > b.surah || (surah == b.surah && ayah >= b.ayah)) return b.juz;
  }
  return null;
}
