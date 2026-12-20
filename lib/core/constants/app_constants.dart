import 'package:flutter/foundation.dart';

/// App-wide constants for مُنادٍ.
class AppConstants {
  AppConstants._();

  static const String appName = 'Munadi';
  static const String appNameAr = 'مُنادٍ';

  /// تطبيق أندرويد: استبدله بمعرف التطبيق الفعلي عند النشر على المتجر.
  static const String playStoreAppId = 'app.munadi';

  /// الرقم الذي تعطيه App Store Connect للتطبيق (مثل 6740000000). فارغ حتى يُنشر على App Store.
  static const String appStoreId = '';

  /// صفحة التطبيق في متجر هذا الجهاز، أو null إن لم يُنشر فيه بعد.
  /// لا يظهر رابط Google Play على الآيفون لأن Apple ترفض ذكر المتاجر الأخرى.
  static String? get storeUrl {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return 'https://play.google.com/store/apps/details?id=$playStoreAppId';
    }
    return appStoreId.isEmpty ? null : 'https://apps.apple.com/app/id$appStoreId';
  }

  static const double defaultLatitude = 21.4225; // Mecca fallback
  static const double defaultLongitude = 39.8262;

  static const String hiveBoxSettings = 'settings';
  static const String hiveBoxPrayerCache = 'prayer_cache';
  static const String hiveBoxBookmarks = 'quran_bookmarks';
  static const String hiveBoxAdhkarProgress = 'adhkar_progress';
  static const String hiveBoxTasbeeh = 'tasbeeh';
}
