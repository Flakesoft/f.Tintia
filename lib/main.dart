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
            // ignore: deprecated_member_use
            return MaterialUiCompatibilityBridge(
              child: child!,
            );
          },
          themeMode: settings.themeMode,
          theme: MetroTheme.light(accent: settings.accentColor),
          darkTheme: MetroTheme.dark(accent: settings.accentColor),
          home: const HomeScreen(),
        );
      },
    );
  }
}
