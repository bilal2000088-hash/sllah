import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:volume_controller/volume_controller.dart';

/// طريقة احتساب نتيجة فحص القراءة.
/// - [strict]: النجاح فقط عندما لا يوجد أي خطأ (الطريقة الافتراضية).
/// - [percentage]: النجاح عندما تكون نسبة الكلمات الصحيحة من إجمالي الكلمات المتوقعة أكبر من أو تساوي العتبة (مثلاً 85%).
enum ReadingScoreMethod {
  /// صارم: نجاح فقط إذا لم يُرصد أي خطأ.
  strict,
  /// نسبة مئوية: نجاح إذا نسبة الكلمات الصحيحة ≥ العتبة.
  percentage,
}

/// نتيجة تحليل خطأ في القراءة (كلمة ناقصة / خاطئة / زائدة).
enum ReadingErrorType { missing, wrong, extra }

/// تمثيل خطأ واحد في القراءة.
class ReadingError {
  const ReadingError({
    required this.type,
    required this.word,
    this.expectedWord,
    this.position,
  });
  final ReadingErrorType type;
  final String word;
  final String? expectedWord;
  final int? position;
}

/// نتيجة فحص القراءة بالذكاء الاصطناعي.
class ReadingCheckResult {
  const ReadingCheckResult({
    required this.expectedText,
    required this.spokenText,
    required this.errors,
    required this.success,
    this.errorMessage,
    this.totalWords,
    this.correctWords,
    this.percentage,
  });
  final String expectedText;
  final String spokenText;
  final List<ReadingError> errors;
  final bool success;
  final String? errorMessage;
  /// إجمالي كلمات النص المتوقع (للطريقة النسبة المئوية).
  final int? totalWords;
  /// عدد الكلمات الصحيحة من النص المتوقع (للطريقة النسبة المئوية).
  final int? correctWords;
  /// نسبة الكلمات الصحيحة 0.0–1.0 (للطريقة النسبة المئوية).
  final double? percentage;
}

/// نطاق الحركات والتشكيل العربي.
final RegExp _arabicDiacritics = RegExp(
  r'[\u064B-\u065F\u06D6-\u06DC\u06DF-\u06ED]',
);

/// تعبير منسق مسبقاً لتقسيم الكلمات (أداء أسرع).
final RegExp _wordSplit = RegExp(r'\s+');

/// تطبيع النص للمقارنة فقط: المرجع يبقى القرآن بكامل الحركات والتجويد.
/// التعرف على الصوت يخرج نصاً بدون تشكيل، لذلك نزيل الحركات من الطرفين عند المقارنة.
String normalizeArabicForComparison(String text) {
  if (text.isEmpty) return text;
  // الألف الخنجرية (ٰ) → ا
  String result = text.replaceAll('\u0670', 'ا');
  result = result.replaceAll(_arabicDiacritics, '');
  // تطبيع أشكال الألف (أ إ آ ٱ → ا)
  result = result
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ٱ', 'ا');
  result = result.replaceAll('ى', 'ي');
  result = result.replaceAll('ة', 'ه');
  // توحيد الألف الممدودة
  while (result.contains('اا')) result = result.replaceAll('اا', 'ا');
  // إزالة رموز المصاحف والأرقام
  result = result
      .replaceAll('\u06DE', '')
      .replaceAll('\u06E9', '')
      .replaceAll('\uFDFD', '')
      .replaceAll(RegExp(r'[٠-٩0-9]'), '');
  result = result.replaceAll(_wordSplit, ' ').trim();
  return result;
}

/// إزالة التطويل (ـ) من كلمة للمقارنة السريعة.
String _stripTatweel(String s) {
  if (!s.contains('\u0640')) return s;
  return s.replaceAll('\u0640', '');
}

/// تحقق من تطابق كلمتين بعد التطبيع — سريع ومباشر مع مرونة للتعرف على الصوت.
bool _wordsMatch(String expected, String spoken) {
  if (expected == spoken) return true;
  if (expected.isEmpty || spoken.isEmpty) return false;
  final ex = _stripTatweel(expected);
  final sp = _stripTatweel(spoken);
  if (ex == sp) return true;
  final el = ex.length;
  final sl = sp.length;
  final diff = (el - sl).abs();
  if (diff > 4) return false;
  if (ex.startsWith(sp) || sp.startsWith(ex)) return true;
  if (el >= sl && ex.contains(sp)) return true;
  if (sl >= el && sp.contains(ex)) return true;
  int same = 0;
  final minLen = el < sl ? el : sl;
  for (int i = 0; i < minLen; i++) {
    if (ex[i] == sp[i]) same++; else break;
  }
  return same >= minLen - 2 && diff <= 3;
}

