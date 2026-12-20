import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/l10n/tr_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/juz_data.dart';
import '../../data/quran_bookmarks.dart';
import '../../data/quran_page_position_datasource.dart';
import '../../data/quran_repository.dart';
import '../../data/reading_check_service.dart'
    show
        ExpectedWord,
        ReadingCheckService,
        ReadingScoreMethod,
        RecitationAlignment,
        RecitationMistake,
        WordStatus,
        alignRecitation,
        buildExpectedWords;
import '../../data/surahs_data.dart';
import '../../data/quran_recitation_service.dart';
import '../../data/tafsir_repository.dart';
import '../../data/tajweed_repository.dart';
import '../widgets/mushaf_frame_painter.dart';
import '../widgets/mushaf_loading_skeleton.dart';

/// عدد الآيات في كل صفحة — أكبر عدد لملء الصفحة مع بقاء النص مقروءاً.
const int _versesPerPage = 20;

/// أقصى آيات في الصفحة الأولى (لترك مساحة للعنوان والبسملة).
const int _maxVersesOnFirstPage = 14;

/// تحويل الرقم إلى أرقام عربية (٠١٢٣٤٥٦٧٨٩).
/// يحوّل علامات التنوين المفتوح من ترميز مجمع الملك فهد إلى رموز يونيكود القياسية
/// التي يرسمها خط أميري قرآن (حرف مقابل حرف، فلا تتغير مواضع التجويد).
String mushafDisplayText(String text) => text
    .replaceAll('\u0657', '\u08F0') // تنوين فتح مفتوح
    .replaceAll('\u065E', '\u08F1') // تنوين ضم مفتوح
    .replaceAll('\u0656', '\u08F2'); // تنوين كسر مفتوح

String _toArabicNumeral(int n) {
  const arabicNumerals = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => arabicNumerals[int.parse(c)]).join();
}

