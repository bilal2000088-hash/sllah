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
      final locale = localeCode == 'system' ? null : Locale(localeCode);

      return MaterialApp(
        title: 'مُنادٍ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) {
          final lang = Localizations.localeOf(context).languageCode;
          if (!AppTheme.needsExtendedFont(lang)) return child!;
          final dark = Theme.of(context).brightness == Brightness.dark;
          return Theme(
            data: dark ? AppTheme.extendedDark : AppTheme.extendedLight,
            child: child!,
          );
        },
        home: const SplashScreen(),
      );
    }
  }