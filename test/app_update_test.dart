import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sllah/features/app_update/app_update_provider.dart';
import 'package:sllah/features/app_update/update_banner.dart';
import 'package:sllah/l10n/app_localizations.dart';
import 'package:sllah/shared/providers/shared_preferences_provider.dart';

class FakePlay implements PlayUpdateService {
  int version = 14;
  int priority = 0;
  bool available = true;
  bool fail = false;
  InstallStatus installed = InstallStatus.unknown;
  AppUpdateResult? flexibleResult;
  final download = Completer<AppUpdateResult>();
  final statuses = StreamController<InstallStatus>.broadcast();
  int checks = 0, immediate = 0, installs = 0;

  @override
  bool get supported => true;
  @override
  Future<AppUpdateInfo> check() async {
    checks++;
    if (fail) throw Exception('not from Play');
    return AppUpdateInfo(
      updateAvailability:
          available ? UpdateAvailability.updateAvailable : UpdateAvailability.updateNotAvailable,
      immediateUpdateAllowed: true,
      immediateAllowedPreconditions: const [],
      flexibleUpdateAllowed: true,
      flexibleAllowedPreconditions: const [],
      availableVersionCode: version,
      installStatus: installed,
      packageName: 'app.munadi',
      clientVersionStalenessDays: null,
      updatePriority: priority,
    );
  }

  @override
  Future<AppUpdateResult> startFlexible() async => flexibleResult ?? await download.future;
  @override
  Future<AppUpdateResult> startImmediate() async {
    immediate++;
    return AppUpdateResult.userDeniedUpdate;
  }

  @override
  Future<void> install() async => installs++;
  @override
  Stream<InstallStatus> get status => statuses.stream;
}

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<ProviderContainer> open(FakePlay play) async {
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      playUpdateServiceProvider.overrideWithValue(play),
    ]);
    addTearDown(c.dispose);
    c.listen(appUpdateProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  TestWidgetsFlutterBinding.ensureInitialized();

  test('nothing is shown without an update or outside Google Play', () async {
    expect((await open(FakePlay()..available = false)).read(appUpdateProvider), UpdateStage.none);
    expect((await open(FakePlay()..fail = true)).read(appUpdateProvider), UpdateStage.none);
  });

  test('later hides this version for a while, but a newer one shows', () async {
    final c = await open(FakePlay());
    expect(c.read(appUpdateProvider), UpdateStage.available);
    c.read(appUpdateProvider.notifier).later();
    expect((await open(FakePlay())).read(appUpdateProvider), UpdateStage.none);
    expect((await open(FakePlay()..version = 15)).read(appUpdateProvider), UpdateStage.available);

    final old = DateTime.now().subtract(const Duration(days: 4)).millisecondsSinceEpoch;
    await prefs.setInt('update_snoozed_at', old);
    expect((await open(FakePlay())).read(appUpdateProvider), UpdateStage.available);
  });

  test('declining the Play dialog counts as later', () async {
    final c = await open(FakePlay()..flexibleResult = AppUpdateResult.userDeniedUpdate);
    await c.read(appUpdateProvider.notifier).start();
    expect(c.read(appUpdateProvider), UpdateStage.none);
    expect((await open(FakePlay())).read(appUpdateProvider), UpdateStage.none);
  });

  test('a cancelled download offers the update again', () async {
    final play = FakePlay();
    final c = await open(play);
    unawaited(c.read(appUpdateProvider.notifier).start());
    await pumpEventQueue();
    expect(c.read(appUpdateProvider), UpdateStage.downloading);
    play.statuses.add(InstallStatus.canceled);
    await pumpEventQueue();
    expect(c.read(appUpdateProvider), UpdateStage.available);
  });

  test('an update downloaded earlier is ready to install', () async {
    final c = await open(FakePlay()..installed = InstallStatus.downloaded);
    expect(c.read(appUpdateProvider), UpdateStage.ready);
  });

  test('only top priority opens the full screen flow, once', () async {
    final normal = FakePlay()..priority = 4;
    await open(normal);
    expect(normal.immediate, 0);
    final urgent = FakePlay()..priority = 5;
    final c = await open(urgent);
    await c.read(appUpdateProvider.notifier).check();
    expect(urgent.immediate, 1);
    expect(c.read(appUpdateProvider), UpdateStage.available);
  });

  testWidgets('banner goes from update to restart in Arabic', (tester) async {
    final play = FakePlay();
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        playUpdateServiceProvider.overrideWithValue(play),
      ],
      child: const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: UpdateBanner()),
      ),
    ));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('تحديث'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    play.download.complete(AppUpdateResult.success);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('إعادة التشغيل'));
    expect(play.installs, 1);
    expect(tester.takeException(), isNull);
  });
}
