import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sllah/core/l10n/tr_text.dart';
import 'package:sllah/features/prayer_times/domain/entities/prayer.dart';
import 'package:sllah/features/prayer_times/domain/entities/prayer_time.dart';
import 'package:sllah/features/widget/widget_sync.dart';

void main() {
  test('every trText string has Indonesian, Turkish and Urdu translations', () {
    final call = RegExp(
      r"""(?:trText\(\s*\w+|trLang\(\s*lang),\s*(?:'(?:[^'\\]|\\.)*'|"[^"]*")\s*,\s*(?:'((?:[^'\\]|\\.)*)'|"([^"]*)")""",
    );
    final missing = <String>{};
    var found = 0;
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      for (final m in call.allMatches(f.readAsStringSync())) {
        found++;
        final en = m[1] ?? m[2]!;
        if (!trTable.containsKey(en)) missing.add(en);
      }
    }
    expect(found, greaterThan(90));
    expect(missing, isEmpty);
  });

  test('translated templates keep their placeholder', () {
    trTable.forEach((en, t) {
      for (final s in [t.$1, t.$2, t.$3]) {
        expect(s.contains('{n}'), en.contains('{n}'), reason: en);
      }
    });
  });

  test('widget schedule has five ordered prayers per day in the app language', () async {
    await initializeDateFormatting();
    final day = DateTime(2026, 12, 20);
    final pt = PrayerTime(
      date: day,
      sunrise: DateTime(2026, 12, 20, 7),
      prayers: [
        for (final (i, t) in PrayerType.values.indexed)
          Prayer(type: t, time: DateTime(2026, 12, 20, 5 + i * 3, 30)),
      ],
    );
    final s = buildWidgetSchedule([pt, pt], 'tr', use24: true);
    final prayers = s['prayers'] as List;
    expect(prayers.length, 10);
    expect(prayers[1]['name'], 'Öğle');
    expect(prayers[1]['short'], '08:30');
    expect(s['rtl'], isFalse);
    expect(buildWidgetSchedule([pt], 'ur', use24: false)['rtl'], isTrue);
  });
}
