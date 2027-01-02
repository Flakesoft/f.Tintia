import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';
import 'screens/home_screen.dart';
import 'services/settings_service.dart';
import 'theme/metro_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await SettingsService.instance.load();
  } catch (error) {
    debugPrint('Failed to load settings: $error');
  }

  runApp(const FTintraApp());
}

class FTintraApp extends StatelessWidget {
  const FTintraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        const supportedLocales = AppLocalizations.supportedLocales;
        final locale = supportedLocales.contains(settings.locale)
            ? settings.locale
            : SettingsService.defaultLocale;

        return MaterialApp(
          title: 'f.Tintia',
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: supportedLocales,
          builder: (context, child) {
            // Windows Phone style system bars: a black navigation bar
            // with light glyphs, and a status bar that follows the
            // page canvas (dark glyphs on white, light on black).
            final platformBrightness = MediaQuery.platformBrightnessOf(context);
            final brightness = settings.themeMode == ThemeMode.dark
                ? Brightness.dark
                : settings.themeMode == ThemeMode.light
                    ? Brightness.light
                    : platformBrightness;
            final isDark = brightness == Brightness.dark;
            final overlayStyle = SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor:
                  isDark ? const Color(0xFF1F1F1F) : const Color(0xFF000000),
              systemNavigationBarIconBrightness: Brightness.light,
              systemNavigationBarDividerColor: Colors.transparent,
            );
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(settings.textScale),
                ),
                // ignore: deprecated_member_use
                child: MaterialUiCompatibilityBridge(
                  child: child!,
                ),
              ),
            );
          },
          themeMode: settings.themeMode,
          theme: MetroTheme.light(
            accent: settings.accentColor,
            highContrast: settings.highContrast,
          ),
          darkTheme: MetroTheme.dark(
            accent: settings.accentColor,
            highContrast: settings.highContrast,
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}
