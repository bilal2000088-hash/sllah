import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/l10n/tr_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/providers/shared_preferences_provider.dart';
import '../../data/hifz_plan.dart';
import '../../data/surahs_data.dart';
import 'surah_reader_screen.dart';

/// خطة الحفظ: ورد جديد كل يوم ومراجعة، مع فتح التسميع على الآيات المطلوبة.
class HifzScreen extends ConsumerStatefulWidget {
  const HifzScreen({super.key});

  @override
  ConsumerState<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends ConsumerState<HifzScreen> {
  late final HifzStore _store = HifzStore(ref.read(sharedPreferencesProvider));
  late HifzPlan? _plan = _store.load();
  bool _picking = false;

  // اختيارات الخطة الجديدة. نبدأ بسورة الملك: من أكثر السور التي يبدأ الناس بحفظها.
  int _surah = 67;
  int _perDay = 3;

  Future<void> _save(HifzPlan plan) async {
    await _store.save(plan);
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _picking = false;
    });
  }

  void _open(int surah, (int, int) range, {required bool hidden}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          surah: surahsList[surah - 1],
          initialVerse: range.$1,
          recitePortion: hidden ? range : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    final picking = plan == null || _picking;
    return Scaffold(
      appBar: AppBar(
        title: Text(trText(context, 'خطة الحفظ', 'Memorization plan')),
        actions: [
          if (!picking)
            TextButton(
              onPressed: () => setState(() => _picking = true),
              child: Text(trText(context, 'تغيير السورة', 'Change surah')),
            ),
        ],
      ),
      body: picking ? _picker(context) : _planView(context, plan),
    );
  }

  Widget _picker(BuildContext context) {
    final theme = Theme.of(context);
    final total = surahsList[_surah - 1].versesCount;
    final days = (total / _perDay).ceil();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<int>(
          initialValue: _surah,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: trText(context, 'السورة', 'Surah'),
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final s in surahsList)
              DropdownMenuItem(
                value: s.number,
                child: Text(
                  Localizations.localeOf(context).languageCode == 'ar'
                      ? '${s.number}. ${s.nameAr}'
                      : '${s.number}. ${s.nameEn}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _surah = v ?? _surah),
        ),
        const SizedBox(height: 20),
        Text(
          trText(context, 'آيات جديدة كل يوم', 'New ayahs a day'),
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final n in const [1, 3, 5, 10])
              ChoiceChip(
                label: Text('$n'),
                selected: _perDay == n,
                onSelected: (_) => setState(() => _perDay = n),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          trText(context, 'مدة حفظ السورة: {n}', 'Time to finish the surah: {n}')
              .replaceAll('{n}', trDays(context, days)),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => _save(HifzPlan(
            surah: _surah,
            totalAyahs: total,
            perDay: _perDay,
            completed: _plan?.completed ?? const [],
          )),
          child: Text(trText(context, 'ابدأ الحفظ', 'Start memorizing')),
        ),
        if (_plan != null)
          TextButton(
            onPressed: () => setState(() => _picking = false),
            child: Text(trText(context, 'إلغاء', 'Cancel')),
          ),
      ],
    );
  }

  Widget _planView(BuildContext context, HifzPlan plan) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final doneToday = plan.doneOn(now);
    final fresh = plan.newRange;
    final review = plan.reviewRange;

    Widget task(IconData icon, String title, (int, int) range) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(icon, color: AppColors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      range.$1 == range.$2
                          ? '${trText(context, 'آية', 'Ayah')} ${range.$1}'
                          : '${trText(context, 'الآيات', 'Ayahs')} ${range.$1}–${range.$2}',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _open(plan.surah, range, hidden: false),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: Text(trText(context, 'اقرأ', 'Read')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => _open(plan.surah, range, hidden: true),
                        icon: const Icon(Icons.mic_rounded, size: 18),
                        label: Text(trText(context, 'سمّع', 'Recite')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  '${trText(context, 'سورة', 'Surah')} ${surahsList[plan.surah - 1].nameAr}',
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: plan.memorized / plan.totalAyahs,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 8),
                Text('${plan.memorized} / ${plan.totalAyahs}', textDirection: TextDirection.ltr),
              ],
            ),
          ),
        ),
        if (plan.surahComplete) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              trText(context, 'ما شاء الله! أتممت حفظ السورة 🤍',
                  'Masha’Allah, you finished this surah 🤍'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          FilledButton(
            onPressed: () => setState(() => _picking = true),
            child: Text(trText(context, 'اختر السورة التالية', 'Choose the next surah')),
          ),
          const SizedBox(height: 14),
        ],
        if (fresh != null && !doneToday)
          task(Icons.auto_awesome_rounded, trText(context, 'الحفظ الجديد', 'New today'), fresh),
        if (review != null)
          task(Icons.replay_rounded, trText(context, 'المراجعة', 'Review'), review),
        if (fresh != null && doneToday)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              trText(context, 'أنجزت ورد اليوم، نلتقي غداً إن شاء الله',
                  'Done for today. See you tomorrow, insha’Allah'),
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
            ),
          ),
        if (fresh != null && !doneToday)
          FilledButton.icon(
            onPressed: () => _save(plan.markDone(now)),
            icon: const Icon(Icons.check_rounded),
            label: Text(trText(context, 'حفظت ورد اليوم', "I memorized today's ayahs")),
          ),
        if (plan.completed.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            trText(context, 'سور أتممت حفظها (اضغط للمراجعة)',
                'Completed surahs (tap to review)'),
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final n in plan.completed)
                ActionChip(
                  label: Text(surahsList[n - 1].nameAr),
                  onPressed: () => _open(n, (1, surahsList[n - 1].versesCount), hidden: true),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