/// قارئ السورة — صفحة مصحف كاملة مع حدود مطرزة.
class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.positionDatasource,
    this.initialVerse,
    this.recitePortion,
  });

  final SurahInfo surah;
  final QuranPagePositionDatasource? positionDatasource;

  /// الآية التي تُفتح عليها السورة (من علامة أو جزء)، بدل آخر صفحة محفوظة.
  final int? initialVerse;

  /// تسميع آيات محددة من خطة الحفظ (من، إلى): تبدأ مخفية ويقتصر التسميع عليها.
  final (int, int)? recitePortion;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  List<QuranVerse> _verses = [];
  bool _loading = true;
  String? _error;
  int _currentPage = 0;

  /// نطاقات الآيات لكل صفحة (بداية، نهاية) محسوبة بقياس النص الفعلي على حجم الشاشة.
  /// قبل أول قياس نستخدم التقسيم الثابت القديم.
  List<(int, int)>? _pageRanges;
  Size? _pagedSize;

  /// رقم الآية التي يتم تظليلها حاليا عند فتح قائمة الإجراءات (long-press / tap).
  int? _verseMenuHighlightVerseNumber;
  late PageController _pageController;

  /// صفحة التحقق الأخيرة وأخطاء القراءة (رقم الآية → مجموعة indices الكلمات الخاطئة).
  int? _readingCheckPageIndex;
  Map<int, Set<int>>? _readingErrorWordIndices;

  /// التسميع بالميكروفون.
  bool _reciting = false;
  int? _recitePage;
  List<ExpectedWord> _expected = const [];
  RecitationAlignment _alignment = RecitationAlignment.empty;
  String _spokenTail = '';
  bool _advancing = false;
  _RecitationSession? _session;

  /// طريقة احتساب نتيجة التسميع (صارم أو نسبة مئوية).
  ReadingScoreMethod _readingCheckScoreMethod = ReadingScoreMethod.strict;

  /// وضع الحفظ: إخفاء الآيات وإظهار الكلمات متتابعة مع التلاوة.
  late bool _hideVersesDuringRecording = widget.recitePortion != null;

  QuranBookmarks? _bookmarkStore;
  Set<int> _bookmarked = const {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _bookmarkStore = QuranBookmarks(prefs);
        _bookmarked = _bookmarkStore!.ayahsOf(widget.surah.number);
      });
    });
    _pageController = PageController();
    _loadVerses();
  }

  @override
  void dispose() {
    if (_reciting) ReadingCheckService.instance.stop();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadVerses() async {
    try {
      final list = await QuranRepository.instance.getVerses(
        widget.surah.number,
      );
      await TajweedRepository.instance.loadSurah(widget.surah.number);
      if (mounted) {
        setState(() {
          _verses = list;
          _loading = false;
        });
        final target = widget.recitePortion?.$1 ?? widget.initialVerse;
        if (target != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToVerse(target));
          return;
        }
        // استعادة آخر صفحة محفوظة لهذه السورة
        final ds = widget.positionDatasource;
        if (ds != null) {
          final savedPage = ds.getSavedPageForSurah(widget.surah.number);
          if (savedPage == null) {
            // تسجيل السورة كآخر قراءة حتى لو لم تُقلب الصفحة (لزر «متابعة القراءة»).
            ds.savePosition(widget.surah.number, 0);
          } else if (savedPage > 0) {
            // عدد الصفحات المقاس يُعرف بعد أول رسم، فنتحقق منه هناك.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _pageController.hasClients && savedPage < _pageCount) {
                _pageController.jumpToPage(savedPage);
                setState(() => _currentPage = savedPage);
              }
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  /// يفتح صفحة الآية ويظللها لحظات حتى يراها القارئ.
  void _jumpToVerse(int verse) {
    if (!mounted || !_pageController.hasClients) return;
    for (var page = 0; page < _pageCount; page++) {
      if (!_versesForPage(page).any((v) => v.number == verse)) continue;
      if (page != _currentPage) _pageController.jumpToPage(page);
      widget.positionDatasource?.savePosition(widget.surah.number, page);
      setState(() {
        _currentPage = page;
        _verseMenuHighlightVerseNumber = verse;
      });
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted && _verseMenuHighlightVerseNumber == verse) {
          setState(() => _verseMenuHighlightVerseNumber = null);
        }
      });
      return;
    }
  }

  Future<void> _toggleBookmark(int verse) async {
    final store = _bookmarkStore;
    if (store == null) return;
    await store.toggle(widget.surah.number, verse);
    if (mounted) setState(() => _bookmarked = store.ayahsOf(widget.surah.number));
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
      // إخفاء تمييز الأخطاء عند تغيير الصفحة
      _readingErrorWordIndices = null;
      _readingCheckPageIndex = null;
      _verseMenuHighlightVerseNumber = null;
      if (_reciting && _recitePage != index) _switchRecitationPage(index);
    });
    widget.positionDatasource?.savePosition(widget.surah.number, index);
  }

  void _openTafsirSheet(
    BuildContext context,
    MediaQueryData media,
    Color inkColor,
  ) {
    final versesOnPage = _versesForPage(_currentPage);
    if (versesOnPage.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TafsirBottomSheet(
        surahNumber: widget.surah.number,
        surahNameAr: widget.surah.nameAr,
        verseNumbers: versesOnPage.map((v) => v.number).toList(),
        inkColor: inkColor,
      ),
    );
  }

  void _openTafsirForVerse({
    required BuildContext context,
    required int verseNumber,
    required Color inkColor,
    String? languageCode,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TafsirBottomSheet(
        surahNumber: widget.surah.number,
        surahNameAr: widget.surah.nameAr,
        verseNumbers: [verseNumber],
        inkColor: inkColor,
        languageCode: languageCode,
      ),
    );
  }

  void _showVerseActionsDialog(int verseNumber) {
    if (!mounted) return;
    setState(() => _verseMenuHighlightVerseNumber = verseNumber);

    const inkColor = Color(0xFF2C2A26);
    const frameOuter = Color(0xFF8B7355);

    QuranVerse? verse;
    for (final v in _verses) {
      if (v.number == verseNumber) {
        verse = v;
        break;
      }
    }
    final verseText = verse?.text ?? '';
    final verseTitle = 'سورة ${widget.surah.nameAr} — آية $verseNumber';

    final currentLang = Localizations.localeOf(context).languageCode;
    final translationLang = currentLang == 'en' ? 'ar' : 'en';
    final service = QuranRecitationService.instance;

    showDialog<QuranReciter?>(
          context: context,
          builder: (ctx) => _VerseActionsDialogContent(
            verseNumber: verseNumber,
            verseText: verseText,
            verseTitle: verseTitle,
            inkColor: inkColor,
            frameOuter: frameOuter,
            translationLang: translationLang,
            service: service,
            isBookmarked: _bookmarked.contains(verseNumber),
            onBookmark: () {
              Navigator.of(ctx).pop();
              _toggleBookmark(verseNumber);
            },
            onTafsir: () {
              Navigator.of(ctx).pop();
              _openTafsirForVerse(
                context: context,
                verseNumber: verseNumber,
                inkColor: inkColor,
              );
            },
            onTafsirTranslation: () {
              Navigator.of(ctx).pop();
              _openTafsirForVerse(
                context: context,
                verseNumber: verseNumber,
                inkColor: inkColor,
                languageCode: translationLang,
              );
            },
            onShare: () {
              Navigator.of(ctx).pop();
              if (verseText.trim().isNotEmpty) {
                Share.share(verseText, subject: verseTitle);
              }
            },
          ),
        )
        .then((selectedReciter) {
          if (!mounted || selectedReciter == null) return;
          _playVerseWithReciter(verseNumber, selectedReciter);
        })
        .whenComplete(() {
          // إزالة التظليل بعد إغلاق الحوار فقط.
          if (!mounted) return;
          setState(() => _verseMenuHighlightVerseNumber = null);
        });
  }

  /// تشغيل الآية بالقارئ المختار — يُستدعى بعد إغلاق الحوار فقط.
  Future<void> _playVerseWithReciter(
    int verseNumber,
    QuranReciter reciter,
  ) async {
    final surahNum = widget.surah.number;
    await QuranRecitationService.instance.setSelectedReciterId(reciter.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('جاري تشغيل الآية $verseNumber — ${reciter.nameAr}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
    try {
      await QuranRecitationService.instance.playVerse(
        surahNum,
        verseNumber,
        reciter: reciter.id,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تشغيل الآية. تحقق من الاتصال بالإنترنت.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openTajweedLegendSheet(BuildContext context, Color inkColor) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _TajweedLegendSheet(inkColor: inkColor),
    );
  }

  // ───────────────────────── التسميع بالميكروفون ─────────────────────────

  /// كلمات الصفحة الحالية الجاري تسميعها.
  List<ExpectedWord> _pageExpectedWords(int pageIndex) => buildExpectedWords([
    for (final v in _versesForPage(pageIndex))
      if (_inPortion(v.number)) (number: v.number, text: v.text),
  ]);

  bool _inPortion(int verse) {
    final p = widget.recitePortion;
    return p == null || (verse >= p.$1 && verse <= p.$2);
  }

  Future<void> _startRecitation() async {
    if (_reciting) return;
    final words = _pageExpectedWords(_currentPage);
    if (words.isEmpty) return;

    // على iOS يطلب محرك التعرف على الكلام إذن الميكروفون بنفسه عند البدء.
    final status = Platform.isIOS
        ? PermissionStatus.granted
        : await Permission.microphone.request();
    if (!status.isGranted) {
      _showRecitationMessage(
        status.isPermanentlyDenied
            ? 'صلاحية الميكروفون مرفوضة. فعّلها من إعدادات التطبيق.'
            : 'صلاحية الميكروفون مطلوبة للتسميع',
        action: status.isPermanentlyDenied
            ? SnackBarAction(label: 'الإعدادات', onPressed: openAppSettings)
            : null,
      );
      return;
    }

    setState(() {
      _reciting = true;
      _recitePage = _currentPage;
      _expected = words;
      _alignment = RecitationAlignment.empty;
      _spokenTail = '';
      _readingErrorWordIndices = null;
      _readingCheckPageIndex = null;
      _session = _RecitationSession();
    });

    final ok = await ReadingCheckService.instance.start(
      onText: _onSpoken,
      onFatalError: (msg) {
        if (!mounted) return;
        _showRecitationMessage(msg);
        _stopRecitation(showResult: false);
      },
    );
    if (!ok && mounted) setState(() => _reciting = false);
  }

  void _onSpoken(String text) {
    if (!mounted || !_reciting) return;
    final alignment = alignRecitation(_expected, text, live: true);
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    setState(() {
      _alignment = alignment;
      _spokenTail = words.length > 6
          ? words.sublist(words.length - 6).join(' ')
          : words.join(' ');
    });
    // اكتملت الصفحة: ننتقل تلقائياً للصفحة التالية ونكمل الاستماع.
    if (_expected.isNotEmpty && alignment.progress >= _expected.length && !_advancing) {
      _advancing = true;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted || !_reciting) return;
        _advancing = false;
        final portionDone = widget.recitePortion != null &&
            (_expected.isEmpty || _expected.last.verseNumber >= widget.recitePortion!.$2);
        if (!portionDone && _recitePage != null && _recitePage! < _pageCount - 1) {
          _pageController.animateToPage(
            _recitePage! + 1,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
          );
        } else {
          _stopRecitation();
        }
      });
    }
  }

  /// يحفظ نتيجة الصفحة الحالية في إجمالي الجلسة.
  void _commitPage(RecitationAlignment a) {
    final s = _session;
    if (s == null) return;
    for (var k = 0; k < a.progress && k < _expected.length; k++) {
      switch (a.statuses[k]) {
        case WordStatus.correct:
          s.correct++;
        case WordStatus.wrong:
          s.mistakes.add(
            RecitationMistake(
              status: WordStatus.wrong,
              expected: _expected[k],
              spoken: a.spokenForWrong[k],
            ),
          );
        case WordStatus.missing:
          s.mistakes.add(
            RecitationMistake(
              status: WordStatus.missing,
              expected: _expected[k],
            ),
          );
        case WordStatus.pending:
          break;
      }
    }
    s.extras.addAll(a.extraWords);
  }

  /// الانتقال لصفحة أخرى أثناء التسميع: نحفظ الصفحة السابقة ونبدأ الصفحة الجديدة.
  void _switchRecitationPage(int newPage) {
    _commitPage(_alignment);
    ReadingCheckService.instance.resetTranscript();
    _recitePage = newPage;
    _expected = _pageExpectedWords(newPage);
    _alignment = RecitationAlignment.empty;
    _spokenTail = '';
  }

  Future<void> _stopRecitation({bool showResult = true}) async {
    if (!_reciting) return;
    final text = await ReadingCheckService.instance.stop();
    if (!mounted) return;
    final finalAlignment = alignRecitation(_expected, text);
    _commitPage(finalAlignment);

    final marks = <int, Set<int>>{};
    for (var k = 0; k < finalAlignment.progress && k < _expected.length; k++) {
      final st = finalAlignment.statuses[k];
      if (st == WordStatus.wrong || st == WordStatus.missing) {
        marks
            .putIfAbsent(_expected[k].verseNumber, () => <int>{})
            .add(_expected[k].indexInVerse);
      }
    }
    final session = _session;
    setState(() {
      _reciting = false;
      _readingCheckPageIndex = _recitePage;
      _readingErrorWordIndices = marks.isEmpty ? null : marks;
      _recitePage = null;
      _alignment = RecitationAlignment.empty;
      _spokenTail = '';
    });
    if (!showResult || session == null) return;
    if (session.recited == 0) {
      _showRecitationMessage(
        'لم يُلتقط أي كلام. اقترب من الميكروفون وأعد المحاولة.',
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RecitationResultSheet(
        session: session,
        scoreMethod: _readingCheckScoreMethod,
        surahName: widget.surah.nameAr,
        onRetry: () {
          Navigator.of(ctx).pop();
          _startRecitation();
        },
      ),
    );
  }

  void _showRecitationMessage(String msg, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        action: action,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// عدد الآيات في الصفحة الأولى (بعد العنوان والبسملة إن وُجدت).
  int get _firstPageVerseCount {
    final withBismillah =
        QuranRepository.showBismillahForSurah(widget.surah.number) ? 1 : 0;
    final defaultFirst = _versesPerPage - 1 - withBismillah;
    // السور القصيرة تُعرض كلها في صفحة واحدة
    if (_verses.length <= _maxVersesOnFirstPage) return _verses.length;
    // الصفحة الأولى محدودة لترك مساحة كافية للعنوان والبسملة
    return defaultFirst.clamp(1, _maxVersesOnFirstPage);
  }

  int get _pageCount {
    if (_verses.isEmpty) return 1;
    if (_pageRanges != null) return _pageRanges!.length;
    final firstCount = _firstPageVerseCount;
    final rest = _verses.length - firstCount;
    if (rest <= 0) return 1;
    return 1 + (rest / _versesPerPage).ceil();
  }

  /// السورة التالية في المصحف (إن وُجدت)
  SurahInfo? get _nextSurah {
    if (widget.surah.number >= 114) return null;
    final list = surahsList.where((s) => s.number == widget.surah.number + 1);
    return list.isEmpty ? null : list.first;
  }

  void _openNextSurah(SurahInfo next) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          surah: next,
          positionDatasource: widget.positionDatasource,
        ),
      ),
    );
  }

  List<QuranVerse> _versesForPage(int pageIndex) {
    if (_verses.isEmpty) return [];
    final ranges = _pageRanges;
    if (ranges != null) {
      if (pageIndex < 0 || pageIndex >= ranges.length) return [];
      final r = ranges[pageIndex];
      return _verses.sublist(r.$1, r.$2);
    }
    final firstCount = _firstPageVerseCount;
    if (pageIndex == 0) {
      return _verses.take(firstCount).toList();
    }
    final start = firstCount + (pageIndex - 1) * _versesPerPage;
    final end = (start + _versesPerPage).clamp(0, _verses.length);
    if (start >= _verses.length) return [];
    return _verses.sublist(start, end);
  }

  /// كل الآيات مخفية، إلا ما يسبق ورد التسميع فيبقى ظاهراً ليعرف الحافظ موضعه.
  Map<int, int> _hiddenWordCounts(List<QuranVerse> verses) => {
    for (final v in verses)
      v.number: v.number < (widget.recitePortion?.$1 ?? 0) ? 1 << 20 : 0,
  };

  /// ثوابت تنسيق عصري موحّد لأيقونات قارئ السورة وصفحة الآيات.
  static const double _kIconChipRadius = 16;
  static const double _kIconChipPadding = 12;
  static const double _kBarRadius = 24;

  /// هامش محاذاة الأشرطة مع حدود منطقة المحتوى (صفحة المصحف).
  static const double _kPageMargin = 12;

  /// ارتفاع منطقة الشريط العلوي لترك مساحة تحت الأيقونات (عدم تغطية عنوان السورة).
  static const double _kTopBarHeight = 56;

  /// ارتفاع منطقة الشريط السفلي لئلا تغطي الأيقونات الآيات.
  static const double _kBottomBarHeight = 64;

  /// زر أيقونة بتنسيق عصري واحترافي — شريط قارئ السورة.
  static Widget _appBarIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color accentColor,
    bool isActive = false,
    Color? activeColor,
    double iconSize = 22,
  }) {
    final color = isActive && activeColor != null ? activeColor : accentColor;
    final bgGradient = isActive && activeColor != null
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              activeColor.withValues(alpha: 0.2),
              activeColor.withValues(alpha: 0.08),
            ],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor.withValues(alpha: 0.16),
              accentColor.withValues(alpha: 0.06),
            ],
          );
    return Material(
      color: Colors.transparent,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(_kIconChipRadius),
          splashColor: color.withValues(alpha: 0.15),
          highlightColor: color.withValues(alpha: 0.08),
          child: Container(
            padding: const EdgeInsets.all(_kIconChipPadding),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_kIconChipRadius),
              gradient: bgGradient,
              border: Border.all(
                color: color.withValues(alpha: 0.35),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, size: iconSize, color: color),
          ),
        ),
      ),
    );
  }

  /// زر أيقونة لعرض قائمة منبثقة (PopupMenuButton) بنفس التنسيق العصري.
  static Widget _appBarPopupIconButton<T>({
    required IconData icon,
    required String tooltip,
    required Color accentColor,
    required void Function(T value) onSelected,
    required List<PopupMenuEntry<T>> Function(BuildContext context) itemBuilder,
    double iconSize = 20,
  }) {
    final bgGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        accentColor.withValues(alpha: 0.16),
        accentColor.withValues(alpha: 0.06),
      ],
    );

    return Tooltip(
      message: tooltip,
      child: PopupMenuButton<T>(
        padding: EdgeInsets.zero,
        onSelected: onSelected,
        itemBuilder: itemBuilder,
        icon: Container(
          padding: const EdgeInsets.all(_kIconChipPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kIconChipRadius),
            gradient: bgGradient,
            border: Border.all(
              color: accentColor.withValues(alpha: 0.35),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: accentColor.withValues(alpha: 0.95),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final topPadding = media.padding.top;
    final bottomPadding = media.padding.bottom;

    // خلفية ورق المصحف الكريمي مع حبر داكن وزخارف
    const paperBg = Color(0xFFFBF5E6);
    const inkColor = Color(0xFF1F1B16);
    const verseNumBg = Color(0xFFE8E2D6);
    const verseNumBorder = Color(0xFF9A7B3C);
    const bismillahColor = Color(0xFF6B5B45);
    const frameOuter = Color(0xFF8B7355);
    const frameInner = Color(0xFFC4B8A8);

    final versesOnPage = _versesForPage(_currentPage);
    final int? currentJuz = versesOnPage.isNotEmpty
        ? juzNumberOf(widget.surah.number, versesOnPage.first.number)
        : null;

    // التسميع: كشف الكلمات المقروءة متتابعة، وتلوين الأخطاء بالأحمر فور حدوثها.
    Map<int, int>? readingRevealedWordCounts;
    Map<int, Set<int>>? readingErrorIndicesDuringRecording;
    Map<int, int>? readingHighlightWord;
    if (_reciting && _recitePage == _currentPage && _expected.isNotEmpty) {
      final errs = <int, Set<int>>{};
      final revealed = _hiddenWordCounts(versesOnPage);
      final progress = _alignment.progress.clamp(0, _expected.length);
      for (var k = 0; k < progress; k++) {
        final w = _expected[k];
        if (w.indexInVerse + 1 > (revealed[w.verseNumber] ?? 0)) {
          revealed[w.verseNumber] = w.indexInVerse + 1;
        }
        final st = _alignment.statuses[k];
        if (st == WordStatus.wrong || st == WordStatus.missing) {
          errs.putIfAbsent(w.verseNumber, () => <int>{}).add(w.indexInVerse);
        }
      }
      if (progress > 0) {
        final current = _expected[progress - 1];
        // الآيات السابقة تُكشف كاملة (بما فيها علامات الوقف في آخرها).
        for (final v in versesOnPage) {
          if (v.number < current.verseNumber) revealed[v.number] = 1 << 20;
        }
        readingHighlightWord = {current.verseNumber: current.indexInVerse};
      }
      readingErrorIndicesDuringRecording = errs.isEmpty ? null : errs;
      if (_hideVersesDuringRecording) readingRevealedWordCounts = revealed;
    } else if (_hideVersesDuringRecording &&
        _readingCheckPageIndex != _currentPage) {
      readingRevealedWordCounts = _hiddenWordCounts(versesOnPage);
    }

    return Scaffold(
      backgroundColor: paperBg,
      body: Stack(
        children: [
          // محتوى صفحة المصحف داخل SafeArea مع إطار داخلي واسع
          SafeArea(
            child: Padding(
              // هامش حول المصحف + علوي/سفلي إضافي لئلا تغطي الأيقونات العنوان والآيات
              padding: const EdgeInsets.fromLTRB(
                _kPageMargin,
                _kPageMargin + _kTopBarHeight,
                _kPageMargin,
                _kPageMargin + _kBottomBarHeight,
              ),
              child: _loading
                  ? const SingleChildScrollView(
                      child: Center(child: MushafLoadingSkeleton()),
                    )
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 48,
                              color: theme.colorScheme.error,
                            ),
                            const SizedBox(height: 16),
                            Text(_error!, textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    )
                  : LayoutBuilder(builder: (context, constraints) {
                      final size = constraints.biggest;
                      if (_pagedSize != size && _verses.isNotEmpty) {
                        _pagedSize = size;
                        _pageRanges = _MushafPage.paginate(
                          _verses,
                          size,
                          hasBismillah: QuranRepository.showBismillahForSurah(widget.surah.number),
                          hasNextSurah: _nextSurah != null,
                        );
                        if (_currentPage >= _pageRanges!.length) {
                          _currentPage = _pageRanges!.length - 1;
                        }
                        // شريط رقم الصفحة رُسم قبل هذا القياس، فنحدّثه بالعدد الفعلي.
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() {});
                        });
                      }
                      return PageView.builder(
                      controller: _pageController,
                      onPageChanged: _onPageChanged,
                      itemCount: _pageCount,
                      itemBuilder: (context, pageIndex) {
                        final isLastPage = pageIndex == _pageCount - 1;
                        return _MushafPage(
                          surah: widget.surah,
                          verses: _versesForPage(pageIndex),
                          pageIndex: pageIndex,
                          isFirstPage: pageIndex == 0,
                          isLastPage: isLastPage,
                          nextSurah: isLastPage ? _nextSurah : null,
                          onOpenNextSurah: isLastPage && _nextSurah != null
                              ? _openNextSurah
                              : null,
                          onVerseActions: _showVerseActionsDialog,
                          bookmarked: _bookmarked,
                          verseMenuHighlightVerseNumber:
                              pageIndex == _currentPage
                              ? _verseMenuHighlightVerseNumber
                              : null,
                          isDark: false,
                          paperBg: paperBg,
                          inkColor: inkColor,
                          verseNumBg: verseNumBg,
                          verseNumBorder: verseNumBorder,
                          bismillahColor: bismillahColor,
                          frameOuter: frameOuter,
                          frameInner: frameInner,
                          readingErrorWordIndices:
                              pageIndex == _currentPage &&
                                  readingErrorIndicesDuringRecording != null
                              ? readingErrorIndicesDuringRecording
                              : (pageIndex == _readingCheckPageIndex
                                    ? _readingErrorWordIndices
                                    : null),
                          readingRevealedWordCounts: pageIndex == _currentPage
                              ? readingRevealedWordCounts
                              : null,
                          readingHighlightWord: pageIndex == _currentPage
                              ? readingHighlightWord
                              : null,
                        );
                      },
                    );
                    }),
            ),
          ),
          // زر الرجوع — محاذي مع هامش صفحة المصحف
          Positioned(
            top: topPadding + _kPageMargin,
            left: media.padding.left + _kPageMargin,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_kBarRadius),
                color: paperBg.withValues(alpha: 0.92),
                border: Border.all(
                  color: frameOuter.withValues(alpha: 0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: frameOuter.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _appBarIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'رجوع',
                onTap: () => Navigator.of(context).pop(),
                accentColor: frameOuter,
                iconSize: 22,
              ),
            ),
          ),
          if (!_loading && _error == null)
            Positioned(
              top: topPadding + _kPageMargin,
              right: media.padding.right + _kPageMargin,
              // لا يمتد تحت زر الرجوع: يصغر قليلاً مع أسماء السور الطويلة.
              left: media.padding.left + _kPageMargin + 68,
              child: Align(
                alignment: Alignment.topRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_kBarRadius),
                  color: paperBg.withValues(alpha: 0.92),
                  border: Border.all(
                    color: frameOuter.withValues(alpha: 0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: frameOuter.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _appBarIconButton(
                      icon: Icons.palette_rounded,
                      tooltip: AppLocalizations.of(context)!.quranTajweedColors,
                      onTap: () => _openTajweedLegendSheet(context, frameOuter),
                      accentColor: frameOuter,
                    ),
                    const SizedBox(width: 12),
                    _appBarIconButton(
                      icon: Icons.auto_stories_rounded,
                      tooltip: AppLocalizations.of(context)!.quranTafsir,
                      onTap: () => _openTafsirSheet(context, media, frameOuter),
                      accentColor: frameOuter,
                    ),
                    if (currentJuz != null) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(_kIconChipRadius),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              frameOuter.withValues(alpha: 0.18),
                              frameOuter.withValues(alpha: 0.08),
                            ],
                          ),
                          border: Border.all(
                            color: frameOuter.withValues(alpha: 0.35),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: frameOuter.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.segment_rounded,
                              size: 18,
                              color: frameOuter,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'الجزء ${_toArabicNumeral(currentJuz)}',
                              style: TextStyle(
                                fontFamily: 'AmiriQuran',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: frameOuter,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_kIconChipRadius),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            frameOuter.withValues(alpha: 0.14),
                            frameOuter.withValues(alpha: 0.06),
                          ],
                        ),
                        border: Border.all(
                          color: frameOuter.withValues(alpha: 0.3),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 18,
                            color: frameOuter,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'سورة ${widget.surah.nameAr}',
                            style: TextStyle(
                              fontFamily: 'AmiriQuran',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: inkColor,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
                ),
              ),
            ),
          // شريط «جاري التشغيل» — يظهر على صفحة الآيات عند تشغيل تلاوة ولا يخرج المستخدم منها
          if (!_loading && _error == null)
            Positioned(
              left: media.padding.left + _kPageMargin,
              right: media.padding.right + _kPageMargin,
              bottom: bottomPadding + _kPageMargin + 72,
              child:
                  ValueListenableBuilder<
                    ({bool isPlaying, int? surah, int? verse})
                  >(
                    valueListenable: QuranRecitationService.instance.playState,
                    builder: (context, state, _) {
                      final isPlayingHere =
                          !_reciting &&
                          state.isPlaying &&
                          state.surah == widget.surah.number &&
                          state.verse != null;
                      if (!isPlayingHere) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(_kBarRadius),
                          color: paperBg.withValues(alpha: 0.98),
                          border: Border.all(
                            color: frameOuter.withValues(alpha: 0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: frameOuter.withValues(alpha: 0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: Row(
                            children: [
                              Icon(
                                Icons.graphic_eq_rounded,
                                color: frameOuter,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'جاري تشغيل الآية ${_toArabicNumeral(state.verse!)}',
                                  style: TextStyle(
                                    fontFamily: 'AmiriQuran',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: inkColor,
                                  ),
                                ),
                              ),
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () =>
                                      QuranRecitationService.instance.stop(),
                                  borderRadius: BorderRadius.circular(
                                    _kIconChipRadius,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Icon(
                                      Icons.stop_rounded,
                                      color: frameOuter,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),
          // لوحة التسميع الحيّة — فوق الشريط السفلي ولا تغطي الآيات
          if (!_loading && _error == null && _reciting)
            Positioned(
              left: media.padding.left + _kPageMargin,
              right: media.padding.right + _kPageMargin,
              bottom: bottomPadding + _kPageMargin + 76,
              child: _LiveRecitationPanel(
                progress: _alignment.progress,
                total: _expected.length,
                errors: _alignment.errors,
                spokenTail: _spokenTail,
                hidden: _hideVersesDuringRecording,
              ),
            ),
          // الشريط السفلي: إخفاء الآيات | رقم الصفحة | طريقة الاحتساب | الميكروفون
          if (!_loading && _error == null)
            Positioned(
              left: media.padding.left + _kPageMargin,
              right: media.padding.right + _kPageMargin,
              bottom: bottomPadding + _kPageMargin,
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_kBarRadius),
                  color: paperBg.withValues(alpha: 0.97),
                  border: Border.all(color: frameOuter.withValues(alpha: 0.22)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(
                    children: [
                      _appBarIconButton(
                        icon: _hideVersesDuringRecording
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        tooltip: _hideVersesDuringRecording
                            ? 'إظهار الآيات'
                            : 'إخفاء الآيات للتسميع',
                        onTap: () => setState(
                          () => _hideVersesDuringRecording =
                              !_hideVersesDuringRecording,
                        ),
                        accentColor: frameOuter,
                        isActive: _hideVersesDuringRecording,
                        activeColor: const Color(0xFF6B4F2A),
                        iconSize: 20,
                      ),
                      const SizedBox(width: 8),
                      _appBarPopupIconButton<ReadingScoreMethod>(
                        icon: Icons.tune_rounded,
                        tooltip: 'طريقة الاحتساب',
                        accentColor: frameOuter,
                        onSelected: (v) =>
                            setState(() => _readingCheckScoreMethod = v),
                        itemBuilder: (context) => [
                          CheckedPopupMenuItem(
                            value: ReadingScoreMethod.strict,
                            checked:
                                _readingCheckScoreMethod ==
                                ReadingScoreMethod.strict,
                            child: const Text('صارم — بلا أي خطأ'),
                          ),
                          CheckedPopupMenuItem(
                            value: ReadingScoreMethod.percentage,
                            checked:
                                _readingCheckScoreMethod ==
                                ReadingScoreMethod.percentage,
                            child: const Text('نسبة ٨٥٪'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${_toArabicNumeral(_currentPage + 1)} / ${_toArabicNumeral(_pageCount)}',
                              style: TextStyle(
                                fontFamily: 'AmiriQuran',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: inkColor.withValues(alpha: 0.9),
                              ),
                            ),
                            Text(
                              _hideVersesDuringRecording ? 'وضع الحفظ' : 'صفحة',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: inkColor.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _MicButton(
                        active: _reciting,
                        onTap: () =>
                            _reciting ? _stopRecitation() : _startRecitation(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// حوار إجراءات الآية: قائمة الخيارات أو قائمة القراء داخل نفس الحوار (pop مرة واحدة فقط).
class _VerseActionsDialogContent extends StatefulWidget {
  const _VerseActionsDialogContent({
    required this.verseNumber,
    required this.verseText,
    required this.verseTitle,
    required this.inkColor,
    required this.frameOuter,
    required this.translationLang,
    required this.service,
    required this.isBookmarked,
    required this.onBookmark,
    required this.onTafsir,
    required this.onTafsirTranslation,
    required this.onShare,
  });

  final int verseNumber;
  final String verseText;
  final String verseTitle;
  final Color inkColor;
  final Color frameOuter;
  final String translationLang;
  final QuranRecitationService service;
  final bool isBookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onTafsir;
  final VoidCallback onTafsirTranslation;
  final VoidCallback onShare;

  @override
  State<_VerseActionsDialogContent> createState() =>
      _VerseActionsDialogContentState();
}

class _VerseActionsDialogContentState
    extends State<_VerseActionsDialogContent> {
  bool _showReciters = false;

  @override
  Widget build(BuildContext context) {
    final inkColor = widget.inkColor;
    final frameOuter = widget.frameOuter;

    if (_showReciters) {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 320,
          height: MediaQuery.sizeOf(context).height * 0.5,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: frameOuter.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 18,
                    color: frameOuter,
                  ),
                  title: Text(
                    trText(context, 'اختر القارئ', 'Choose a reciter'),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  onTap: () => setState(() => _showReciters = false),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: kQuranReciters.length,
                    itemBuilder: (_, index) {
                      final reciter = kQuranReciters[index];
                      final isSelected =
                          widget.service.selectedReciterId == reciter.id;
                      return ListTile(
                        leading: Icon(
                          isSelected
                              ? Icons.check_circle_rounded
                              : Icons.volume_up_rounded,
                          color: isSelected
                              ? frameOuter
                              : inkColor.withValues(alpha: 0.6),
                          size: 24,
                        ),
                        title: Text(
                          reciter.nameAr,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: inkColor,
                          ),
                        ),
                        onTap: () => Navigator.of(context).pop(reciter),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget item({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            textDirection: TextDirection.rtl,
            children: [
              Icon(icon, color: inkColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: inkColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: frameOuter.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              item(
                icon: widget.isBookmarked
                    ? Icons.bookmark_remove_rounded
                    : Icons.bookmark_add_rounded,
                label: widget.isBookmarked
                    ? trText(context, 'إزالة العلامة', 'Remove bookmark')
                    : trText(context, 'إضافة علامة', 'Add bookmark'),
                onTap: widget.onBookmark,
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.menu_book_rounded,
                label: trText(context, 'تفسير', 'Tafsir'),
                onTap: widget.onTafsir,
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.translate_rounded,
                label: trText(context, 'ترجمة', 'Translation'),
                onTap: widget.onTafsirTranslation,
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.volume_up_rounded,
                label: trText(context, 'الاستماع للآيات', 'Listen'),
                onTap: () => setState(() => _showReciters = true),
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.share_rounded,
                label: trText(context, 'مشاركة', 'Share'),
                onTap: () {
                  widget.onShare();
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// لوحة تحقق من القراءة بالذكاء الاصطناعي — تسجيل الصوت ومقارنة النص.
/// إجمالي نتيجة جلسة التسميع (قد تمتد لعدة صفحات).
class _RecitationSession {
  int correct = 0;
  final List<RecitationMistake> mistakes = [];
  final List<String> extras = [];

  int get wrong => mistakes.where((m) => m.status == WordStatus.wrong).length;
  int get missing =>
      mistakes.where((m) => m.status == WordStatus.missing).length;
  int get recited => correct + mistakes.length;
  double get score => recited == 0 ? 0 : correct / recited;

  bool passed(ReadingScoreMethod method) => switch (method) {
    ReadingScoreMethod.strict => mistakes.isEmpty && recited > 0,
    ReadingScoreMethod.percentage => score >= 0.85,
  };
}

const Color _kGold = Color(0xFFB08D57);
const Color _kInk = Color(0xFF2C2A26);
const Color _kPaper = Color(0xFFF7F1E6);
const Color _kOk = Color(0xFF2E7D5B);

/// لوحة التسميع الحيّة — تظهر فوق الشريط السفلي ولا تغطي الصفحة،
/// فيرى القارئ الكلمات تُكشف متتابعة مع تلاوته.
class _LiveRecitationPanel extends StatelessWidget {
  const _LiveRecitationPanel({
    required this.progress,
    required this.total,
    required this.errors,
    required this.spokenTail,
    required this.hidden,
  });

  final int progress;
  final int total;
  final int errors;
  final String spokenTail;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : (progress / total).clamp(0.0, 1.0);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: _kPaper.withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _kGold.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                ValueListenableBuilder<double>(
                  valueListenable: ReadingCheckService.instance.soundLevel,
                  builder: (context, level, _) {
                    // مستوى الصوت في أندرويد تقريباً من -2 إلى 10.
                    final t = ((level + 2) / 12).clamp(0.0, 1.0);
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red.withValues(alpha: 0.10 + 0.25 * t),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: 0.25 * t),
                            blurRadius: 6 + 14 * t,
                            spreadRadius: 4 * t,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        color: Colors.red,
                        size: 22,
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hidden
                            ? 'سمّع — تظهر الكلمات مع تلاوتك'
                            : 'جارٍ الاستماع لتلاوتك…',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _kInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        spokenTail.isEmpty
                            ? 'ابدأ القراءة من أول الصفحة'
                            : spokenTail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'AmiriQuran',
                          fontSize: 14,
                          color: _kInk.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatPill(
                  text:
                      '${_toArabicNumeral(progress)}/${_toArabicNumeral(total)}',
                  color: _kGold,
                ),
                if (errors > 0) ...[
                  const SizedBox(width: 6),
                  _StatPill(
                    text: '${_toArabicNumeral(errors)} خطأ',
                    color: _readingErrorColor,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: _kGold.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation(errors > 0 ? _kGold : _kOk),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

/// زر الميكروفون الرئيسي في الشريط السفلي.
class _MicButton extends StatelessWidget {
  const _MicButton({required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.red.shade600 : _kGold;
    return Tooltip(
      message: active ? 'إيقاف التسميع' : 'تسميع بالميكروفون',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, Color.lerp(color, Colors.black, 0.25)!],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.40),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(
              active ? Icons.stop_rounded : Icons.mic_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}

/// نتيجة التسميع: الدرجة والإحصاءات وقائمة الأخطاء.
class _RecitationResultSheet extends StatelessWidget {
  const _RecitationResultSheet({
    required this.session,
    required this.scoreMethod,
    required this.surahName,
    required this.onRetry,
  });

  final _RecitationSession session;
  final ReadingScoreMethod scoreMethod;
  final String surahName;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final passed = session.passed(scoreMethod);
    final pct = (session.score * 100).round();
    final color = passed ? _kOk : (pct >= 70 ? _kGold : _readingErrorColor);
    final title = passed
        ? (session.mistakes.isEmpty ? 'تلاوة متقنة، بارك الله فيك' : 'أحسنت')
        : (pct >= 70 ? 'جيد — راجع المواضع المظللة' : 'تحتاج إلى مراجعة');

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.82),
        decoration: const BoxDecoration(
          color: _kPaper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _kGold.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CircularProgressIndicator(
                                value: session.score,
                                strokeWidth: 7,
                                backgroundColor: color.withValues(alpha: 0.15),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                              Center(
                                child: Text(
                                  '${_toArabicNumeral(pct)}٪',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: _kInk,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'سورة $surahName • قرأت ${_toArabicNumeral(session.recited)} كلمة',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _kInk.withValues(alpha: 0.65),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                scoreMethod == ReadingScoreMethod.strict
                                    ? 'طريقة الاحتساب: صارم'
                                    : 'طريقة الاحتساب: نسبة ٨٥٪',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _kInk.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _ResultStat(
                          label: 'صحيحة',
                          value: session.correct,
                          color: _kOk,
                        ),
                        _ResultStat(
                          label: 'خاطئة',
                          value: session.wrong,
                          color: _readingErrorColor,
                        ),
                        _ResultStat(
                          label: 'ناقصة',
                          value: session.missing,
                          color: _kGold,
                        ),
                        _ResultStat(
                          label: 'زائدة',
                          value: session.extras.length,
                          color: _kInk.withValues(alpha: 0.55),
                        ),
                      ],
                    ),
                    if (session.mistakes.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text(
                        'مواضع الأخطاء',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: _kInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final m in session.mistakes.take(60))
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _kGold.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _kGold.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  _toArabicNumeral(m.expected.verseNumber),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _kInk,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.expected.text,
                                      style: const TextStyle(
                                        fontFamily: 'AmiriQuran',
                                        fontSize: 20,
                                        color: _kOk,
                                        height: 1.4,
                                      ),
                                    ),
                                    Text(
                                      m.status == WordStatus.missing
                                          ? 'لم تُقرأ'
                                          : 'قرأتَ: ${m.spoken ?? ''}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: _readingErrorColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'الكلمات الخاطئة مظللة بالأحمر على الصفحة. قد يخطئ التعرف الآلي أحياناً؛ النتيجة للاستئناس.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _kInk.withValues(alpha: 0.5),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: _kGold),
                        onPressed: onRetry,
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('إعادة التسميع'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _kInk,
                          side: BorderSide(
                            color: _kGold.withValues(alpha: 0.5),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('إغلاق'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              _toArabicNumeral(value),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: _kInk.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// لوحة ألوان التجويد — عرض القواعد والألوان كما في المصحف الملون.
class _TajweedLegendSheet extends StatelessWidget {
  const _TajweedLegendSheet({required this.inkColor});
  final Color inkColor;

  static final List<({String nameAr, Color color})> _rules = [
    (nameAr: 'الإدغام', color: TajweedColors.idghaam),
    (nameAr: 'المد', color: TajweedColors.madd),
    (nameAr: 'الغنة', color: TajweedColors.ghunnah),
    (nameAr: 'الإخفاء', color: TajweedColors.ikhfa),
    (nameAr: 'الإقلاب', color: TajweedColors.iqlab),
    (nameAr: 'الإظهار', color: TajweedColors.idhaar),
    (nameAr: 'القلقلة', color: TajweedColors.qalqalah),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const paperBg = Color(0xFFF2E9DC);
    const accent = Color(0xFF8B7355);

    return Container(
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: accent.withValues(alpha: 0.25), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
            child: Row(
              children: [
                Icon(Icons.palette_rounded, color: accent, size: 26),
                const SizedBox(width: 12),
                Text(
                  l10n.quranTajweedColors,
                  style: TextStyle(
                    fontFamily: 'AmiriQuran',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: inkColor,
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            color: accent.withValues(alpha: 0.2),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              children: _rules.map((rule) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: rule.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: rule.color == TajweedColors.idhaar
                                ? accent.withValues(alpha: 0.3)
                                : rule.color.withValues(alpha: 0.6),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: rule.color.withValues(alpha: 0.25),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          rule.nameAr,
                          style: TextStyle(
                            fontFamily: 'AmiriQuran',
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: inkColor,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط التفسير — اختيار آية ثم عرض التفسير.
class _TafsirBottomSheet extends StatefulWidget {
  const _TafsirBottomSheet({
    required this.surahNumber,
    required this.surahNameAr,
    required this.verseNumbers,
    required this.inkColor,
    this.languageCode,
  });

  final int surahNumber;
  final String surahNameAr;
  final List<int> verseNumbers;
  final Color inkColor;
  final String? languageCode;

  @override
  State<_TafsirBottomSheet> createState() => _TafsirBottomSheetState();
}

class _TafsirBottomSheetState extends State<_TafsirBottomSheet> {
  TafsirResponse? _tafsir;
  bool _loading = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.verseNumbers.length == 1) {
        _loadTafsir(widget.verseNumbers.first);
      }
    });
  }

  Future<void> _loadTafsir(int verseNumber) async {
    setState(() {
      _tafsir = null;
      _loading = true;
      _error = false;
    });
    final languageCode =
        widget.languageCode ?? Localizations.localeOf(context).languageCode;
    final response = await TafsirRepository.instance.getTafsir(
      widget.surahNumber,
      verseNumber,
      languageCode: languageCode,
    );
    if (!mounted) return;
    setState(() {
      _tafsir = response;
      _loading = false;
      if (response == null) _error = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final paperBg = const Color(0xFFF2E9DC);
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: widget.inkColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Icon(Icons.menu_book_rounded, color: widget.inkColor, size: 24),
                const SizedBox(width: 10),
                Text(
                  l10n.quranTafsir,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: widget.inkColor,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: _tafsir != null
                ? _TafsirContent(
                    response: _tafsir!,
                    inkColor: widget.inkColor,
                    onBack: () => setState(() {
                      _tafsir = null;
                      _error = false;
                    }),
                  )
                : _loading
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          l10n.quranTafsirLoading,
                          style: TextStyle(
                            color: widget.inkColor.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  )
                : _error
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 48,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.quranTafsirError,
                          style: TextStyle(color: widget.inkColor),
                        ),
                      ],
                    ),
                  )
                : _VerseSelector(
                    surahNameAr: widget.surahNameAr,
                    verseNumbers: widget.verseNumbers,
                    inkColor: widget.inkColor,
                    onSelect: _loadTafsir,
                  ),
          ),
        ],
      ),
    );
  }
}

class _VerseSelector extends StatelessWidget {
  const _VerseSelector({
    required this.surahNameAr,
    required this.verseNumbers,
    required this.inkColor,
    required this.onSelect,
  });

  final String surahNameAr;
  final List<int> verseNumbers;
  final Color inkColor;
  final void Function(int verseNumber) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.quranSelectVerse,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: inkColor.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: verseNumbers.map((num) {
              return Material(
                color: inkColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => onSelect(num),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: Text(
                      '$surahNameAr — آية $num',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: inkColor,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _TafsirContent extends StatelessWidget {
  const _TafsirContent({
    required this.response,
    required this.inkColor,
    required this.onBack,
  });

  final TafsirResponse response;
  final Color inkColor;
  final VoidCallback onBack;

  static String _simplifyMarkdown(String text) {
    return text
        .replaceAll(RegExp(r'#+\s*'), '\n')
        .replaceAll('\\n', '\n')
        .replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1')
        .replaceAll(RegExp(r'\*([^*]+)\*'), r'$1')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: inkColor,
                ),
                onPressed: onBack,
              ),
              Expanded(
                child: Text(
                  '${response.surahName} — آية ${response.ayahNo}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: inkColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: DefaultTabController(
            length: response.tafsirs.length,
            child: Column(
              children: [
                TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: inkColor,
                  unselectedLabelColor: inkColor.withValues(alpha: 0.5),
                  indicatorColor: inkColor,
                  tabs: response.tafsirs
                      .map((t) => Tab(text: t.author))
                      .toList(),
                ),
                Expanded(
                  child: TabBarView(
                    children: response.tafsirs.map((t) {
                      final content = _simplifyMarkdown(t.content);
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (t.groupVerse != null &&
                                t.groupVerse!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  t.groupVerse!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: inkColor.withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                            Text(
                              content,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.6,
                                color: inkColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// لون تمييز أخطاء القراءة على الآية.
const Color _readingErrorColor = Color(0xFFB71C1C);

/// لون تظليل الكلمة التي تُقرأ حالياً (عند عدم إخفاء الآيات).
const Color _readingHighlightBg = Color(0x28FFD700);

class _MushafPage extends StatelessWidget {
  const _MushafPage({
    required this.surah,
    required this.verses,
    required this.pageIndex,
    required this.isFirstPage,
    required this.isLastPage,
    this.nextSurah,
    this.onOpenNextSurah,
    this.onVerseActions,
    this.bookmarked = const {},
    required this.verseMenuHighlightVerseNumber,
    required this.isDark,
    required this.paperBg,
    required this.inkColor,
    required this.verseNumBg,
    required this.verseNumBorder,
    required this.bismillahColor,
    required this.frameOuter,
    required this.frameInner,
    this.readingErrorWordIndices,

    this.readingRevealedWordCounts,
    this.readingHighlightWord,
  });

  final SurahInfo surah;
  final List<QuranVerse> verses;
  final int pageIndex;
  final bool isFirstPage;
  final bool isLastPage;
  final SurahInfo? nextSurah;
  final void Function(SurahInfo)? onOpenNextSurah;
  final void Function(int verseNumber)? onVerseActions;
  final Set<int> bookmarked;
  final int? verseMenuHighlightVerseNumber;
  final bool isDark;
  final Color paperBg;
  final Color inkColor;
  final Color verseNumBg;
  final Color verseNumBorder;
  final Color bismillahColor;
  final Color frameOuter;
  final Color frameInner;
  final Map<int, Set<int>>? readingErrorWordIndices;
  static const Map<int, Map<int, String>>? readingErrorCorrections = null;
  final Map<int, int>? readingRevealedWordCounts;
  final Map<int, int>? readingHighlightWord;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // توسيع الإطار الداخلي ليملأ مساحة أكبر من الشاشة
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: paperBg,
              border: Border.all(
                color: frameOuter.withValues(alpha: 0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: frameOuter.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: CustomPaint(
                // إطار المصحف المطبوع: خطان ذهبيان متوازيان.
                painter: MushafFramePainter(
                  outerColor: verseNumBorder.withValues(alpha: 0.75),
                  innerColor: verseNumBorder.withValues(alpha: 0.45),
                  outerWidth: 2.2,
                  innerWidth: 0.9,
                  gap: 4,
                  cornerRadius: 14,
                  classicMushafStyle: true,
                ),
                child: Padding(
                padding: _contentPadding,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isFirstPage)
                      _SurahTitleBlock(
                        surahNameAr: surah.nameAr,
                        showBismillah: QuranRepository.showBismillahForSurah(
                          surah.number,
                        ),
                        bismillahText: QuranRepository.bismillah,
                        accentColor: frameOuter,
                        textColor: inkColor,
                        bismillahColor: bismillahColor,
                      ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final verseStyle = verseTextStyle.copyWith(color: inkColor);
                          // التقسيم يقيس الصفحات مسبقاً؛ التصغير هنا احتياط للآيات الطويلة جداً فقط.
                          return FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                            width: c.maxWidth,
                            child: SelectableText.rich(
                              TextSpan(
                                style: verseStyle,
                                children: _buildMushafSpans(
                                  verses: verses,
                                  surahNumber: surah.number,
                                  verseTextStyle: verseStyle,
                                  verseNumBg: verseNumBg,
                                  verseNumBorder: verseNumBorder,
                                  paperBg: paperBg,
                                  readingErrorWordIndices:
                                      readingErrorWordIndices,
                                  readingErrorCorrections:
                                      readingErrorCorrections,
                                  readingRevealedWordCounts:
                                      readingRevealedWordCounts,
                                  readingHighlightWord: readingHighlightWord,
                                  verseMenuHighlightVerseNumber:
                                      verseMenuHighlightVerseNumber,
                                  onVerseTap: onVerseActions,
                                ),
                              ),
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.justify,
                            ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (isLastPage)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          children: [
                            Container(
                              height: 1,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 32,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerRight,
                                  end: Alignment.centerLeft,
                                  colors: [
                                    Colors.transparent,
                                    bismillahColor.withValues(alpha: 0.4),
                                    bismillahColor.withValues(alpha: 0.4),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'صدق الله العظيم',
                              style: TextStyle(
                                fontFamily: 'AmiriQuran',
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: bismillahColor,
                                height: 1.3,
                                letterSpacing: 0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    if (isLastPage &&
                        nextSurah != null &&
                        onOpenNextSurah != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => onOpenNextSurah!(nextSurah!),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: frameOuter.withValues(alpha: 0.35),
                                  width: 1.5,
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.centerRight,
                                  end: Alignment.centerLeft,
                                  colors: [
                                    frameOuter.withValues(alpha: 0.08),
                                    frameOuter.withValues(alpha: 0.04),
                                  ],
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 20,
                                    color: frameOuter,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'السورة التالية: ${nextSurah!.nameAr}',
                                    style: TextStyle(
                                      fontFamily: 'AmiriQuran',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: inkColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                  ],
                ),
              ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── القياس والتقسيم ───

  /// خط نص المصحف (أميري قرآن) بحجم ومسافة أسطر مريحين للقراءة.
  static const TextStyle verseTextStyle = TextStyle(
    fontFamily: 'AmiriQuran',
    fontSize: 23,
    height: 2.0,
    color: Color(0xFF1F1B16),
  );

  /// هامش الصفحة الخارجي + الداخلي (داخل الإطار الذهبي).
  static const double _outerPad = 4;
  static const EdgeInsets _contentPadding = EdgeInsets.fromLTRB(18, 16, 18, 16);

  /// ارتفاع تقريبي لعنوان السورة والبسملة في الصفحة الأولى، ولختام آخر صفحة.
  static const double _titleBlockHeight = 116;
  static const double _bismillahHeight = 70;
  static const double _endingHeight = 62;
  static const double _nextSurahHeight = 66;

  /// نص الصفحة دون تلوين (التلوين لا يغيّر القياس): الآيات مع علامات نهاية الآية.
  static InlineSpan _plainSpan(List<QuranVerse> verses) => TextSpan(
        style: verseTextStyle,
        children: [
          for (final v in verses) ...[
            TextSpan(text: mushafDisplayText(v.text)),
            TextSpan(text: _ayahMarker(v.number)),
            const TextSpan(text: ' '),
          ],
        ],
      );

  /// علامة نهاية الآية بخط المصحف: ۝ متبوعة بالرقم ترسم الرقم داخل الزخرفة.
  /// المسافة غير القابلة للكسر تُبقي العلامة ملتصقة بآخر كلمة.
  static String _ayahMarker(int n) => '\u00A0\u06DD${_toArabicNumeral(n)}';

  /// يقسم آيات السورة إلى صفحات تملأ المساحة المتاحة فعلاً على الشاشة.
  static List<(int, int)> paginate(
    List<QuranVerse> verses,
    Size page, {
    required bool hasBismillah,
    required bool hasNextSurah,
  }) {
    final width = page.width - 2 * _outerPad - _contentPadding.horizontal;
    final height = page.height - 2 * _outerPad - _contentPadding.vertical - 6;
    if (width <= 40 || height <= 40 || verses.isEmpty) return [(0, verses.length)];
    final painter = TextPainter(
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.justify,
    );
    double measure(int start, int end) {
      painter.text = _plainSpan(verses.sublist(start, end));
      painter.layout(maxWidth: width);
      return painter.height;
    }

    final ending = _endingHeight + (hasNextSurah ? _nextSurahHeight : 0);
    final pages = <(int, int)>[];
    var start = 0;
    while (start < verses.length) {
      final avail = height -
          (pages.isEmpty ? _titleBlockHeight + (hasBismillah ? _bismillahHeight : 0) : 0);
      var end = start + 1;
      while (end < verses.length && measure(start, end + 1) <= avail) {
        end++;
      }
      pages.add((start, end));
      start = end;
    }
    // آخر صفحة تحتاج مكاناً لـ«صدق الله العظيم» وزر السورة التالية.
    final first = pages.length == 1;
    final lastAvail = height -
        ending -
        (first ? _titleBlockHeight + (hasBismillah ? _bismillahHeight : 0) : 0);
    var last = pages.removeLast();
    while (last.$2 - last.$1 > 1 && measure(last.$1, last.$2) > lastAvail) {
      final split = last.$2 - 1;
      pages.add((last.$1, split));
      last = (split, last.$2);
    }
    pages.add(last);
    painter.dispose();
    return pages;
  }

  List<InlineSpan> _buildMushafSpans({
    required List<QuranVerse> verses,
    required int surahNumber,
    required TextStyle verseTextStyle,
    required Color verseNumBg,
    required Color verseNumBorder,
    required Color paperBg,
    Map<int, Set<int>>? readingErrorWordIndices,
    Map<int, Map<int, String>>? readingErrorCorrections,
    Map<int, int>? readingRevealedWordCounts,
    Map<int, int>? readingHighlightWord,
    required int? verseMenuHighlightVerseNumber,
    void Function(int verseNumber)? onVerseTap,
  }) {
    final spans = <InlineSpan>[];
    final defaultColor = verseTextStyle.color ?? TajweedColors.defaultColor;
    for (final v in verses) {
      LongPressGestureRecognizer? verseLongPress;
      if (onVerseTap != null) {
        verseLongPress = LongPressGestureRecognizer()
          ..onLongPress = () => onVerseTap.call(v.number);
      }
      final GestureRecognizer? longPressRecognizer = verseLongPress;
      final segments = TajweedRepository.instance.getSegments(
        surahNumber,
        v.number,
      );
      final errorWordIndices = readingErrorWordIndices?[v.number];
      final errorCorrections = readingErrorCorrections?[v.number];
      final revealCount = readingRevealedWordCounts?[v.number];
      final highlightWordIndex = readingHighlightWord?[v.number];
      spans.addAll(
        _buildVerseTextWithTajweed(
          mushafDisplayText(v.text),
          segments,
          verseTextStyle,
          defaultColor,
          paperBg: paperBg,
          errorWordIndices: errorWordIndices,
          errorCorrections: errorCorrections,
          revealWordCount: revealCount,
          highlightWordIndex: highlightWordIndex,
          highlightVerse: verseMenuHighlightVerseNumber == v.number,
          longPressRecognizer: longPressRecognizer,
        ),
      );
      spans.add(
        TextSpan(
          text: _ayahMarker(v.number),
          style: bookmarked.contains(v.number)
              ? verseTextStyle.copyWith(color: const Color(0xFFB3261E))
              : verseTextStyle.copyWith(color: verseNumBorder),
          recognizer: onVerseTap == null
              ? null
              : (TapGestureRecognizer()..onTap = () => onVerseTap.call(v.number)),
        ),
      );
      spans.add(TextSpan(text: ' ', style: verseTextStyle));
    }
    return spans;
  }

  /// يجزّئ نص الآية حسب قواعد التجويد ويرجع نطاقات ملونة.
  /// إن وُجد [highlightWordIndex] تُظلّل تلك الكلمة (مؤشر الكلمة التي تُقرأ حالياً).
  /// إن وُجد [errorWordIndices] تُلوَّن تلك الكلمات بالأحمر، وإن وُجد [errorCorrections] يُعرض إكمال الكلمة الصحيحة بعدها.
  /// إن وُجد [revealWordCount] تُخفى الكلمات بعدها بلون [paperBg] (وضع إخفاء الآيات).
  List<InlineSpan> _buildVerseTextWithTajweed(
    String text,
    List<TajweedSegment> segments,
    TextStyle baseStyle,
    Color defaultColor, {
    Color? paperBg,
    Set<int>? errorWordIndices,
    Map<int, String>? errorCorrections,
    int? revealWordCount,
    int? highlightWordIndex,
    bool highlightVerse = false,
    GestureRecognizer? longPressRecognizer,
  }) {
    if (text.isEmpty)
      return [
        TextSpan(
          text: text,
          style: baseStyle.copyWith(color: defaultColor),
          recognizer: longPressRecognizer,
        ),
      ];
    final len = text.length;
    final matches = RegExp(r'\S+').allMatches(text).toList();

    List<(int, int, int)> errorRangesWithIndex = [];
    if (errorWordIndices != null && errorWordIndices.isNotEmpty) {
      int wordIndex = 0;
      for (final m in matches) {
        if (errorWordIndices.contains(wordIndex)) {
          errorRangesWithIndex.add((m.start, m.end, wordIndex));
        }
        wordIndex++;
      }
    }
    final errorRanges = errorRangesWithIndex.map((r) => (r.$1, r.$2)).toList();

    (int, int)? highlightRange;
    if (highlightVerse) {
      // تظليل كامل نص الآية عند فتح قائمة الإجراءات منها.
      highlightRange = (0, len);
    } else if (highlightWordIndex != null &&
        highlightWordIndex >= 0 &&
        highlightWordIndex < matches.length) {
      final m = matches[highlightWordIndex];
      highlightRange = (m.start, m.end);
    }

    List<(int, int)> hiddenRanges = [];
    if (paperBg != null && revealWordCount != null && revealWordCount >= 0) {
      for (var wi = 0; wi < matches.length; wi++) {
        if (wi >= revealWordCount) {
          final m = matches[wi];
          hiddenRanges.add((m.start, m.end));
        }
      }
    }

    bool isInErrorRange(int pos) {
      for (final r in errorRanges) {
        if (pos >= r.$1 && pos < r.$2) return true;
      }
      return false;
    }

    bool isInHiddenRange(int pos) {
      for (final r in hiddenRanges) {
        if (pos >= r.$1 && pos < r.$2) return true;
      }
      return false;
    }

    final sortedSegs = List<TajweedSegment>.from(segments)
      ..sort((a, b) => a.start.compareTo(b.start));
    Color colorAt(int pos) {
      if (paperBg != null && isInHiddenRange(pos)) return paperBg;
      if (isInErrorRange(pos)) return _readingErrorColor;
      for (final seg in sortedSegs) {
        final s = seg.start.clamp(0, len);
        final e = seg.end.clamp(0, len);
        if (pos >= s && pos < e) return TajweedColors.forRule(seg.rule);
      }
      return defaultColor;
    }

    if (errorRanges.isEmpty &&
        hiddenRanges.isEmpty &&
        segments.isEmpty &&
        highlightRange == null) {
      return [
        TextSpan(
          text: text,
          style: baseStyle.copyWith(color: defaultColor),
          recognizer: longPressRecognizer,
        ),
      ];
    }

    final result = <InlineSpan>[];
    int start = 0;
    Color? currentColor;
    for (int i = 0; i <= len; i++) {
      final c = i < len ? colorAt(i) : null;
      if (c != currentColor) {
        if (currentColor != null && start < i) {
          final hl = highlightRange;
          final inHighlight = hl != null && start < hl.$2 && i > hl.$1;
          result.add(
            TextSpan(
              text: text.substring(start, i),
              style: baseStyle.copyWith(
                // الكلمة المخفية شفافة تماماً، وإلا ظهرت بلون الورق فوق الظل وأمكن قراءتها.
                color: paperBg != null && currentColor == paperBg
                    ? Colors.transparent
                    : currentColor,
                fontWeight: currentColor == _readingErrorColor
                    ? FontWeight.w700
                    : null,
                // الكلمة المخفية تظهر كظل خفيف بشكلها (وضع الحفظ) بدل فراغ.
                backgroundColor: inHighlight
                    ? _readingHighlightBg
                    : (paperBg != null && currentColor == paperBg
                          ? const Color(0x1FB08D57)
                          : null),
              ),
              recognizer: longPressRecognizer,
            ),
          );
        }
        start = i;
        currentColor = c;
      }
    }
    return result;
  }
}

/// بلوك عنوان السورة — كما يظهر في المصحف: إطار مزدوج، زخرفة مركزية، و«بسم الله».
class _SurahTitleBlock extends StatelessWidget {
  const _SurahTitleBlock({
    required this.surahNameAr,
    required this.showBismillah,
    required this.bismillahText,
    required this.accentColor,
    required this.textColor,
    required this.bismillahColor,
  });

  final String surahNameAr;
  final bool showBismillah;
  final String bismillahText;
  final Color accentColor;
  final Color textColor;
  final Color bismillahColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // عنوان السورة — إطار ذهبي من الصورة gold_border.png
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1.08, // تكبير بسيط لإطار gold_border
                    child: Image.asset(
                      'assets/images/gold_border.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 72,
                        height: 1.5,
                        color: accentColor.withValues(alpha: 0.65),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'سورة $surahNameAr',
                        style: TextStyle(
                          fontFamily: 'AmiriQuran',
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                          height: 1.35,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 56,
                        height: 1,
                        color: accentColor.withValues(alpha: 0.55),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showBismillah) ...[
          const SizedBox(height: 18),
          // بسم الله الرحمن الرحيم — نص حر أنيق بدون صندوق
          Text(
            bismillahText,
            style: TextStyle(
              fontFamily: 'AmiriQuran',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: bismillahColor,
              height: 1.6,
              letterSpacing: 0.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
