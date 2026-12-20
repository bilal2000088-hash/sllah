import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// يحدد المنطقة الزمنية (IANA) الفعلية للجهاز.
///
/// أوقات الصلاة تُعرض وتُجدول بتوقيت الجهاز، لذلك يجب أن تطابق المنطقة
/// المستخدمة في الجدولة منطقة الجهاز تماماً (وليس تقديراً من رمز الدولة،
/// لأن دولاً كثيرة فيها أكثر من منطقة زمنية).
class DeviceTimeZone {
  DeviceTimeZone._();

  static const MethodChannel _channel = MethodChannel('app.munadi/adhan');
  static bool _tzReady = false;
  static String? _cached;

  static void ensureDatabase() {
    if (_tzReady) return;
    tz_data.initializeTimeZones();
    _tzReady = true;
  }

  /// معرّف المنطقة الزمنية للجهاز، مع ضبط `tz.local` عليه.
  static Future<String> resolve({bool refresh = false}) async {
    ensureDatabase();
    if (_cached != null && !refresh) return _cached!;

    String? id;
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        id = await _channel.invokeMethod<String>('getLocalTimeZone');
      } catch (_) {}
    }
    if (id == null || !_isKnown(id)) {
      id = _guessFromOffset();
    }
    _cached = id;
    try {
      tz.setLocalLocation(tz.getLocation(id));
    } catch (_) {}
    return id;
  }

  static bool _isKnown(String id) {
    try {
      tz.getLocation(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// احتياطي: أول منطقة تطابق إزاحة الجهاز واختصارها الحالي.
  static String _guessFromOffset() {
    final now = DateTime.now();
    final offsetMs = now.timeZoneOffset.inMilliseconds;
    final abbr = now.timeZoneName;
    String? byOffset;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      final zone = loc.timeZone(now.millisecondsSinceEpoch);
      if (zone.offset != offsetMs) continue;
      if (zone.abbreviation == abbr) return loc.name;
      byOffset ??= loc.name;
    }
    return byOffset ?? 'UTC';
  }
}