/// مطابقة أوسع: لا نعدّ الكلمة خطأ إن كان التشابه كافياً (تعرف أو نطق قريب).
bool _wordsMatchLenient(String expected, String spoken) {
  if (expected.isEmpty || spoken.isEmpty) return true;
  final ex = _stripTatweel(expected);
  final sp = _stripTatweel(spoken);
  final el = ex.length;
  final sl = sp.length;
  if ((el - sl).abs() > 5) return false;
  if (ex.contains(sp) || sp.contains(ex)) return true;
  int same = 0;
  final minLen = el < sl ? el : sl;
  for (int i = 0; i < minLen; i++) {
    if (ex[i] == sp[i]) same++;
  }
  return same >= minLen - 3;
}

/// يقارن النص المقروء (من الصوت) بالنص المتوقع ويُرجع قائمة أخطاء بشكل سريع ومباشر.
/// يمرّ مرة واحدة على الكلمات مع إعادة مزامنة واضحة عند الخطأ.
List<ReadingError> compareReading(String expectedNormalized, String spokenNormalized) {
  final errors = <ReadingError>[];
  final expectedWords = expectedNormalized.split(_wordSplit).where((s) => s.isNotEmpty).toList();
  final spokenWords = spokenNormalized.split(_wordSplit).where((s) => s.isNotEmpty).toList();
  final expLen = expectedWords.length;
  final spkLen = spokenWords.length;

  int i = 0, j = 0;
  int pos = 0;
  const maxResync = 6;

  while (i < expLen || j < spkLen) {
    final exp = i < expLen ? expectedWords[i] : null;
    final spk = j < spkLen ? spokenWords[j] : null;

    if (exp != null && spk != null) {
      if (_wordsMatch(exp, spk)) {
        i++;
        j++;
        pos++;
        continue;
      }
      // كلمة متوقعة نُسِقت → ناقصة
      if (i + 1 < expLen && _wordsMatch(expectedWords[i + 1], spk)) {
        errors.add(ReadingError(type: ReadingErrorType.missing, word: exp, position: pos));
        i++;
        pos++;
        continue;
      }
      // كلمة منطوقة زائدة (المتوقع يطابق التالي المنطوق)
      if (j + 1 < spkLen && _wordsMatch(exp, spokenWords[j + 1])) {
        errors.add(ReadingError(type: ReadingErrorType.extra, word: spk, position: pos));
        j++;
        continue;
      }
      // تشابه مرن (تعرف أو نطق قريب) → لا نعدّها خطأ
      if (_wordsMatchLenient(exp, spk)) {
        i++;
        j++;
        pos++;
        continue;
      }
      // خطأ استبدال: تسجيل مباشر ثم إعادة مزامنة سريعة
      errors.add(ReadingError(
        type: ReadingErrorType.wrong,
        word: spk,
        expectedWord: exp,
        position: pos,
      ));
      i++;
      j++;
      pos++;
      // إعادة مزامنة في مرور واحد: البحث عن أول تطابق ضمن نافذة صغيرة
      bool synced = false;
      for (int w = 1; w <= maxResync; w++) {
        if (i >= expLen || j >= spkLen) break;
        final ei = i;
        final ej = j;
        for (int di = 0; di <= w && ei + di < expLen; di++) {
          for (int dj = 0; dj <= w && ej + dj < spkLen; dj++) {
            if (di == 0 && dj == 0) continue;
            if (_wordsMatch(expectedWords[ei + di], spokenWords[ej + dj])) {
              for (int t = 0; t < di; t++) {
                errors.add(ReadingError(type: ReadingErrorType.missing, word: expectedWords[i + t], position: pos + t));
              }
              for (int t = 0; t < dj; t++) {
                errors.add(ReadingError(type: ReadingErrorType.extra, word: spokenWords[j + t], position: pos + di));
              }
              i = ei + di;
              j = ej + dj;
              pos += di;
              synced = true;
              break;
            }
          }
          if (synced) break;
        }
        if (synced) break;
      }
      continue;
    }
    if (exp != null) {
      errors.add(ReadingError(type: ReadingErrorType.missing, word: exp, position: pos));
      i++;
      pos++;
    }
    if (spk != null) {
      errors.add(ReadingError(type: ReadingErrorType.extra, word: spk, position: pos));
      j++;
    }
  }
  return errors;
}

