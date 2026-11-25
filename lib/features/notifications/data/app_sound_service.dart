import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../domain/adhkar_sound.dart';
import '../domain/muezzin.dart';

/// مصدر التشغيل الحالي (لربط أيقونة التشغيل/الإيقاف بالعنصر المعروض).
String adhanSourceId(String muezzinId) => 'adhan:$muezzinId';
String adhkarSourceId(String soundId) => 'adhkar:$soundId';

/// معاينة أصوات الأذان والأذكار داخل التطبيق.
///
/// يُشغَّل الصوت أصلياً من `res/raw` في الأندرويد (نفس الملفات التي تستخدمها
/// إشعارات الأذان)، فلا حاجة لنسخة ثانية في Flutter assets، وهذا يقلّص حجم التطبيق.
class AppSoundService {
  AppSoundService._() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'completed') _setPlayState(false, null);
    });
  }

  static final AppSoundService instance = AppSoundService._();

  static const MethodChannel _channel = MethodChannel('app.munadi/sound');

  /// الحالة الحالية للتشغيل: (يعمل التشغيل، معرف المصدر مثل adhan:makkah أو adhkar:default).
  /// استخدم [ValueListenableBuilder] لربط أيقونة التشغيل/الإيقاف به.
  final ValueNotifier<({bool isPlaying, String? sourceId})> playState =
      ValueNotifier((isPlaying: false, sourceId: null));

  void _setPlayState(bool isPlaying, String? sourceId) {
    playState.value = (isPlaying: isPlaying, sourceId: sourceId);
  }

  /// تشغيل صوت الأذان للمؤذن المختار. [volume] 0.0–1.0 (افتراضي 1.0).
  Future<void> playAdhanForMuezzin(String muezzinId, {double volume = 1.0}) async {
    if (Muezzins.isSilent(muezzinId)) return;
    final m = Muezzins.getById(muezzinId);
    return _play(m.rawResource, adhanSourceId(muezzinId), volume);
  }

  /// تشغيل صوت تذكير الأذكار المختار. [volume] 0.0–1.0 (افتراضي 1.0).
  Future<void> playAdhkarSound(String soundId, {double volume = 1.0}) async {
    if (AdhkarSounds.isSilent(soundId)) return;
    final s = AdhkarSounds.getById(soundId);
    return _play(s.rawResource, adhkarSourceId(soundId), volume);
  }

  /// تشغيل صوت تذكير الأذكار الافتراضي (للأذكار داخل التطبيق).
  Future<void> playAdhkarReminder({double volume = 1.0}) =>
      playAdhkarSound(AdhkarSounds.defaultId, volume: volume);

  Future<void> _play(String rawName, String sourceId, double volume) async {
    if (rawName.isEmpty) return;
    _setPlayState(true, sourceId);
    try {
      final ok = await _channel.invokeMethod<bool>('playRaw', {
        'name': rawName,
        'volume': volume.clamp(0.0, 1.0),
      });
      if (ok != true) _setPlayState(false, null);
    } catch (e, st) {
      _setPlayState(false, null);
      if (kDebugMode) {
        debugPrint('AppSoundService: failed to play $rawName: $e');
        debugPrintStack(stackTrace: st);
      }
    }
  }

  /// تحديث مستوى صوت التشغيل الحالي مباشرة (0.0–1.0).
  /// مفيد لمزامنة سلايدر الصوت مع معاينة الأذان/الأذكار.
  Future<void> setPlaybackVolume(double volume) async {
    try {
      await _channel.invokeMethod('setVolume', {'volume': volume.clamp(0.0, 1.0)});
    } catch (_) {
      // تجاهل أي أخطاء في حالة عدم جاهزية المشغل
    }
  }

  /// إيقاف التشغيل الحالي.
  Future<void> stop() async {
    _setPlayState(false, null);
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }

  /// يعيد true إذا كان المصدر [sourceId] هو الذي يُشغّل حالياً.
  bool isPlayingSource(String sourceId) {
    final state = playState.value;
    return state.isPlaying && state.sourceId == sourceId;
  }

  void dispose() => stop();
}
