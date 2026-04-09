import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import '../domain/adhkar_sound.dart';
import '../domain/muezzin.dart';

/// مصدر التشغيل الحالي (لربط أيقونة التشغيل/الإيقاف بالعنصر المعروض).
String adhanSourceId(String muezzinId) => 'adhan:$muezzinId';
String adhkarSourceId(String soundId) => 'adhkar:$soundId';

/// تشغيل أصوات الأذان والأذكار من الـ assets داخل التطبيق.
/// يدعم أكثر من مؤذن عبر [playAdhanForMuezzin] وصوت تذكير الأذكار عبر [playAdhkarSound].
class AppSoundService {
  AppSoundService._() {
    _player.onPlayerComplete.listen((_) => _setPlayState(false, null));
  }

  static final AppSoundService instance = AppSoundService._();

  final AudioPlayer _player = AudioPlayer();

  /// الحالة الحالية للتشغيل: (يعمل التشغيل، معرف المصدر مثل adhan:makkah أو adhkar:default).
  /// استخدم [ValueListenableBuilder] لربط أيقونة التشغيل/الإيقاف به.
  final ValueNotifier<({bool isPlaying, String? sourceId})> playState =
      ValueNotifier((isPlaying: false, sourceId: null));

  void _setPlayState(bool isPlaying, String? sourceId) {
    playState.value = (isPlaying: isPlaying, sourceId: sourceId);
  }

  /// مسار الـ asset كما يتوقعه AssetSource (بدون بادئة assets/ إن وُجدت).
  static String _pathForAssetSource(String path) {
    if (path.startsWith('assets/')) return path.replaceFirst('assets/', '');
    return path;
  }

  /// تشغيل صوت الأذان للمؤذن المختار. [volume] 0.0–1.0 (افتراضي 1.0).
  Future<void> playAdhanForMuezzin(String muezzinId, {double volume = 1.0}) async {
    if (Muezzins.isSilent(muezzinId)) return;
    final m = Muezzins.getById(muezzinId);
    _setPlayState(true, adhanSourceId(muezzinId));
    return _play(m.assetPath, volume: volume);
  }

  /// تشغيل صوت تذكير الأذكار المختار. [volume] 0.0–1.0 (افتراضي 1.0).
  Future<void> playAdhkarSound(String soundId, {double volume = 1.0}) async {
    if (AdhkarSounds.isSilent(soundId)) return;
    final s = AdhkarSounds.getById(soundId);
    _setPlayState(true, adhkarSourceId(soundId));
    return _play(s.assetPath, volume: volume);
  }

  /// تشغيل صوت تذكير الأذكار الافتراضي (للأذكار داخل التطبيق).
  Future<void> playAdhkarReminder({double volume = 1.0}) =>
      playAdhkarSound(AdhkarSounds.defaultId, volume: volume);

  Future<void> _play(String assetPath, {double volume = 1.0}) async {
    try {
      await _player.stop();
      final sourcePath = _pathForAssetSource(assetPath);
      await _player.play(AssetSource(sourcePath));
      await _player.setVolume(volume.clamp(0.0, 1.0));
    } catch (e, st) {
      _setPlayState(false, null);
      if (kDebugMode) {
        debugPrint('AppSoundService: failed to play $assetPath: $e');
        debugPrintStack(stackTrace: st);
      }
    }
  }

  /// تحديث مستوى صوت التشغيل الحالي مباشرة (0.0–1.0).
  /// مفيد لمزامنة سلايدر الصوت مع معاينة الأذان/الأذكار.
  Future<void> setPlaybackVolume(double volume) async {
    try {
      await _player.setVolume(volume.clamp(0.0, 1.0));
    } catch (_) {
      // تجاهل أي أخطاء في حالة عدم جاهزية المشغل
    }
  }

  /// إيقاف التشغيل الحالي.
  Future<void> stop() async {
    _setPlayState(false, null);
    await _player.stop();
  }

  /// يعيد true إذا كان المصدر [sourceId] هو الذي يُشغّل حالياً.
  bool isPlayingSource(String sourceId) {
    final state = playState.value;
    return state.isPlaying && state.sourceId == sourceId;
  }

  void dispose() => _player.dispose();
}