/// عدد كلمات النص المتوقع التي تُعتبر "مقروءة" حسب النص المنطوق (من البداية متتابعة) — سريع.
int countRevealedWordsFromStart(String expectedText, String spokenText) {
  final expectedNorm = normalizeArabicForComparison(expectedText);
  final spokenNorm = normalizeArabicForComparison(spokenText);
  if (spokenNorm.isEmpty) return 0;
  final expectedWords = expectedNorm.split(_wordSplit).where((s) => s.isNotEmpty).toList();
  final spokenWords = spokenNorm.split(_wordSplit).where((s) => s.isNotEmpty).toList();
  int i = 0, j = 0;
  final expLen = expectedWords.length;
  final spkLen = spokenWords.length;
  while (i < expLen && j < spkLen) {
    if (_wordsMatch(expectedWords[i], spokenWords[j])) {
      i++;
      j++;
    } else {
      j++;
    }
  }
  return i;
}

/// إزالة رقم الآية من بداية النص (أرقام عربية ٠-٩، فارسية ۰-۹، إنجليزية) حتى لا تمنع مطابقة الآية.
String stripLeadingVerseNumber(String text) {
  return text.replaceFirst(RegExp(r'^[\s٠-٩0-9\u06F0-\u06F9\.\-]+'), '').trim();
}

/// مقارنة سريعة للنص الكامل (كل الآيات) مع المنطوق وتوزيع الكلمات المكشوفة على كل آية.
List<int> getRevealedWordCountsPerVerse(List<String> verseTexts, String spokenText) {
  if (verseTexts.isEmpty) return [];
  final stripped = verseTexts.map((t) => stripLeadingVerseNumber(t)).toList();
  final fullExpected = stripped.join(' ');
  final totalRevealed = countRevealedWordsFromStart(fullExpected, spokenText);
  final wordCounts = stripped
      .map((t) => normalizeArabicForComparison(t).split(_wordSplit).where((s) => s.isNotEmpty).length)
      .toList();
  final result = <int>[];
  var cumulative = 0;
  for (var i = 0; i < wordCounts.length; i++) {
    final count = wordCounts[i];
    result.add((totalRevealed - cumulative).clamp(0, count));
    cumulative += count;
  }
  return result;
}

/// يُرجع عدد الكلمات المكشوفة من بداية آية واحدة والنص المنطوق المتبقي — للمقارنة السريعة آية بآية.
(int revealedCount, String remainingSpoken) countRevealedWordsForVerse(
  String expectedVerseText,
  String spokenText,
) {
  final withoutNumber = stripLeadingVerseNumber(expectedVerseText);
  final expectedNorm = normalizeArabicForComparison(withoutNumber);
  final spokenNorm = normalizeArabicForComparison(spokenText);
  if (spokenNorm.isEmpty) return (0, spokenText);
  final expectedWords = expectedNorm.split(_wordSplit).where((s) => s.isNotEmpty).toList();
  final spokenWords = spokenNorm.split(_wordSplit).where((s) => s.isNotEmpty).toList();
  int i = 0, j = 0;
  final expLen = expectedWords.length;
  final spkLen = spokenWords.length;
  while (i < expLen && j < spkLen) {
    if (_wordsMatch(expectedWords[i], spokenWords[j])) {
      i++;
      j++;
    } else {
      j++;
    }
  }
  final remaining = j < spkLen ? spokenWords.sublist(j).join(' ') : '';
  return (i, remaining);
}

/// خدمة التحقق من القراءة باستخدام التعرف على الصوت ومقارنة النص.
class ReadingCheckService {
  ReadingCheckService._();
  static final ReadingCheckService _instance = ReadingCheckService._();
  static ReadingCheckService get instance => _instance;

  final SpeechToText _speech = SpeechToText();

  bool _isListening = false;
  bool get isListening => _isListening;

  /// التحقق من توفر التعرف على الصوت وطلب الصلاحيات.
  Future<bool> initialize() async {
    return _speech.initialize(
      onError: (_) {},
      onStatus: (_) {},
    );
  }

  /// هل اللغة العربية متاحة.
  Future<bool> isArabicAvailable() async {
    final locales = await _speech.locales();
    return locales.any((l) => l.localeId.startsWith('ar'));
  }

  String _accumulatedText = '';
  String _lastSessionText = '';
  void Function(String text)? _userOnResult;
  bool _continuous = false;

  /// تنظيم النص المنطوق: توحيد المسافات وإزالة تكرار الكلمات المتتالية.
  static String _organizeSpokenText(String text) {
    if (text.isEmpty) return text;
    final words = text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (words.isEmpty) return '';
    final out = <String>[words.first];
    for (var i = 1; i < words.length; i++) {
      if (words[i] != words[i - 1]) out.add(words[i]);
    }
    return out.join(' ');
  }

