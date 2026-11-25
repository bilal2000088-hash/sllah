import 'package:flutter_test/flutter_test.dart';
import 'package:sllah/features/quran/data/reading_check_service.dart';

List<ExpectedWord> page(List<String> verses) => buildExpectedWords([
      for (var i = 0; i < verses.length; i++) (number: i + 1, text: verses[i]),
    ]);

void main() {
  final fatiha = page([
    'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
    'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ',
    'ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
    'مَٰلِكِ يَوۡمِ ٱلدِّينِ',
  ]);

  test('Uthmani script matches the standard spelling', () {
    final a = alignRecitation(
      fatiha,
      'بسم الله الرحمن الرحيم الحمد لله رب العالمين الرحمن الرحيم مالك يوم الدين',
    );
    expect(a.progress, fatiha.length);
    expect(a.errors, 0);
    expect(a.extraWords, isEmpty);
  });

  test('partial recitation reveals only what was read', () {
    final a = alignRecitation(fatiha, 'بسم الله الرحمن', live: true);
    expect(a.progress, 3);
    expect(a.statuses.sublist(0, 3), everyElement(WordStatus.correct));
    expect(a.statuses.sublist(3), everyElement(WordStatus.pending));
  });

  test('a wrong word is detected at its position', () {
    final a = alignRecitation(fatiha, 'بسم الله الرحيم الرحيم الحمد لله');
    expect(a.statuses[2], WordStatus.wrong);
    expect(a.spokenForWrong[2], 'الرحيم');
    expect(a.progress, 6);
  });

  test('a skipped word is reported as missing', () {
    final a = alignRecitation(fatiha, 'بسم الله الرحيم الحمد لله رب');
    expect(a.statuses[2], WordStatus.missing);
    expect(a.errors, 1);
  });

  test('extra words are collected', () {
    final a = alignRecitation(fatiha, 'بسم الله سبحان الرحمن الرحيم');
    expect(a.extraWords, ['سبحان']);
    expect(a.errors, 0);
  });

  test('muqattaat letters and merged words', () {
    final baqarah = page(['الٓمٓ', 'ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ']);
    expect(alignRecitation(baqarah, 'الم ذلك الكتاب لا ريب فيه').errors, 0);
    expect(alignRecitation(baqarah, 'الف لام ميم ذلك الكتاب لا ريب فيه').errors, 0);

    final maryam = page(['كٓهيعٓصٓ']);
    expect(alignRecitation(maryam, 'كاف ها يا عين صاد').errors, 0);

    final nas = page(['يَٰٓأَيُّهَا ٱلنَّاسُ ٱتَّقُواْ رَبَّكُمُ']);
    final a = alignRecitation(nas, 'يا ايها الناس اتقوا ربكم');
    expect(a.errors, 0);
    expect(a.progress, 4);
  });

  test('repeated words are not merged away', () {
    final fajr = page(['كَلَّآۖ إِذَا دُكَّتِ ٱلۡأَرۡضُ دَكّٗا دَكّٗا']);
    final a = alignRecitation(fajr, 'كلا اذا دكت الارض دكا دكا');
    expect(a.errors, 0);
    expect(a.progress, 6);
  });
}
