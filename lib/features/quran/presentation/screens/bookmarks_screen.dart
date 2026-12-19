import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/tr_text.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../data/quran_bookmarks.dart';
import '../../data/quran_page_position_datasource.dart';
import '../../data/quran_repository.dart';
import '../../data/surahs_data.dart';
import 'surah_reader_screen.dart';

/// الآيات المحفوظة كعلامات، مع نص كل آية والانتقال إليها.
class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  static const Color _paper = Color(0xFFFBF5E6);
  static const Color _ink = Color(0xFF1F1B16);
  static const Color _gold = Color(0xFF9A7B3C);

  late final QuranBookmarks _store = QuranBookmarks(ref.read(sharedPreferencesProvider));
  final Map<AyahRef, Future<String>> _texts = {};

  Future<String> _text(AyahRef b) => _texts.putIfAbsent(b, () async {
        final verses = await QuranRepository.instance.getVerses(b.surah);
        return mushafDisplayText(verses.firstWhere((v) => v.number == b.ayah).text);
      });

  Future<void> _open(AyahRef b) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          surah: surahsList[b.surah - 1],
          initialVerse: b.ayah,
          positionDatasource: QuranPagePositionDatasource(ref.read(sharedPreferencesProvider)),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final items = _store.all();
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: _paper,
        foregroundColor: _ink,
        title: Text(trText(context, 'العلامات', 'Bookmarks'), style: const TextStyle(color: _ink)),
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  trText(
                    context,
                    'اضغط على أي آية في المصحف ثم «إضافة علامة».',
                    'Tap any ayah in the mushaf, then “Add bookmark”.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _ink.withValues(alpha: 0.7)),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => Divider(color: _gold.withValues(alpha: 0.2)),
              itemBuilder: (context, i) {
                final b = items[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: FutureBuilder<String>(
                    future: _text(b),
                    builder: (_, snap) => Text(
                      snap.data ?? '',
                      textDirection: TextDirection.rtl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'AmiriQuran',
                        fontSize: 20,
                        height: 1.9,
                        color: _ink,
                      ),
                    ),
                  ),
                  subtitle: Text(
                    '${surahsList[b.surah - 1].nameAr} • ${trText(context, 'آية', 'Ayah')} ${b.ayah}',
                    style: const TextStyle(color: _gold, fontWeight: FontWeight.w700),
                  ),
                  trailing: IconButton(
                    tooltip: trText(context, 'إزالة العلامة', 'Remove bookmark'),
                    icon: const Icon(Icons.bookmark_remove_rounded, color: _gold),
                    onPressed: () async {
                      await _store.toggle(b.surah, b.ayah);
                      if (mounted) setState(() {});
                    },
                  ),
                  onTap: () => _open(b),
                );
              },
            ),
    );
  }
}
