import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:volume_controller/volume_controller.dart';

/// طريقة احتساب نتيجة التسميع.
enum ReadingScoreMethod {
  /// صارم: نجاح فقط إذا لم يُرصد أي خطأ في الجزء المقروء.
  strict,

  /// نسبة مئوية: نجاح إذا كانت نسبة الكلمات الصحيحة ≥ 85%.
  percentage,
}

/// حالة كل كلمة من كلمات الصفحة بعد مطابقتها مع التلاوة.
enum WordStatus { pending, correct, wrong, missing }

// ───────────────────────── تطبيع النص ─────────────────────────

final RegExp _marks = RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]');
final RegExp _nonArabic = RegExp('[^ء-ي]');
final RegExp _ws = RegExp(r'\s+');

/// «هيكل» الكلمة للمقارنة: بلا تشكيل ولا علامات وقف ولا ألفات، مع توحيد الهمزات والتاء المربوطة.
/// يجعل الرسم العثماني (ٱلرَّحۡمَٰنِ، ٱلصَّلَوٰةَ) قابلاً للمقارنة مع الإملاء العادي (الرحمن، الصلاة)
/// الذي يُرجعه محرك التعرف على الكلام.
String wordSkeleton(String word) {
  var s = word.replaceAll(_marks, '');
  s = s
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ئ', 'ي')
      .replaceAll('ی', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ک', 'ك')
      .replaceAll(RegExp('[ءأإآٱا]'), '');
  return s.replaceAll(_nonArabic, '');
}

/// أسماء الحروف المقطعة كما تُنطق (الٓمٓ = ألف لام ميم).
const Map<String, String> _letterNames = {
  'لف': '', // ألف (بعد حذف الألفات تصبح «لف»)
  'لم': 'ل', // لام
  'ميم': 'م',
  'مم': 'م',
  'صد': 'ص', // صاد
  'ر': 'ر', // را
  'ري': 'ر',
  'كف': 'ك', // كاف
  'ه': 'ه', // ها
  'هي': 'ه',
  'ي': 'ي', // يا
  'عين': 'ع',
  'عن': 'ع',
  'ط': 'ط', // طا
  'سين': 'س',
  'سن': 'س',
  'ح': 'ح', // حا
  'قف': 'ق', // قاف
  'نون': 'ن',
  'نن': 'ن',
};

String? _lettersFromNames(List<String> skeletons) {
  final b = StringBuffer();
  for (final s in skeletons) {
    final l = _letterNames[s];
    if (l == null) return null;
    b.write(l);
  }
  return b.toString();
}

int _levenshtein(String a, String b, int maxDist) {
  final la = a.length, lb = b.length;
  if ((la - lb).abs() > maxDist) return maxDist + 1;
  var prev = List<int>.generate(lb + 1, (j) => j);
  var cur = List<int>.filled(lb + 1, 0);
  for (var i = 1; i <= la; i++) {
    cur[0] = i;
    var rowMin = cur[0];
    for (var j = 1; j <= lb; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cur[j] = math.min(
        math.min(prev[j] + 1, cur[j - 1] + 1),
        prev[j - 1] + cost,
      );
      if (cur[j] < rowMin) rowMin = cur[j];
    }
    if (rowMin > maxDist) return maxDist + 1;
    final t = prev;
    prev = cur;
    cur = t;
  }
  return prev[lb];
}

/// هل هيكلا الكلمتين متطابقان بما يكفي (مع سماح بفرق حرف للكلمات الطويلة).
bool skeletonsMatch(String expected, String spoken) {
  if (expected == spoken) return true;
  if (expected.isEmpty || spoken.isEmpty) return false;
  final len = math.max(expected.length, spoken.length);
  if (len <= 3) return false;
  final tolerance = len >= 8 ? 2 : 1;
  return _levenshtein(expected, spoken, tolerance) <= tolerance;
}

// ───────────────────────── المطابقة (محاذاة) ─────────────────────────

/// كلمة متوقعة من الصفحة مع موقعها في الآية (بنفس فهرسة العرض).
class ExpectedWord {
  const ExpectedWord({
    required this.verseNumber,
    required this.indexInVerse,
    required this.text,
    required this.skeleton,
  });
  final int verseNumber;
  final int indexInVerse;
  final String text;
  final String skeleton;
}

/// تقسيم آيات الصفحة إلى كلمات قابلة للمطابقة.
/// الفهرسة تطابق تقسيم العرض (`\S+`) فتُلوَّن/تُكشف الكلمة الصحيحة على الصفحة.
List<ExpectedWord> buildExpectedWords(
  List<({int number, String text})> verses,
) {
  final out = <ExpectedWord>[];
  final token = RegExp(r'\S+');
  for (final v in verses) {
    var idx = 0;
    for (final m in token.allMatches(v.text)) {
      final sk = wordSkeleton(m.group(0)!);
      if (sk.isNotEmpty) {
        out.add(
          ExpectedWord(
            verseNumber: v.number,
            indexInVerse: idx,
            text: m.group(0)!,
            skeleton: sk,
          ),
        );
      }
      idx++;
    }
  }
  return out;
}

/// خطأ في التلاوة لعرضه في النتيجة.
class RecitationMistake {
  const RecitationMistake({
    required this.status,
    required this.expected,
    this.spoken,
  });
  final WordStatus status; // wrong أو missing
  final ExpectedWord expected;
  final String? spoken;
}

/// نتيجة محاذاة التلاوة مع كلمات الصفحة.
class RecitationAlignment {
  const RecitationAlignment({
    required this.statuses,
    required this.progress,
    required this.extraWords,
    required this.spokenForWrong,
  });

  /// حالة كل كلمة متوقعة (pending للكلمات التي لم تُقرأ بعد).
  final List<WordStatus> statuses;

  /// عدد الكلمات المتوقعة التي وصل إليها القارئ (مؤشر التقدّم).
  final int progress;

  /// كلمات زائدة قالها القارئ وليست في النص.
  final List<String> extraWords;

  /// ما قاله القارئ مكان الكلمة الخاطئة (فهرس الكلمة → المنطوق).
  final Map<int, String> spokenForWrong;

  static const empty = RecitationAlignment(
    statuses: [],
    progress: 0,
    extraWords: [],
    spokenForWrong: {},
  );

  int count(WordStatus s) => statuses.where((e) => e == s).length;
  int get correct => count(WordStatus.correct);
  int get wrong => count(WordStatus.wrong);
  int get missing => count(WordStatus.missing);
  int get errors => wrong + missing;
}

/// محاذاة النص المنطوق مع كلمات الصفحة (برمجة ديناميكية):
/// تطابق = 0، استبدال/نقص/زيادة = 1، ونهاية الصفحة غير المقروءة مجانية
/// (فالقارئ قد يكون في منتصف الصفحة). تدعم دمج كلمتين منطوقتين لكلمة واحدة
/// (يَٰٓأَيُّهَا = يا أيها) وأسماء الحروف المقطعة (الٓمٓ = ألف لام ميم).
///
/// [live]: أثناء التسجيل لا تُعدّ آخر كلمة خطأً بعد (قد تكون نتيجة جزئية لم تكتمل).
RecitationAlignment alignRecitation(
  List<ExpectedWord> expected,
  String spokenText, {
  bool live = false,
}) {
  final spokenRaw = spokenText.split(_ws).where((w) => w.isNotEmpty).toList();
  final spoken = <String>[];
  final spokenOrig = <String>[];
  for (final w in spokenRaw) {
    final sk = wordSkeleton(w);
    if (sk.isEmpty) continue;
    spoken.add(sk);
    spokenOrig.add(w);
  }
  final n = expected.length;
  final m = spoken.length;
  if (n == 0) return RecitationAlignment.empty;
  if (m == 0) {
    return RecitationAlignment(
      statuses: List.filled(n, WordStatus.pending),
      progress: 0,
      extraWords: const [],
      spokenForWrong: const {},
    );
  }

  final w = m + 1;
  final cost = Int32List((n + 1) * w);
  // 0 تطابق، 1 استبدال، 2 نقص، 3 زيادة، 6 كلمتان متوقعتان = كلمة منطوقة، 10+k دمج k كلمات منطوقة
  final op = Uint8List((n + 1) * w);
  for (var j = 1; j <= m; j++) {
    cost[j] = j;
    op[j] = 3;
  }
  for (var i = 1; i <= n; i++) {
    cost[i * w] = i;
    op[i * w] = 2;
  }

  final exSk = [for (final e in expected) e.skeleton];
  for (var i = 1; i <= n; i++) {
    final e = exSk[i - 1];
    for (var j = 1; j <= m; j++) {
      final match = skeletonsMatch(e, spoken[j - 1]);
      var best = cost[(i - 1) * w + j - 1] + (match ? 0 : 1);
      var bop = match ? 0 : 1;
      final up = cost[(i - 1) * w + j] + 1;
      if (up < best) {
        best = up;
        bop = 2;
      }
      final left = cost[i * w + j - 1] + 1;
      if (left < best) {
        best = left;
        bop = 3;
      }
      // دمج 2..5 كلمات منطوقة في كلمة واحدة (يا أيها، أسماء الحروف المقطعة).
      for (var k = 2; k <= 5 && k <= j; k++) {
        final prevCost = cost[(i - 1) * w + j - k];
        if (best <= prevCost) continue;
        final parts = spoken.sublist(j - k, j);
        final ok =
            (k <= 3 && skeletonsMatch(e, parts.join())) ||
            _lettersFromNames(parts) == e;
        if (ok) {
          best = prevCost;
          bop = 10 + k;
        }
      }
      if (i >= 2 && best > cost[(i - 2) * w + j - 1]) {
        if (skeletonsMatch(exSk[i - 2] + e, spoken[j - 1])) {
          best = cost[(i - 2) * w + j - 1];
          bop = 6;
        }
      }
      cost[i * w + j] = best;
      op[i * w + j] = bop;
    }
  }

  // نهاية الصفحة غير المقروءة مجانية: نختار أبعد i بأقل تكلفة.
  var endI = 0;
  var endCost = cost[m];
  for (var i = 1; i <= n; i++) {
    final c = cost[i * w + m];
    if (c <= endCost) {
      endCost = c;
      endI = i;
    }
  }

  final statuses = List<WordStatus>.filled(n, WordStatus.pending);
  final extras = <String>[];
  final spokenForWrong = <int, String>{};
  var i = endI, j = m;
  while (i > 0 || j > 0) {
    final o = op[i * w + j];
    switch (o) {
      case 0:
        statuses[i - 1] = WordStatus.correct;
        i--;
        j--;
      case 1:
        statuses[i - 1] = WordStatus.wrong;
        spokenForWrong[i - 1] = spokenOrig[j - 1];
        i--;
        j--;
      case 2:
        statuses[i - 1] = WordStatus.missing;
        i--;
      case 3:
        extras.add(spokenOrig[j - 1]);
        j--;
      case 12:
      case 13:
      case 14:
      case 15:
        statuses[i - 1] = WordStatus.correct;
        i--;
        j -= o - 10;
      case 6:
        statuses[i - 1] = WordStatus.correct;
        statuses[i - 2] = WordStatus.correct;
        i -= 2;
        j--;
    }
  }

  // أثناء التسجيل: آخر كلمة قد تكون جزئية — لا نحكم عليها بعد.
  if (live && endI > 0 && statuses[endI - 1] == WordStatus.wrong) {
    statuses[endI - 1] = WordStatus.pending;
    spokenForWrong.remove(endI - 1);
  }

  return RecitationAlignment(
    statuses: statuses,
    progress: endI,
    extraWords: extras.reversed.toList(),
    spokenForWrong: spokenForWrong,
  );
}

// ───────────────────────── التعرف على الكلام ─────────────────────────

/// خدمة الاستماع المتواصل للتلاوة.
/// أندرويد يوقف التعرف بعد صمت قصير، لذا نعيد التشغيل تلقائياً ونجمع النص عبر الجلسات.
class ReadingCheckService {
  ReadingCheckService._();
  static final ReadingCheckService instance = ReadingCheckService._();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  String? _localeId;

  bool _active = false;
  bool get isListening => _active;

  /// مستوى الصوت الحالي (لتحريك مؤشر الميكروفون).
  final ValueNotifier<double> soundLevel = ValueNotifier(0);

  String _accumulated = '';
  String _session = '';
  int _sessionSkipWords = 0;
  void Function(String text)? _onText;
  void Function(String message)? _onFatal;
  Timer? _restartTimer;
  bool? _wasMuted;

  Future<bool> _ensureInit() async {
    if (_initialized) return true;
    _initialized = await _speech.initialize(
      onError: _handleError,
      onStatus: _handleStatus,
    );
    if (_initialized) {
      try {
        final locales = await _speech.locales();
        final ar = locales
            .where((l) => l.localeId.toLowerCase().startsWith('ar'))
            .toList();
        String? pick(String id) {
          for (final l in ar) {
            if (l.localeId.replaceAll('-', '_').toLowerCase() == id)
              return l.localeId;
          }
          return null;
        }

        _localeId =
            pick('ar_sa') ??
            pick('ar_eg') ??
            pick('ar_jo') ??
            (ar.isNotEmpty ? ar.first.localeId : 'ar-SA');
      } catch (_) {
        _localeId = 'ar-SA';
      }
    }
    return _initialized;
  }

  /// بدء الاستماع. يُستدعى [onText] بالنص الكامل المتراكم مع كل نتيجة.
  Future<bool> start({
    required void Function(String text) onText,
    void Function(String message)? onFatalError,
  }) async {
    if (_active) return true;
    if (!await _ensureInit()) {
      onFatalError?.call(
        Platform.isIOS
            ? 'اسمح لمُنادٍ بالميكروفون والتعرف على الكلام من إعدادات الآيفون ثم حاول مجدداً.'
            : 'التعرف على الكلام غير متاح على هذا الجهاز. ثبّت تطبيق Google أو فعّل خدمة التعرف على الكلام.',
      );
      return false;
    }
    _speech.statusListener = _handleStatus;
    _speech.errorListener = _handleError;
    _onText = onText;
    _onFatal = onFatalError;
    _accumulated = '';
    _session = '';
    _sessionSkipWords = 0;
    _active = true;
    // كتم نغمة بدء/إيقاف التعرف المتكررة في أندرويد.
    if (Platform.isAndroid) {
      try {
        _wasMuted = await VolumeController.instance.isMuted();
        await VolumeController.instance.setMute(true);
      } catch (_) {}
    }
    await _listen();
    return true;
  }

  /// مسح النص المتراكم (عند الانتقال لصفحة جديدة) مع الاستمرار في الاستماع.
  void resetTranscript() {
    _accumulated = '';
    _sessionSkipWords = _session.split(_ws).where((w) => w.isNotEmpty).length;
  }

  Future<void> _listen() async {
    if (!_active) return;
    _session = '';
    _sessionSkipWords = 0;
    try {
      await _speech.listen(
        onResult: _handleResult,
        localeId: _localeId,
        listenFor: const Duration(minutes: 10),
        pauseFor: const Duration(seconds: 30),
        onSoundLevelChange: (l) => soundLevel.value = l,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          autoPunctuation: false,
          enableHapticFeedback: false,
        ),
      );
    } catch (_) {
      _scheduleRestart(const Duration(milliseconds: 600));
    }
  }

  void _handleResult(SpeechRecognitionResult r) {
    if (!_active) return;
    final words = r.recognizedWords
        .split(_ws)
        .where((w) => w.isNotEmpty)
        .toList();
    final fresh = words.length > _sessionSkipWords
        ? words.sublist(_sessionSkipWords)
        : <String>[];
    _session = words.join(' ');
    final sessionText = fresh.join(' ');
    if (r.finalResult) {
      _accumulated = '$_accumulated $sessionText'.trim();
      _session = '';
      _sessionSkipWords = 0;
      _onText?.call(_accumulated);
    } else {
      _onText?.call('$_accumulated $sessionText'.trim());
    }
  }

  void _handleStatus(String status) {
    if (!_active) return;
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      // حفظ النتيجة الجزئية الأخيرة إن لم تصل نتيجة نهائية.
      if (_session.isNotEmpty) {
        final words = _session.split(_ws).where((w) => w.isNotEmpty).toList();
        if (words.length > _sessionSkipWords) {
          _accumulated =
              '$_accumulated ${words.sublist(_sessionSkipWords).join(' ')}'
                  .trim();
        }
        _session = '';
        _sessionSkipWords = 0;
        _onText?.call(_accumulated);
      }
      soundLevel.value = 0;
      _scheduleRestart(const Duration(milliseconds: 150));
    }
  }

  void _handleError(SpeechRecognitionError e) {
    if (!_active) return;
    if (e.errorMsg == 'error_permission' ||
        e.errorMsg == 'error_insufficient_permissions') {
      _onFatal?.call('صلاحية الميكروفون مرفوضة');
      stop();
      return;
    }
    if (e.errorMsg == 'error_language_not_supported' ||
        e.errorMsg == 'error_language_unavailable') {
      _onFatal?.call(
        'اللغة العربية غير مثبتة في خدمة التعرف على الكلام. ثبّتها من إعدادات Google ← الصوت.',
      );
      stop();
      return;
    }
    // no_match / speech_timeout / busy / client: نعيد المحاولة.
    _scheduleRestart(
      Duration(milliseconds: e.errorMsg == 'error_busy' ? 700 : 250),
    );
  }

  void _scheduleRestart(Duration delay) {
    _restartTimer?.cancel();
    _restartTimer = Timer(delay, () async {
      if (!_active || _speech.isListening) return;
      await _listen();
    });
  }

  /// إيقاف الاستماع وإرجاع النص النهائي المتراكم.
  Future<String> stop() async {
    if (!_active) return _accumulated;
    _active = false;
    _restartTimer?.cancel();
    if (_session.isNotEmpty) {
      final words = _session.split(_ws).where((w) => w.isNotEmpty).toList();
      if (words.length > _sessionSkipWords) {
        _accumulated =
            '$_accumulated ${words.sublist(_sessionSkipWords).join(' ')}'
                .trim();
      }
      _session = '';
    }
    try {
      await _speech.stop();
    } catch (_) {}
    soundLevel.value = 0;
    if (Platform.isAndroid) {
      try {
        if (_wasMuted != true) await VolumeController.instance.setMute(false);
      } catch (_) {}
    }
    _onText = null;
    _onFatal = null;
    return _accumulated;
  }
}
