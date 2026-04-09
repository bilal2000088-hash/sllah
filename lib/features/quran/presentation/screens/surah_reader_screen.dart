import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/quran_page_position_datasource.dart';
import '../../data/quran_repository.dart';
import '../../data/reading_check_service.dart'
    show ReadingCheckResult, ReadingCheckService, ReadingError, ReadingErrorType, ReadingScoreMethod, compareReading, countRevealedWordsForVerse, countRevealedWordsFromStart, getRevealedWordCountsPerVerse, normalizeArabicForComparison, stripLeadingVerseNumber;
import '../../data/surahs_data.dart';
import '../../data/quran_recitation_service.dart';
import '../../data/tafsir_repository.dart';
import '../../data/tajweed_repository.dart';
import '../widgets/mushaf_loading_skeleton.dart';

/// عدد الآيات في كل صفحة — أكبر عدد لملء الصفحة مع بقاء النص مقروءاً.
const int _versesPerPage = 20;

/// أقصى آيات في الصفحة الأولى (لترك مساحة للعنوان والبسملة).
const int _maxVersesOnFirstPage = 14;

/// تحويل الرقم إلى أرقام عربية (٠١٢٣٤٥٦٧٨٩).
String _toArabicNumeral(int n) {
  const arabicNumerals = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => arabicNumerals[int.parse(c)]).join();
}

