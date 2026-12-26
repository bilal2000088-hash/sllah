import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sllah/main.dart' as app;

// جولة في شاشات التطبيق الرئيسية مع صورة لكل شاشة، تُشغَّل في محاكي الآيفون.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  testWidgets('tour', (tester) async {
    app.main();
    await wait(tester, 12);
    await binding.takeScreenshot('1-home');

    final tabs = find.byType(NavigationDestination);
    expect(tabs, findsNWidgets(5));
    const names = ['', '2-qibla', '3-quran', '5-tasbeeh', '6-settings'];
    for (var i = 1; i < 5; i++) {
      await tester.tap(tabs.at(i));
      await wait(tester, 4);
      if (i == 3) {
        // عدّ ثلاث تسبيحات.
        final center = tester.getCenter(find.byType(Scaffold).last);
        for (var k = 0; k < 3; k++) {
          await tester.tapAt(center);
          await wait(tester, 1);
        }
      }
      await binding.takeScreenshot(names[i]);
      if (i == 2) {
        final fatiha = find.textContaining('الفاتحة');
        final first = fatiha.evaluate().isNotEmpty ? fatiha.first : find.textContaining('Fatiha').first;
        await tester.tap(first);
        await wait(tester, 6);
        await binding.takeScreenshot('4-surah');
        await tester.binding.handlePopRoute();
        await wait(tester, 2);
      }
    }
  });
}
