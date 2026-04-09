import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// قارئ واحد — معرف المجلد في everyayah واسمه بالعربية.
class QuranReciter {
  const QuranReciter({required this.id, required this.nameAr});
  final String id;
  final String nameAr;
}

/// قائمة القراء المتاحة (everyayah.com).
const List<QuranReciter> kQuranReciters = [
  QuranReciter(id: 'Alafasy_128kbps', nameAr: 'مشاري راشد العفاسي'),
  QuranReciter(id: 'Abdul_Basit_Murattal_192kbps', nameAr: 'عبد الباسط عبد الصمد (مرتّل)'),
  QuranReciter(id: 'Abdullah_Basfar_192kbps', nameAr: 'عبد الله بصفر'),
  QuranReciter(id: 'Abu_Bakr_Ash-Shaatree_128kbps', nameAr: 'أبو بكر الشاطري'),
  QuranReciter(id: 'Abdurrahmaan_As-Sudais_192kbps', nameAr: 'عبد الرحمن السديس'),
  QuranReciter(id: 'Hani_Ar-Rifai_192kbps', nameAr: 'هاني الرفاعي'),
  QuranReciter(id: 'Husary_Murattal_192kbps', nameAr: 'محمود خليل الحصري (مرتّل)'),
  QuranReciter(id: 'Minshawi_Murattal_192kbps', nameAr: 'محمد صديق المنشاوي (مرتّل)'),
  QuranReciter(id: 'Nasser_Alqatami_128kbps', nameAr: 'ناصر القطامي'),
];

const String _kBaseUrl = 'https://everyayah.com/data';
const String _kPrefReciterId = 'quran_selected_reciter_id';

/// خدمة تشغيل تلاوة الآيات من روابط everyayah مع دعم عدة قراء.
class QuranRecitationService {
  QuranRecitationService._() {
    _player.onPlayerComplete.listen((_) {
      _setState(false, null, null);
    });
  }

  static final QuranRecitationService instance = QuranRecitationService._();

  SharedPreferences? _prefs;
  final AudioPlayer _player = AudioPlayer();

  /// تهيئة الخدمة بحفظ الاختيار (يُستدعى من main بعد SharedPreferences.getInstance).
  void init(SharedPreferences prefs) {
    _prefs = prefs;
  }

  /// القارئ المختار حاليًا (يُحفظ بين الجلسات).
  String get selectedReciterId {
    final id = _prefs?.getString(_kPrefReciterId);
    if (id != null && kQuranReciters.any((r) => r.id == id)) return id;
    return kQuranReciters.first.id;
  }

  Future<void> setSelectedReciterId(String id) async {
    await _prefs?.setString(_kPrefReciterId, id);
  }

  /// الحالة: (يعمل التشغيل، رقم السورة، رقم الآية).
  final ValueNotifier<({bool isPlaying, int? surah, int? verse})> playState =
      ValueNotifier((isPlaying: false, surah: null, verse: null));

  void _setState(bool isPlaying, int? surah, int? verse) {
    playState.value = (isPlaying: isPlaying, surah: surah, verse: verse);
  }

  static String _verseCode(int surahNumber, int verseNumber) {
    final s = surahNumber.toString().padLeft(3, '0');
    final a = verseNumber.toString().padLeft(3, '0');
    return '$s$a';
  }

  static String getVerseAudioUrl(int surahNumber, int verseNumber, {String? reciter}) {
    final rec = reciter ?? kQuranReciters.first.id;
    final code = _verseCode(surahNumber, verseNumber);
    return '$_kBaseUrl/$rec/$code.mp3';
  }

  /// تشغيل آية واحدة. إن لم يُمرَّر [reciter] يُستخدم القارئ المختار.
  Future<void> playVerse(int surahNumber, int verseNumber, {String? reciter}) async {
    try {
      await _player.stop();
      final rec = reciter ?? selectedReciterId;
      final url = getVerseAudioUrl(surahNumber, verseNumber, reciter: rec);
      _setState(true, surahNumber, verseNumber);
      await _player.play(UrlSource(url));
    } catch (e, st) {
      _setState(false, null, null);
      if (kDebugMode) {
        debugPrint('QuranRecitationService: failed to play verse $surahNumber:$verseNumber — $e');
        debugPrintStack(stackTrace: st);
      }
      rethrow;
    }
  }

  Future<void> stop() async {
    _setState(false, null, null);
    await _player.stop();
  }

  bool isPlayingVerse(int surahNumber, int verseNumber) {
    final s = playState.value;
    return s.isPlaying && s.surah == surahNumber && s.verse == verseNumber;
  }

  void dispose() => _player.dispose();
}
