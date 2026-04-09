  import 'package:flutter/material.dart';
  import 'package:flutter_riverpod/flutter_riverpod.dart';
  import 'core/theme/app_theme.dart';
  import 'core/splash/splash_screen.dart';
  import 'features/settings/presentation/providers/settings_provider.dart';
  import 'l10n/app_localizations.dart';

  class SalatifyApp extends ConsumerWidget {
    const SalatifyApp({super.key});

    @override
    Widget build(BuildContext context, WidgetRef ref) {
      final themeMode = ref.watch(themeModeProvider);
      final localeCode = ref.watch(localeCodeProvider);
      final locale = localeCode == 'system'
          ? null
          : (localeCode == 'ar' ? const Locale('ar') : const Locale('en'));

      return MaterialApp(
        title: 'مُنادٍ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const SplashScreen(),
      );
    }
  }