/// نقاط بداية الأجزاء في المصحف (السورة، رقم الآية، رقم الجزء).
const List<({int surah, int ayah, int juz})> _juzBoundaries = [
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
int? _getJuzNumber(int surah, int ayah) {
  // نبحث من النهاية حتى نجد آخر حد يسبق (السورة، الآية).
  for (var i = _juzBoundaries.length - 1; i >= 0; i--) {
    final b = _juzBoundaries[i];
    if (surah > b.surah || (surah == b.surah && ayah >= b.ayah)) {
      return b.juz;
    }
  }
  return null;
}

/// قارئ السورة — صفحة مصحف كاملة مع حدود مطرزة.
class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({
    super.key,
    required this.surah,
    this.positionDatasource,
  });

  final SurahInfo surah;
  final QuranPagePositionDatasource? positionDatasource;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  List<QuranVerse> _verses = [];
  bool _loading = true;
  String? _error;
  int _currentPage = 0;
  /// رقم الآية التي يتم تظليلها حاليا عند فتح قائمة الإجراءات (long-press / tap).
  int? _verseMenuHighlightVerseNumber;
  /// لمنع تعارض زر الميكروفون مع لوحة الترتيل عند فتحها.
  bool _readingCheckSheetOpen = false;
  late PageController _pageController;
  /// صفحة التحقق الأخيرة وأخطاء القراءة (رقم الآية → مجموعة indices الكلمات الخاطئة).
  int? _readingCheckPageIndex;
  Map<int, Set<int>>? _readingErrorWordIndices;
  /// إكمال الكلمة الصحيحة لكل خطأ (رقم الآية → (index الكلمة → الكلمة المتوقعة)).
  Map<int, Map<int, String>>? _readingErrorCorrections;
  /// التحقق من القراءة دون لوحة: حالة التسجيل والنص المنطوق.
  bool _isListeningReadingCheck = false;
  String _spokenTextReadingCheck = '';
  List<QuranVerse>? _readingCheckVersesOnPage;
  int? _readingCheckPageIndexAtStart;
  /// طريقة احتساب نتيجة فحص القراءة (صارم أو نسبة مئوية).
  ReadingScoreMethod _readingCheckScoreMethod = ReadingScoreMethod.strict;
  /// إخفاء الآيات أثناء التسجيل وإظهارها متتابعة مع القراءة.
  bool _hideVersesDuringRecording = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadVerses();
  }

  @override
  void dispose() {
    if (_isListeningReadingCheck) ReadingCheckService.instance.stopListening();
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
        // استعادة آخر صفحة محفوظة لهذه السورة
        final ds = widget.positionDatasource;
        if (ds != null && _pageCount > 1) {
          final savedPage = ds.getSavedPageForSurah(widget.surah.number);
          if (savedPage != null && savedPage >= 0 && savedPage < _pageCount) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _pageController.hasClients) {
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

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
      // إخفاء تمييز الأخطاء عند تغيير الصفحة
      _readingErrorWordIndices = null;
      _readingErrorCorrections = null;
      _readingCheckPageIndex = null;
      _verseMenuHighlightVerseNumber = null;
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
    ).then((selectedReciter) {
      if (!mounted || selectedReciter == null) return;
      _playVerseWithReciter(verseNumber, selectedReciter);
    }).whenComplete(() {
      // إزالة التظليل بعد إغلاق الحوار فقط.
      if (!mounted) return;
      setState(() => _verseMenuHighlightVerseNumber = null);
    });
  }

  /// تشغيل الآية بالقارئ المختار — يُستدعى بعد إغلاق الحوار فقط.
  Future<void> _playVerseWithReciter(int verseNumber, QuranReciter reciter) async {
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
      await QuranRecitationService.instance.playVerse(surahNum, verseNumber, reciter: reciter.id);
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

  Future<void> _toggleReadingCheck(BuildContext context) async {
    if (_isListeningReadingCheck || _readingCheckSheetOpen) return;

    final versesOnPage = _versesForPage(_currentPage);
    if (versesOnPage.isEmpty) return;

    // ألوان ثابتة مطابقة لتنسيق الصفحة.
    const inkColor = Color(0xFF2C2A26);
    const frameOuter = Color(0xFF8B7355);

    // حفظ نص كل آيات الصفحة ورقم الصفحة عند بدء التسجيل لاستخدامها عند الإيقاف.
    final expectedTextFull = versesOnPage.map((v) => v.text).join(' ');
    setState(() {
      _readingErrorWordIndices = null;
      _readingErrorCorrections = null;
      _readingCheckPageIndex = null;
      _spokenTextReadingCheck = '';
      _readingCheckVersesOnPage = List<QuranVerse>.from(versesOnPage);
      _readingCheckPageIndexAtStart = _currentPage;
      // سنُحدّث حالة الاستماع من خلال callbacks القادمة من اللوحة.
      _isListeningReadingCheck = false;
    });

    if (mounted) {
      setState(() => _readingCheckSheetOpen = true);
    } else {
      _readingCheckSheetOpen = true;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReadingCheckBottomSheet(
        expectedText: expectedTextFull,
        versesOnPage: versesOnPage,
        frameOuter: frameOuter,
        inkColor: inkColor,
        initialScoreMethod: _readingCheckScoreMethod,
        onListeningChanged: (isListening) {
          if (!mounted) return;
          setState(() => _isListeningReadingCheck = isListening);
          if (isListening) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.quranReadingCheckListening),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        onSpokenTextChanged: (text) {
          if (!mounted) return;
          setState(() => _spokenTextReadingCheck = text);
        },
        onCheckCompleted: (res) {
          if (!mounted) return;

          final versesForMap = _readingCheckVersesOnPage ?? versesOnPage;
          final map = <int, Set<int>>{};
          final corrections = <int, Map<int, String>>{};

          if (!res.success && res.errors.isNotEmpty) {
            final wordCounts = versesForMap
                .map((v) => v.text
                    .split(RegExp(r'\s+'))
                    .where((s) => s.isNotEmpty)
                    .length)
                .toList();

            for (final e in res.errors) {
              if (e.type == ReadingErrorType.missing) continue;
              if (e.type == ReadingErrorType.extra) continue;

              final p = e.position;
              if (p == null) continue;

              var cumulative = 0;
              for (var i = 0; i < versesForMap.length; i++) {
                final count = wordCounts[i];
                if (p < cumulative + count) {
                  final verseNumber = versesForMap[i].number;
                  final wordInVerse = p - cumulative;
                  map.putIfAbsent(verseNumber, () => <int>{}).add(wordInVerse);

                  if (e.type == ReadingErrorType.wrong &&
                      e.expectedWord != null &&
                      e.expectedWord!.isNotEmpty) {
                    corrections
                        .putIfAbsent(verseNumber, () => {})[wordInVerse] =
                        e.expectedWord!;
                  }
                  break;
                }
                cumulative += count;
              }
            }
          }

          setState(() {
            _isListeningReadingCheck = false;
            _spokenTextReadingCheck = '';
            _readingCheckVersesOnPage = null;
            _readingCheckPageIndex = _readingCheckPageIndexAtStart ?? _currentPage;
            _readingCheckPageIndexAtStart = null;
            _readingErrorWordIndices = map.isEmpty ? null : map;
            _readingErrorCorrections = corrections.isEmpty ? null : corrections;
          });

          if (res.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.quranReadingCheckSuccess),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
      ),
    );

    if (mounted) setState(() => _readingCheckSheetOpen = false);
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
    final firstCount = _firstPageVerseCount;
    if (pageIndex == 0) {
      return _verses.take(firstCount).toList();
    }
    final start = firstCount + (pageIndex - 1) * _versesPerPage;
    final end = (start + _versesPerPage).clamp(0, _verses.length);
    if (start >= _verses.length) return [];
    return _verses.sublist(start, end);
  }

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
    const paperBg = Color(0xFFF2E9DC);
    const inkColor = Color(0xFF2C2A26);
    const verseNumBg = Color(0xFFE8E2D6);
    const verseNumBorder = Color(0xFF8B7355);
    const bismillahColor = Color(0xFF6B5B45);
    const frameOuter = Color(0xFF8B7355);
    const frameInner = Color(0xFFC4B8A8);

    final versesOnPage = _versesForPage(_currentPage);
    final int? currentJuz = versesOnPage.isNotEmpty
        ? _getJuzNumber(widget.surah.number, versesOnPage.first.number)
        : null;

    /// عند "إخفاء الآيات": إخفاء النص وإبقاء أرقام الآيات. إن كان التسجيل شغّالاً تظهر الكلمات متتابعة.
    /// إذا وُجد خطأ في آية نكشف الآية كاملة بالأحمر ونواصل الاستماع للآية التالية.
    Map<int, int>? readingRevealedWordCounts;
    Map<int, Set<int>>? readingErrorIndicesDuringRecording;
    /// عند عدم إخفاء الآيات: تظليل الكلمة التي تُقرأ حالياً (رقم الآية → index الكلمة).
    Map<int, int>? readingHighlightWord;
    if (_isListeningReadingCheck &&
        _readingCheckVersesOnPage != null &&
        _currentPage == _readingCheckPageIndexAtStart &&
        versesOnPage.isNotEmpty) {
      final verseTexts = _readingCheckVersesOnPage!.map((v) => v.text).toList();
      final stripped = verseTexts.map((t) => stripLeadingVerseNumber(t)).toList();
      final fullExpected = stripped.join(' ');
      final expectedNorm = normalizeArabicForComparison(fullExpected);
      final spokenNorm = normalizeArabicForComparison(_spokenTextReadingCheck);
      final errorsDuring = spokenNorm.isEmpty ? <ReadingError>[] : compareReading(expectedNorm, spokenNorm);
      final wordCountsDuring = stripped
          .map((t) => normalizeArabicForComparison(t).split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length)
          .toList();
      final totalRevealed = countRevealedWordsFromStart(fullExpected, _spokenTextReadingCheck);
      final errorsMapDuring = <int, Set<int>>{};
      for (final e in errorsDuring) {
        if (e.type == ReadingErrorType.missing) continue;
        if (e.position == null || e.position! >= totalRevealed) continue;
        var cumulative = 0;
        for (var i = 0; i < _readingCheckVersesOnPage!.length && i < wordCountsDuring.length; i++) {
          final count = wordCountsDuring[i];
          if (e.position! < cumulative + count) {
            final verseNumber = _readingCheckVersesOnPage![i].number;
            final wordInVerse = e.position! - cumulative;
            errorsMapDuring.putIfAbsent(verseNumber, () => <int>{}).add(wordInVerse);
            break;
          }
          cumulative += count;
        }
      }
      readingErrorIndicesDuringRecording = errorsMapDuring.isEmpty ? null : errorsMapDuring;
      if (!_hideVersesDuringRecording) {
        final counts = getRevealedWordCountsPerVerse(verseTexts, _spokenTextReadingCheck);
        for (var i = counts.length - 1; i >= 0; i--) {
          if (counts[i] > 0) {
            readingHighlightWord = {versesOnPage[i].number: counts[i] - 1};
            break;
          }
        }
      }
    }
    if (_hideVersesDuringRecording && versesOnPage.isNotEmpty) {
      if (_isListeningReadingCheck &&
          _readingCheckVersesOnPage != null &&
          _currentPage == _readingCheckPageIndexAtStart) {
        final verseTexts = _readingCheckVersesOnPage!.map((v) => v.text).toList();
        final stripped = verseTexts.map((t) => stripLeadingVerseNumber(t)).toList();
        final fullExpected = stripped.join(' ');
        final expectedNorm = normalizeArabicForComparison(fullExpected);
        final spokenNorm = normalizeArabicForComparison(_spokenTextReadingCheck);
        final errors = spokenNorm.isEmpty ? <ReadingError>[] : compareReading(expectedNorm, spokenNorm);
        final wordCounts = stripped
            .map((t) => normalizeArabicForComparison(t).split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length)
            .toList();
        final totalRevealedHide = countRevealedWordsFromStart(fullExpected, _spokenTextReadingCheck);
        final errorsMap = <int, Set<int>>{};
        if (errors.isNotEmpty) {
          for (final e in errors) {
            if (e.type == ReadingErrorType.missing) continue;
            if (e.position == null || e.position! >= totalRevealedHide) continue;
            var cumulative = 0;
            for (var i = 0; i < _readingCheckVersesOnPage!.length && i < wordCounts.length; i++) {
              final count = wordCounts[i];
              if (e.position! < cumulative + count) {
                final verseNumber = _readingCheckVersesOnPage![i].number;
                final wordInVerse = e.position! - cumulative;
                errorsMap.putIfAbsent(verseNumber, () => <int>{}).add(wordInVerse);
                break;
              }
              cumulative += count;
            }
          }
        }
        var remainingSpoken = _spokenTextReadingCheck;
        final countsMap = <int, int>{};
        for (var i = 0; i < _readingCheckVersesOnPage!.length; i++) {
          final v = _readingCheckVersesOnPage![i];
          final (revealed, remaining) = countRevealedWordsForVerse(v.text, remainingSpoken);
          final count = wordCounts[i];
          if (errorsMap.containsKey(v.number)) {
            countsMap[v.number] = count;
          } else {
            countsMap[v.number] = revealed;
          }
          remainingSpoken = remaining;
        }
        readingRevealedWordCounts = countsMap;
        readingErrorIndicesDuringRecording = errorsMap.isEmpty ? null : errorsMap;
      } else {
        readingRevealedWordCounts = {
          for (final v in versesOnPage) v.number: 0,
        };
      }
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
                      : PageView.builder(
                          controller: _pageController,
                          onPageChanged: _onPageChanged,
                          itemCount: _pageCount,
                          itemBuilder: (context, pageIndex) {
                            final isLastPage =
                                pageIndex == _pageCount - 1;
                            return _MushafPage(
                              surah: widget.surah,
                              verses: _versesForPage(pageIndex),
                              pageIndex: pageIndex,
                              isFirstPage: pageIndex == 0,
                              isLastPage: isLastPage,
                              nextSurah: isLastPage ? _nextSurah : null,
                              onOpenNextSurah:
                                  isLastPage && _nextSurah != null
                                      ? _openNextSurah
                                      : null,
                              onVerseActions: _showVerseActionsDialog,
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
                                  pageIndex == _currentPage && readingErrorIndicesDuringRecording != null
                                      ? readingErrorIndicesDuringRecording
                                      : (pageIndex == _readingCheckPageIndex ? _readingErrorWordIndices : null),
                              readingErrorCorrections:
                                  pageIndex == _readingCheckPageIndex
                                      ? _readingErrorCorrections
                                      : null,
                              readingRevealedWordCounts:
                                  pageIndex == _currentPage
                                      ? readingRevealedWordCounts
                                      : null,
                              readingHighlightWord:
                                  pageIndex == _currentPage ? readingHighlightWord : null,
                            );
                          },
                        ),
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
                                fontFamily: 'Madani',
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
                              fontFamily: 'Madani',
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
          // شريط «جاري التشغيل» — يظهر على صفحة الآيات عند تشغيل تلاوة ولا يخرج المستخدم منها
          if (!_loading && _error == null)
            Positioned(
              left: media.padding.left + _kPageMargin,
              right: media.padding.right + _kPageMargin,
              bottom: bottomPadding + _kPageMargin + 72,
              child: ValueListenableBuilder<({bool isPlaying, int? surah, int? verse})>(
                valueListenable: QuranRecitationService.instance.playState,
                builder: (context, state, _) {
                  final isPlayingHere = state.isPlaying &&
                      state.surah == widget.surah.number &&
                      state.verse != null;
                  if (!isPlayingHere) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                fontFamily: 'Madani',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: inkColor,
                              ),
                            ),
                          ),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => QuranRecitationService.instance.stop(),
                              borderRadius: BorderRadius.circular(_kIconChipRadius),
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
          // شريط سفلي منظم: إخفاء الآيات | رقم الصفحة | طريقة الاحتساب + الميكروفون
          if (!_loading && _error == null)
            Positioned(
              left: media.padding.left + _kPageMargin,
              right: media.padding.right + _kPageMargin,
              bottom: bottomPadding + _kPageMargin,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_kBarRadius),
                  color: paperBg.withValues(alpha: 0.96),
                  border: Border.all(
                    color: frameOuter.withValues(alpha: 0.22),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: frameOuter.withValues(alpha: 0.06),
                      blurRadius: 20,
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // مجموعة يمين: إخفاء/إظهار الآيات
                    _appBarIconButton(
                      icon: _hideVersesDuringRecording
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      tooltip: _hideVersesDuringRecording
                          ? 'إظهار الآيات'
                          : 'إخفاء الآيات أثناء التسجيل',
                      onTap: () {
                        if (!_isListeningReadingCheck) {
                          setState(() => _hideVersesDuringRecording = !_hideVersesDuringRecording);
                        }
                      },
                      accentColor: frameOuter,
                      isActive: _hideVersesDuringRecording,
                      activeColor: frameOuter,
                      iconSize: 22,
                    ),
                    // فاصل خفيف
                    Container(
                      width: 1,
                      height: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: frameOuter.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    // المنتصف: رقم الصفحة
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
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
                          color: frameOuter.withValues(alpha: 0.28),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: frameOuter.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '${_toArabicNumeral(_currentPage + 1)} / ${_toArabicNumeral(_pageCount)}',
                            style: TextStyle(
                              fontFamily: 'Madani',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: inkColor.withValues(alpha: 0.95),
                              letterSpacing: 0.25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'صفحة',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: inkColor.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // فاصل خفيف
                    Container(
                      width: 1,
                      height: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: frameOuter.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    // مجموعة يسار: ضبط الطريقة + الميكروفون
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!_isListeningReadingCheck && !_readingCheckSheetOpen) ...[
                          _appBarPopupIconButton<ReadingScoreMethod>(
                            icon: Icons.tune_rounded,
                            tooltip: 'طريقة الاحتساب',
                            accentColor: frameOuter,
                            onSelected: (v) => setState(() => _readingCheckScoreMethod = v),
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: ReadingScoreMethod.strict,
                                child: Text('صارم'),
                              ),
                              const PopupMenuItem(
                                value: ReadingScoreMethod.percentage,
                                child: Text('نسبة 85%'),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                        ],
                        _appBarIconButton(
                          icon: _isListeningReadingCheck
                              ? Icons.stop_rounded
                              : Icons.mic_rounded,
                          tooltip: _isListeningReadingCheck
                              ? (_readingCheckSheetOpen
                                  ? 'أوقف من لوحة الترتيل'
                                  : AppLocalizations.of(context)!.quranReadingCheckStop)
                              : AppLocalizations.of(context)!.quranReadingCheck,
                          onTap: () {
                            if (_readingCheckSheetOpen) return;
                            _toggleReadingCheck(context);
                          },
                          accentColor: frameOuter,
                          isActive: _isListeningReadingCheck,
                          activeColor: Colors.red,
                          iconSize: 22,
                        ),
                      ],
                    ),
                  ],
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
  final VoidCallback onTafsir;
  final VoidCallback onTafsirTranslation;
  final VoidCallback onShare;

  @override
  State<_VerseActionsDialogContent> createState() => _VerseActionsDialogContentState();
}

class _VerseActionsDialogContentState extends State<_VerseActionsDialogContent> {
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
                  leading: Icon(Icons.arrow_forward_ios_rounded, size: 18, color: frameOuter),
                  title: const Text('اختر القارئ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  onTap: () => setState(() => _showReciters = false),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: kQuranReciters.length,
                    itemBuilder: (_, index) {
                      final reciter = kQuranReciters[index];
                      final isSelected = widget.service.selectedReciterId == reciter.id;
                      return ListTile(
                        leading: Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.volume_up_rounded,
                          color: isSelected ? frameOuter : inkColor.withValues(alpha: 0.6),
                          size: 24,
                        ),
                        title: Text(
                          reciter.nameAr,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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

    Widget item({required IconData icon, required String label, required VoidCallback onTap}) {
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
                  style: TextStyle(color: inkColor, fontSize: 14, fontWeight: FontWeight.w700),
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
                icon: Icons.menu_book_rounded,
                label: 'تفسير',
                onTap: widget.onTafsir,
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.translate_rounded,
                label: 'ترجمة',
                onTap: widget.onTafsirTranslation,
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.volume_up_rounded,
                label: 'الاستماع للآيات',
                onTap: () => setState(() => _showReciters = true),
              ),
              Divider(height: 1, color: frameOuter.withValues(alpha: 0.18)),
              item(
                icon: Icons.share_rounded,
                label: 'مشاركة',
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
class _ReadingCheckBottomSheet extends StatefulWidget {
  const _ReadingCheckBottomSheet({
    required this.expectedText,
    required this.versesOnPage,
    required this.frameOuter,
    required this.inkColor,
    required this.initialScoreMethod,
    this.onSpokenTextChanged,
    this.onListeningChanged,
    this.onCheckCompleted,
  });
  final String expectedText;
  final List<QuranVerse> versesOnPage;
  final Color frameOuter;
  final Color inkColor;
  final ReadingScoreMethod initialScoreMethod;
  final void Function(String spokenText)? onSpokenTextChanged;
  final void Function(bool isListening)? onListeningChanged;
  final void Function(ReadingCheckResult result)? onCheckCompleted;

  @override
  State<_ReadingCheckBottomSheet> createState() =>
      _ReadingCheckBottomSheetState();
}

class _ReadingCheckBottomSheetState extends State<_ReadingCheckBottomSheet> {
  bool _isListening = false;
  String _spokenText = '';
  ReadingCheckResult? _result;
  String? _error;
  late ReadingScoreMethod _scoreMethod;

  @override
  void initState() {
    super.initState();
    _scoreMethod = widget.initialScoreMethod;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _toggleRecording();
    });
  }

  Future<void> _toggleRecording() async {
    final service = ReadingCheckService.instance;
    if (_isListening) {
      await service.stopListening();
      if (mounted) {
        final res = service.checkReading(
          widget.expectedText,
          _spokenText,
          scoreMethod: _scoreMethod,
          percentageThreshold: 0.85,
        );
        setState(() {
          _isListening = false;
          _result = res;
          _error = res.errorMessage;
        });
        widget.onCheckCompleted?.call(res);
        widget.onListeningChanged?.call(false);
      }
      return;
    }
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        setState(() => _error = 'صلاحية الميكروفون مطلوبة');
      }
      return;
    }
    setState(() {
      _error = null;
      _result = null;
      _spokenText = '';
      _isListening = true;
    });
    widget.onListeningChanged?.call(true);
    await service.startListening(
      onResult: (text) {
        widget.onSpokenTextChanged?.call(text);
        if (mounted) setState(() => _spokenText = text);
      },
      onError: (msg) {
        if (mounted) {
          setState(() => _error = msg);
          _isListening = false;
        }
        widget.onListeningChanged?.call(false);
      },
    );
  }

  @override
  void dispose() {
    if (_isListening) ReadingCheckService.instance.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const paperBg = Color(0xFFF2E9DC);
    final media = MediaQuery.of(context);
    return Container(
      constraints: BoxConstraints(
        maxHeight: media.size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(
          color: widget.frameOuter.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: widget.frameOuter.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Icon(
                    Icons.mic_rounded,
                    size: 24,
                    color: _isListening ? Colors.red : widget.frameOuter,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.quranReadingCheck,
                      style: TextStyle(
                        fontFamily: 'Madani',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: widget.inkColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'طريقة الاحتساب:',
                    style: TextStyle(
                      fontSize: 13,
                      color: widget.inkColor.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ChoiceChip(
                    label: const Text('صارم'),
                    selected: _scoreMethod == ReadingScoreMethod.strict,
                    onSelected: (selected) {
                      if (selected) setState(() => _scoreMethod = ReadingScoreMethod.strict);
                    },
                    selectedColor: widget.frameOuter.withValues(alpha: 0.3),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('نسبة 85%'),
                    selected: _scoreMethod == ReadingScoreMethod.percentage,
                    onSelected: (selected) {
                      if (selected) setState(() => _scoreMethod = ReadingScoreMethod.percentage);
                    },
                    selectedColor: widget.frameOuter.withValues(alpha: 0.3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                l10n.quranReadingCheckHint,
                style: TextStyle(
                  fontSize: 13,
                  color: widget.inkColor.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _toggleRecording,
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 24,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: _isListening
                          ? Colors.red.withValues(alpha: 0.12)
                          : widget.frameOuter.withValues(alpha: 0.12),
                      border: Border.all(
                        color: _isListening
                            ? Colors.red.withValues(alpha: 0.5)
                            : widget.frameOuter.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            _isListening
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            key: ValueKey<bool>(_isListening),
                            size: 22,
                            color: _isListening
                                ? Colors.red
                                : widget.frameOuter,
                          ),
                        ),
                        const SizedBox(width: 10),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _isListening
                                ? Colors.red
                                : widget.inkColor,
                          ),
                          child: Text(
                            _isListening
                                ? l10n.quranReadingCheckStop
                                : l10n.quranReadingCheckStart,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_isListening)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Text(
                  l10n.quranReadingCheckListening,
                  style: TextStyle(
                    fontSize: 13,
                    color: widget.frameOuter,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: Colors.red.shade700,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_result != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _result!.success
                    ? Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.green.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 24,
                              color: Colors.green.shade700,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    l10n.quranReadingCheckSuccess,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.green.shade800,
                                    ),
                                  ),
                                  if (_result!.percentage != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'نسبة الكلمات الصحيحة: ${((_result!.percentage! * 100).round())}%',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.quranReadingCheckErrors,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: widget.inkColor,
                                  ),
                                ),
                              ),
                              if (_result!.percentage != null)
                                Text(
                                  '${((_result!.percentage! * 100).round())}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: widget.inkColor.withValues(alpha: 0.8),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // عرض الآية مع تلوين الكلمات الخاطئة بالأحمر
                          Builder(
                            builder: (context) {
                              const errorColor = Color(0xFFB71C1C);
                              final expectedWords = _result!.expectedText
                                  .split(RegExp(r'\s+'))
                                  .where((s) => s.isNotEmpty)
                                  .toList();
                              final errorPositions = <int>{
                                for (final e in _result!.errors)
                                  if (e.position != null) e.position!,
                              };
                              final extraWords = _result!.errors
                                  .where((e) => e.type == ReadingErrorType.extra)
                                  .map((e) => e.word)
                                  .toList();
                              final spans = <InlineSpan>[];
                              final baseStyle = TextStyle(
                                fontFamily: 'Madani',
                                fontSize: 16,
                                height: 1.6,
                                color: widget.inkColor,
                              );
                              for (var i = 0; i < expectedWords.length; i++) {
                                final isError = errorPositions.contains(i);
                                spans.add(
                                  TextSpan(
                                    text: '${expectedWords[i]} ',
                                    style: baseStyle.copyWith(
                                      color: isError ? errorColor : widget.inkColor,
                                      fontWeight: isError ? FontWeight.w700 : FontWeight.normal,
                                    ),
                                  ),
                                );
                              }
                              if (extraWords.isNotEmpty) {
                                spans.add(
                                  TextSpan(
                                    text: '  — ',
                                    style: baseStyle.copyWith(
                                      color: widget.inkColor.withValues(alpha: 0.6),
                                    ),
                                  ),
                                );
                                for (final w in extraWords) {
                                  spans.add(
                                    TextSpan(
                                      text: '«$w» ',
                                      style: baseStyle.copyWith(
                                        color: errorColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );
                                }
                              }
                              return SelectableText.rich(
                                TextSpan(children: spans),
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.justify,
                              );
                            },
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 8),
              if (_result!.spokenText.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(
                    _result!.spokenText,
                    style: TextStyle(
                      fontFamily: 'Madani',
                      fontSize: 14,
                      color: widget.inkColor.withValues(alpha: 0.85),
                      height: 1.5,
                    ),
                    textDirection: TextDirection.rtl,
                  ),
                ),
            ],
            const SizedBox(height: 20),
          ],
        ),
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
                    fontFamily: 'Madani',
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
                            fontFamily: 'Madani',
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
    this.readingErrorCorrections,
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
  final Map<int, Map<int, String>>? readingErrorCorrections;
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
              child: Padding(
                // تقليل الهوامش الداخلية لزيادة مساحة النص
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isFirstPage)
                      _SurahTitleBlock(
                        surahNameAr: surah.nameAr,
                        showBismillah:
                            QuranRepository.showBismillahForSurah(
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
                          const fixedFontSize = 26.0;
                          const mushafLines = 15;
                          final lineHeight =
                              c.maxHeight / (mushafLines * fixedFontSize);
                          final verseStyle = TextStyle(
                            fontFamily: 'Madani',
                            fontSize: fixedFontSize,
                            height: lineHeight,
                            color: inkColor,
                          );
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 4,
                            ),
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
                                  readingErrorWordIndices: readingErrorWordIndices,
                                  readingErrorCorrections: readingErrorCorrections,
                                  readingRevealedWordCounts: readingRevealedWordCounts,
                                  readingHighlightWord: readingHighlightWord,
                                  verseMenuHighlightVerseNumber:
                                      verseMenuHighlightVerseNumber,
                                  onVerseTap: onVerseActions,
                                ),
                              ),
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.justify,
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
                                fontFamily: 'Madani',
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
                                      fontFamily: 'Madani',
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
          );
        },
      ),
    );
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
          v.text,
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
      spans.add(TextSpan(text: '  ', style: verseTextStyle));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: _VerseNumberBadge(
              number: _toArabicNumeral(v.number),
              backgroundColor: verseNumBg,
              borderColor: verseNumBorder,
              textColor: verseTextStyle.color ?? const Color(0xFF2C2A26),
              onTap: onVerseTap == null ? null : () => onVerseTap.call(v.number),
            ),
          ),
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

    if (errorRanges.isEmpty && hiddenRanges.isEmpty && segments.isEmpty && highlightRange == null) {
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
                color: currentColor,
                fontWeight: currentColor == _readingErrorColor ? FontWeight.w700 : null,
                backgroundColor: inHighlight ? _readingHighlightBg : null,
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

/// شارة رقم الآية — زخرفة مع ظل وحدود متناسقة مع تصميم صفحة المصحف.
class _VerseNumberBadge extends StatelessWidget {
  const _VerseNumberBadge({
    required this.number,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    this.onTap,
  });

  final String number;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final VoidCallback? onTap;

  static const double size = 36;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onTap,
        borderRadius: BorderRadius.circular(size / 2),
        splashColor: borderColor.withValues(alpha: 0.12),
        highlightColor: borderColor.withValues(alpha: 0.06),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size / 2),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.12),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              SvgPicture.asset(
                'assets/images/verse_ornament.svg',
                width: size,
                height: size,
                fit: BoxFit.contain,
                colorFilter: ColorFilter.mode(
                  borderColor,
                  BlendMode.srcIn,
                ),
              ),
              Text(
                number,
                style: TextStyle(
                  fontFamily: 'Madani',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
                  padding:
                      const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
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
                          fontFamily: 'Madani',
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
              fontFamily: 'Madani',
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
