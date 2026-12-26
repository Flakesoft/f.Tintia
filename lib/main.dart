import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:material_ui/material_ui.dart';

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

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        return ListenableBuilder(
          listenable: settings,
          builder: (context, child) {
            final useDynamicColor =
                settings.useDynamicColor;
            const supportedLocales =
                AppLocalizations.supportedLocales;
            final locale = supportedLocales.contains(
              settings.locale,
            )
                ? settings.locale
                : SettingsService.defaultLocale;

            return MaterialApp(
              title: 'f.Tintia',
              debugShowCheckedModeBanner: false,
              locale: locale,
              localizationsDelegates:
                  AppLocalizations.localizationsDelegates,
              supportedLocales: supportedLocales,
              builder: (context, child) {
                // ignore: deprecated_member_use
                return MaterialUiCompatibilityBridge(
                  child: child!,
                );
              },

              themeMode: settings.themeMode,

              theme: _buildTheme(
                dynamicScheme: useDynamicColor
                    ? lightDynamic
                    : null,
                brightness: Brightness.light,
              ),

              darkTheme: _buildTheme(
                dynamicScheme: useDynamicColor
                    ? darkDynamic
                    : null,
                brightness: Brightness.dark,
              ),

              home: const HomeScreen(),
            );
          },
        );
      },
    );
  }

  ThemeData _buildTheme({
    required dynamic dynamicScheme,
    required Brightness brightness,
  }) {
    final accent = dynamicScheme == null
        ? null
        : Color(dynamicScheme.primary.toARGB32());

    // Metro typography is built on the platform UI font: Segoe UI on
    // Windows, the system font elsewhere.
    final fontFamily = defaultTargetPlatform == TargetPlatform.windows
        ? 'Segoe UI'
        : null;

    if (brightness == Brightness.dark) {
      return MetroTheme.dark(
        accent: accent,
        fontFamily: fontFamily,
      );
    }

    return MetroTheme.light(
      accent: accent,
      fontFamily: fontFamily,
    );
  }
}
