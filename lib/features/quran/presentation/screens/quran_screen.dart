import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/tr_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../../ramadan/presentation/khatma_screen.dart';
import '../../data/quran_page_position_datasource.dart';
import '../../data/surahs_data.dart';
import 'bookmarks_screen.dart';
import 'hifz_screen.dart';
import 'surah_reader_screen.dart';

/// فهرس المصحف: لوحة عنوان مع «متابعة القراءة»، بحث، وقائمة السور بأرقام في نجمة ثمانية.
class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});

  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  static const Color _paper = Color(0xFFFBF5E6);
  static const Color _ink = Color(0xFF1F1B16);
  static const Color _gold = Color(0xFF9A7B3C);

  String _query = '';
  late final QuranPagePositionDatasource _positions =
      QuranPagePositionDatasource(ref.read(sharedPreferencesProvider));

  Future<void> _open(SurahInfo surah) =>
      _push(SurahReaderScreen(surah: surah, positionDatasource: _positions));

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    // تحديث بطاقة «متابعة القراءة» بعد العودة.
    if (mounted) setState(() {});
  }

  /// يطابق الاسم العربي دون تشكيل، أو الإنجليزي، أو رقم السورة.
  bool _matches(SurahInfo s) {
    final q = _query.trim();
    if (q.isEmpty) return true;
    final n = int.tryParse(_latinDigits(q));
    if (n != null) return s.number == n;
    return _plain(s.nameAr).contains(_plain(q)) ||
        s.nameEn.toLowerCase().contains(q.toLowerCase());
  }

  static String _plain(String s) => s
      .replaceAll(RegExp('[ً-ٰٟ]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  static String _latinDigits(String s) => s.replaceAllMapped(
    RegExp('[٠-٩]'),
    (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final last = _positions.lastPosition;
    final lastSurah = last == null ? null : surahsList[last.surah - 1];
    final results = surahsList.where(_matches).toList();

    return Scaffold(
      backgroundColor: _paper,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _Header(
              title: l10n.quranTitle,
              subtitle: l10n.quranSurahsCount,
              lastSurah: lastSurah,
              lastPage: last?.page ?? 0,
              onContinue: lastSurah == null ? null : () => _open(lastSurah),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  for (final (i, (icon, label, screen)) in [
                    (
                      Icons.bookmark_rounded,
                      trText(context, 'العلامات', 'Bookmarks'),
                      const BookmarksScreen() as Widget,
                    ),
                    (
                      Icons.psychology_rounded,
                      trText(context, 'خطة الحفظ', 'Memorization plan'),
                      const HifzScreen(),
                    ),
                    (
                      Icons.event_available_rounded,
                      trText(context, 'الختمة', 'Khatma'),
                      const KhatmaScreen(),
                    ),
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _Shortcut(icon: icon, label: label, onTap: () => _push(screen)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: trText(
                    context,
                    'ابحث باسم السورة أو رقمها',
                    'Search by surah name or number',
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, color: _gold),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.7),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _gold.withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: _gold.withValues(alpha: 0.25),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _gold, width: 1.4),
                  ),
                ),
              ),
            ),
          ),
          if (results.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  trText(context, 'لا توجد سورة بهذا الاسم', 'No matching surah'),
                  style: TextStyle(color: _ink.withValues(alpha: 0.6)),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.separated(
                itemCount: results.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  indent: 70,
                  color: _gold.withValues(alpha: 0.15),
                ),
                itemBuilder: (context, i) => _SurahRow(
                  surah: results[i],
                  verseLabel: l10n.quranVerse,
                  isLastRead: results[i].number == last?.surah,
                  onTap: () => _open(results[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  static const Color _gold = Color(0xFF9A7B3C);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _gold.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, color: _gold),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1B16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _arabicDigits(int n) => n
    .toString()
    .split('')
    .map((d) => String.fromCharCode(0x0660 + int.parse(d)))
    .join();

/// لوحة العنوان: تدرج زمردي مع زخرفة نجمية خفيفة وبطاقة «متابعة القراءة».
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.lastSurah,
    required this.lastPage,
    required this.onContinue,
  });

  final String title;
  final String subtitle;
  final SurahInfo? lastSurah;
  final int lastPage;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 18, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.heroMid, AppColors.heroEnd],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -30,
            top: -20,
            child: CustomPaint(
              size: const Size(150, 150),
              painter: _StarPainter(
                Colors.white.withValues(alpha: 0.07),
                filled: false,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.3,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 15,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: onContinue,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD8B46A),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.auto_stories_rounded,
                            color: Color(0xFF3A2A08),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lastSurah == null
                                    ? trText(
                                        context,
                                        'ابدأ القراءة',
                                        'Start reading',
                                      )
                                    : trText(
                                        context,
                                        'متابعة القراءة',
                                        'Continue reading',
                                      ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                              ),
                              Text(
                                lastSurah == null
                                    ? trText(
                                        context,
                                        'اختر سورة من الفهرس',
                                        'Pick a surah below',
                                      )
                                    : '${trText(context, 'سورة', 'Surah')} ${lastSurah!.nameAr} • ${trText(context, 'صفحة', 'page')} ${_arabicDigits(lastPage + 1)}',
                                style: const TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (onContinue != null)
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: Colors.white70,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// صف السورة: رقمها في نجمة ثمانية ذهبية، الاسم بخط أميري، النوع وعدد الآيات.
class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.verseLabel,
    required this.isLastRead,
    required this.onTap,
  });

  final SurahInfo surah;
  final String verseLabel;
  final bool isLastRead;
  final VoidCallback onTap;

  static const _ink = Color(0xFF1F1B16);
  static const _gold = Color(0xFF9A7B3C);

  @override
  Widget build(BuildContext context) {
    final medinan = surah.revelation == 'Medinan';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              width: 50,
              height: 50,
              child: CustomPaint(
                painter: _StarPainter(_gold, filled: isLastRead),
                child: Center(
                  child: Text(
                    _arabicDigits(surah.number),
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isLastRead ? Colors.white : _gold,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.nameAr,
                    style: const TextStyle(
                      fontFamily: 'AmiriQuran',
                      fontSize: 22,
                      color: _ink,
                      height: 1.5,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        medinan
                            ? Icons.mosque_rounded
                            : Icons.brightness_3_rounded,
                        size: 13,
                        color: medinan ? AppColors.primary : _gold,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${surah.nameEn} • ${medinan ? trText(context, 'مدنية', 'Medinan') : trText(context, 'مكية', 'Meccan')} • '
                          '${surah.versesCount} $verseLabel',
                          style: TextStyle(
                            fontSize: 12,
                            color: _ink.withValues(alpha: 0.55),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_left_rounded,
              color: _gold.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}

/// نجمة ثمانية (مربعان متداخلان) — الزخرفة الشائعة لأرقام السور في المصاحف.
class _StarPainter extends CustomPainter {
  _StarPainter(this.color, {required this.filled});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.86;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + i * math.pi / 8;
      final radius = i.isEven ? r : r * 0.8;
      final p = c + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    if (filled) {
      canvas.drawPath(path, Paint()..color = color);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color,
    );
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = filled
            ? Colors.white.withValues(alpha: 0.6)
            : color.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) =>
      old.color != color || old.filled != filled;
}
