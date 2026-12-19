import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/providers/shared_preferences_provider.dart';

enum UpdateStage { none, available, downloading, ready }

/// واجهة رقيقة فوق خدمة تحديث Google Play حتى يمكن استبدالها في الاختبارات.
class PlayUpdateService {
  const PlayUpdateService();

  bool get supported => !kIsWeb && Platform.isAndroid;
  Future<AppUpdateInfo> check() => InAppUpdate.checkForUpdate();
  Future<AppUpdateResult> startFlexible() => InAppUpdate.startFlexibleUpdate();
  Future<AppUpdateResult> startImmediate() => InAppUpdate.performImmediateUpdate();
  Future<void> install() => InAppUpdate.completeFlexibleUpdate();
  Stream<InstallStatus> get status => InAppUpdate.installUpdateListener;
}

final playUpdateServiceProvider = Provider((_) => const PlayUpdateService());

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, UpdateStage>(AppUpdateNotifier.new);

/// يفحص وجود إصدار أحدث في المتجر عند فتح التطبيق والعودة إليه.
/// أي خطأ (لا إنترنت، أو تثبيت من خارج المتجر) يعني ببساطة عدم ظهور التنبيه.
class AppUpdateNotifier extends Notifier<UpdateStage> {
  /// بعد «لاحقاً» لا نذكّر بالإصدار نفسه قبل هذه المدة.
  static const snooze = Duration(days: 3);
  static const _recheckAfter = Duration(hours: 6);

  /// أعلى أولوية في Google Play: للأعطال الخطيرة فقط، وتفتح شاشة التحديث مباشرة.
  static const _urgentPriority = 5;

  static const _snoozedVersionKey = 'update_snoozed_version';
  static const _snoozedAtKey = 'update_snoozed_at';

  late SharedPreferences _prefs;
  late PlayUpdateService _service;
  int _version = 0;
  DateTime? _checkedAt;
  bool _urgentShown = false;

  @override
  UpdateStage build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    _service = ref.watch(playUpdateServiceProvider);
    if (!_service.supported) return UpdateStage.none;

    final lifecycle = AppLifecycleListener(onResume: () {
      final last = _checkedAt;
      if (last == null || DateTime.now().difference(last) > _recheckAfter) check();
    });
    final sub = _service.status.listen(_onStatus, onError: (_) {});
    ref.onDispose(() {
      lifecycle.dispose();
      sub.cancel();
    });
    Future.microtask(check);
    return UpdateStage.none;
  }

  Future<void> check() async {
    if (state == UpdateStage.downloading || state == UpdateStage.ready) return;
    _checkedAt = DateTime.now();
    try {
      final info = await _service.check();
      _version = info.availableVersionCode ?? 0;
      if (info.installStatus == InstallStatus.downloaded) {
        state = UpdateStage.ready;
        return;
      }
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        state = UpdateStage.none;
        return;
      }
      if (info.updatePriority >= _urgentPriority && info.immediateUpdateAllowed && !_urgentShown) {
        _urgentShown = true;
        await _service.startImmediate();
        // العودة إلى هنا تعني أن المستخدم أغلق الشاشة دون تحديث، فيبقى التنبيه العادي.
        state = info.flexibleUpdateAllowed ? UpdateStage.available : UpdateStage.none;
        return;
      }
      state = info.flexibleUpdateAllowed && !_snoozed ? UpdateStage.available : UpdateStage.none;
    } catch (e) {
      debugPrint('update check failed: $e');
    }
  }

  Future<void> start() async {
    if (state != UpdateStage.available) return;
    state = UpdateStage.downloading;
    try {
      final result = await _service.startFlexible();
      switch (result) {
        case AppUpdateResult.success:
          state = UpdateStage.ready;
        case AppUpdateResult.userDeniedUpdate:
          later();
        case AppUpdateResult.inAppUpdateFailed:
          _retry();
      }
    } catch (e) {
      debugPrint('update download failed: $e');
      _retry();
    }
  }

  /// يثبّت النسخة المنزّلة ويعيد تشغيل التطبيق.
  Future<void> install() async {
    try {
      await _service.install();
    } catch (e) {
      debugPrint('update install failed: $e');
      _retry();
    }
  }

  void later() {
    _prefs.setInt(_snoozedVersionKey, _version);
    _prefs.setInt(_snoozedAtKey, DateTime.now().millisecondsSinceEpoch);
    state = UpdateStage.none;
  }

  bool get _snoozed {
    if (_prefs.getInt(_snoozedVersionKey) != _version) return false;
    final at = DateTime.fromMillisecondsSinceEpoch(_prefs.getInt(_snoozedAtKey) ?? 0);
    return DateTime.now().difference(at).abs() < snooze;
  }

  void _onStatus(InstallStatus status) {
    switch (status) {
      case InstallStatus.downloaded:
        state = UpdateStage.ready;
      case InstallStatus.failed || InstallStatus.canceled:
        if (state == UpdateStage.downloading) _retry();
      default:
        break;
    }
  }

  /// فحص جديد بدل إظهار الزر مباشرة: معلومات التحديث السابقة لا تصلح لمحاولة ثانية.
  void _retry() {
    state = UpdateStage.none;
    check();
  }
}
