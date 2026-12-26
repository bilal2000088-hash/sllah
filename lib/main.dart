import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'features/notifications/data/notification_service.dart';
import 'features/quran/data/quran_recitation_service.dart';
import 'shared/providers/shared_preferences_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  QuranRecitationService.instance.init(prefs);
  await NotificationService.instance.initialize();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const SalatifyApp(),
    ),
  );
  if (Platform.isIOS) unawaited(NotificationService.instance.requestIosPermission());
}