  /// بدء الاستماع وتجميع النص.
  /// إذا [continuous] = true يُعاد تشغيل الاستماع تلقائياً عند توقف المحرك (مفيد على أندرويد حيث يتوقف بعد صمت قصير).
  Future<void> startListening({
    required void Function(String text) onResult,
    void Function(String)? onError,
    bool continuous = true,
  }) async {
    if (_isListening) return;
    _userOnResult = onResult;
    _continuous = continuous;
    _accumulatedText = '';
    _lastSessionText = '';
    final inited = await _speech.initialize(
      onError: (_) {},
      onStatus: _continuous ? _onStatus : (_) {},
    );
    if (!inited) {
      onError?.call('تعذر تهيئة التعرف على الصوت');
      return;
    }
    _isListening = true;
    try {
      await VolumeController.instance.setMute(true);
    } catch (_) {}
    await _doListen();
  }

  void _onStatus(String status) {
    if (status != SpeechToText.doneStatus && status != SpeechToText.notListeningStatus) return;
    if (!_continuous || !_isListening) return;
    final toAdd = _organizeSpokenText(_lastSessionText);
    if (toAdd.isNotEmpty && !_accumulatedText.endsWith(toAdd)) {
      final combined = (_accumulatedText + ' ' + toAdd).trim();
      _accumulatedText = _organizeSpokenText(combined);
    }
    _lastSessionText = '';
    Future.microtask(() async {
      if (!_isListening || !_continuous) return;
      await _doListen();
    });
  }

  Future<void> _doListen() async {
    if (!_isListening) return;
    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        _lastSessionText = _organizeSpokenText(result.recognizedWords);
        final full = _organizeSpokenText((_accumulatedText + ' ' + _lastSessionText).trim());
        _userOnResult?.call(full);
      },
      listenFor: const Duration(minutes: 15),
      pauseFor: const Duration(minutes: 2),
      partialResults: true,
      localeId: 'ar_SA',
      cancelOnError: false,
      listenMode: ListenMode.confirmation,
    );
  }

  /// إيقاف الاستماع.
  Future<void> stopListening() async {
    if (!_isListening) return;
    _continuous = false;
    await _speech.stop();
    try {
      await VolumeController.instance.setMute(false);
    } catch (_) {}
    _isListening = false;
  }

  /// فحص القراءة: مقارنة النص المنطوق بنص المصحف المتوقع (بكامل الحركات والتجويد).
  /// النص المتوقع هو نص الآية/الآيات كما في المصحف؛ التطبيع يُستخدم للمقارنة فقط لأن خرج التعرف بدون تشكيل.
  /// [scoreMethod]: طريقة الاحتساب — صارم (نجاح فقط بلا أخطاء) أو نسبة مئوية.
  /// [percentageThreshold]: عتبة النسبة 0.0–1.0 عند استخدام [ReadingScoreMethod.percentage] (افتراضي 0.85 = 85%).
  ReadingCheckResult checkReading(
    String expectedVerseText,
    String spokenText, {
    ReadingScoreMethod scoreMethod = ReadingScoreMethod.strict,
    double percentageThreshold = 0.85,
  }) {
    final expectedNorm = normalizeArabicForComparison(expectedVerseText);
    final spokenNorm = normalizeArabicForComparison(spokenText);
    if (spokenNorm.isEmpty) {
      return ReadingCheckResult(
        expectedText: expectedVerseText,
        spokenText: spokenText,
        errors: [],
        success: false,
        errorMessage: 'لم يتم التعرف على أي كلام',
      );
    }
    final errors = compareReading(expectedNorm, spokenNorm);
    final totalWords = expectedNorm.split(_wordSplit).where((s) => s.isNotEmpty).length;
    final missingOrWrong = errors
        .where((e) =>
            e.type == ReadingErrorType.missing || e.type == ReadingErrorType.wrong)
        .length;
    final correctWords = (totalWords - missingOrWrong).clamp(0, totalWords);
    final percentage =
        totalWords > 0 ? correctWords / totalWords : 0.0;

    final success = switch (scoreMethod) {
      ReadingScoreMethod.strict => errors.isEmpty,
      ReadingScoreMethod.percentage => percentage >= percentageThreshold.clamp(0.0, 1.0),
    };

    return ReadingCheckResult(
      expectedText: expectedVerseText,
      spokenText: spokenText,
      errors: errors,
      success: success,
      totalWords: totalWords,
      correctWords: correctWords,
      percentage: percentage,
    );
  }
}
