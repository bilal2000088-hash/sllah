import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../data/quran_page_position_datasource.dart';
import '../../data/surahs_data.dart';
import 'surah_reader_screen.dart';

/// صفحة فهرس المصحف — تصميم مصحف احترافي أنيق.
class QuranScreen extends ConsumerWidget {
  const QuranScreen({super.key});

  static const Color _paper = Color(0xFFF5F0E8);
  static const Color _paperDark = Color(0xFFEDE6DC);
  static const Color _ink = Color(0xFF2C2A26);
  static const Color _inkSecondary = Color(0xFF5C574F);
  static const Color _border = Color(0xFFDDD6CC);
  static const Color _accent = Color(0xFF8B7355);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final prefs = ref.read(sharedPreferencesProvider);
    final positionDatasource = QuranPagePositionDatasource(prefs);
    return Scaffold(
      backgroundColor: _paper,
      body: CustomScrollView(
        slivers: [
          // شريط علوي أنيق
          SliverAppBar(
            expandedHeight: 0,
            floating: true,
            backgroundColor: _paper,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
              l10n.quranIndex,
              style: GoogleFonts.amiri(
                color: _ink,
                fontWeight: FontWeight.w700,
                fontSize: 22,
              ),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                icon: Icon(Icons.bookmark_border_rounded, color: _ink),
                onPressed: () {},
                tooltip: l10n.quranBookmark,
              ),
            ],
          ),
          // رأس الصفحة — لوحة عنوان المصحف
          SliverToBoxAdapter(
            child: _QuranHeader(
              title: l10n.quranTitle,
              subtitle: l10n.quranSurahsCount,
              accentColor: _accent,
              inkColor: _ink,
            ),
          ),
          // قائمة السور
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final surah = surahsList[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MushafSurahTile(
                      surah: surah,
                      paper: _paperDark,
                      ink: _ink,
                      inkSecondary: _inkSecondary,
                      borderColor: _border,
                      accentColor: _accent,
                      verseLabel: l10n.quranVerse,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SurahReaderScreen(
                              surah: surah,
                              positionDatasource: positionDatasource,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
                childCount: surahsList.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// لوحة عنوان المصحف — إطار زخرفي وعنوان بخط مصحفي.
class _QuranHeader extends StatelessWidget {
  const _QuranHeader({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.inkColor,
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final Color inkColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.06),
            accentColor.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // زخرفة علوية
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: i == 2 ? 24 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.4 + (i == 2 ? 0.3 : 0.0)),
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: GoogleFonts.amiri(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: inkColor,
              height: 1.25,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Container(
            width: 60,
            height: 2,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: GoogleFonts.amiri(
              fontSize: 15,
              color: inkColor.withValues(alpha: 0.75),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة سورة — تصميم أنيق مع شارة مكية/مدنية.
class _MushafSurahTile extends StatelessWidget {
  const _MushafSurahTile({
    required this.surah,
    required this.paper,
    required this.ink,
    required this.inkSecondary,
    required this.borderColor,
    required this.accentColor,
    required this.verseLabel,
    required this.onTap,
  });

  final SurahInfo surah;
  final Color paper;
  final Color ink;
  final Color inkSecondary;
  final Color borderColor;
  final Color accentColor;
  final String verseLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isMedinan = surah.revelation == 'Medinan';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: accentColor.withValues(alpha: 0.08),
        highlightColor: accentColor.withValues(alpha: 0.05),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            textDirection: TextDirection.rtl,
            children: [
              // رقم السورة في شكل مصحفي
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accentColor.withValues(alpha: 0.15),
                      accentColor.withValues(alpha: 0.08),
                    ],
                  ),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '${surah.number}',
                  style: GoogleFonts.amiri(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // اسم السورة ومعلومات
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      textDirection: TextDirection.rtl,
                      children: [
                        Flexible(
                          child: Text(
                            surah.nameAr,
                            style: GoogleFonts.amiri(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: ink,
                              height: 1.3,
                            ),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: (isMedinan ? AppColors.primary : accentColor)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: (isMedinan ? AppColors.primary : accentColor)
                                  .withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            isMedinan ? 'مدنية' : 'مكية',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isMedinan ? AppColors.primary : accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      textDirection: TextDirection.ltr,
                      children: [
                        Text(
                          '${surah.versesCount} $verseLabel',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          surah.nameEn,
                          style: TextStyle(
                            fontSize: 13,
                            color: inkSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: accentColor.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
