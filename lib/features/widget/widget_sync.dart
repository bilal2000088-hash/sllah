import 'dart:convert';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show basicLocaleListResolution;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/l10n/tr_text.dart';
import '../../l10n/app_localizations.dart';
import '../prayer_times/domain/entities/prayer.dart';
import '../prayer_times/domain/entities/prayer_time.dart';
import '../prayer_times/presentation/providers/prayer_times_provider.dart';
import '../settings/presentation/providers/settings_provider.dart';

const MethodChannel _channel = MethodChannel('app.munadi/adhan');

/// أيام الجدول المرسلة للويدجت: يبقى صحيحاً شهرين دون فتح التطبيق.
const int _widgetDays = 60;

/// يرسل للويدجت أوقات الأيام القادمة ونصوصه بلغة الواجهة كلما تغيّر أيٌّ منها.
final widgetSyncProvider = FutureProvider<void>((ref) async {
  final days = await ref.watch(prayerTimesRangeProvider(_widgetDays).future);
  final code = ref.watch(localeCodeProvider);
  final use24 = ref.watch(timeFormat24Provider);
  if (defaultTargetPlatform != TargetPlatform.android) return;
  final locale = code == 'system'
      ? basicLocaleListResolution(
          PlatformDispatcher.instance.locales, AppLocalizations.supportedLocales)
      : Locale(code);
  try {
    await _channel.invokeMethod<bool>('saveWidgetSchedule', {
      'schedule': jsonEncode(buildWidgetSchedule(days, locale.languageCode, use24: use24)),
    });
  } on PlatformException catch (e) {
    debugPrint('widget sync failed: $e');
  }
});

Map<String, dynamic> buildWidgetSchedule(
  List<PrayerTime> days,
  String lang, {
  required bool use24,
}) {
  final l10n = lookupAppLocalizations(Locale(lang));
  final short = DateFormat(use24 ? 'HH:mm' : 'h:mm', lang);
  String name(PrayerType t) => switch (t) {
        PrayerType.fajr => l10n.prayerFajr,
        PrayerType.dhuhr => l10n.prayerDhuhr,
        PrayerType.asr => l10n.prayerAsr,
        PrayerType.maghrib => l10n.prayerMaghrib,
        PrayerType.isha => l10n.prayerIsha,
      };
  return {
    'rtl': isRtlLang(lang),
    'label': trLang(lang, 'الصلاة القادمة', 'Next prayer'),
    'remaining': trLang(lang, 'متبقٍ', 'Remaining'),
    // خمس صلوات لكل يوم بالترتيب (يعتمد عليه PrayerWidgetProvider).
    'prayers': [
      for (final d in days)
        for (final p in d.prayers)
          {
            'name': name(p.type),
            'short': short.format(p.time),
            'ms': p.time.millisecondsSinceEpoch,
          },
    ],
  };
}

/// يفتح نافذة تثبيت الويدجت. يعيد false إن كانت الشاشة الرئيسية لا تدعم ذلك.
Future<bool> requestPinWidget() async {
  try {
    return await _channel.invokeMethod<bool>('requestPinWidget') ?? false;
  } on PlatformException {
    return false;
  }
}
