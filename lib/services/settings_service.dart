import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/color_format.dart';
import '../theme/metro_theme.dart';

class SettingsService extends ChangeNotifier {
  SettingsService._();

  static final SettingsService instance = SettingsService._();

  static const String _themeModeKey = 'settings_theme_mode';
  static const String _accentColorKey = 'settings_metro_accent';
  static const String _colorFormatKey = 'settings_color_format';
  static const String _autoSaveKey = 'settings_auto_save';
  static const String _localeKey = 'settings_locale';

  static const Locale defaultLocale = Locale('en');

  ThemeMode _themeMode = ThemeMode.system;
  Color _accentColor = MetroColors.defaultAccent;
  ColorFormat _colorFormat = ColorFormat.hex;
  bool _autoSaveColors = false;
  Locale _locale = defaultLocale;
  bool _isLoaded = false;

  ThemeMode get themeMode => _themeMode;
  Color get accentColor => _accentColor;
  ColorFormat get colorFormat => _colorFormat;
  bool get autoSaveColors => _autoSaveColors;
  Locale get locale => _locale;
  bool get isLoaded => _isLoaded;

  String formatColor(Color color) {
    return _colorFormat.format(color);
  }

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();

    _themeMode = _themeModeFromName(
      preferences.getString(_themeModeKey),
    );
    final accentValue = preferences.getInt(_accentColorKey);
    _accentColor = accentValue == null
        ? MetroColors.defaultAccent
        : Color(accentValue);
    _colorFormat = colorFormatFromName(
      preferences.getString(_colorFormatKey),
    );
    _autoSaveColors =
        preferences.getBool(_autoSaveKey) ?? false;
    _locale = _localeFromCode(
      preferences.getString(_localeKey),
    );
    _isLoaded = true;

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) {
      return;
    }

    _themeMode = mode;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _themeModeKey,
      _themeModeName(mode),
    );
  }

  Future<void> setAccentColor(Color color) async {
    if (_accentColor.toARGB32() == color.toARGB32()) {
      return;
    }

    _accentColor = color;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_accentColorKey, color.toARGB32());
  }

  Future<void> setColorFormat(ColorFormat format) async {
    if (_colorFormat == format) {
      return;
    }

    _colorFormat = format;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _colorFormatKey,
      format.name,
    );
  }

  Future<void> setAutoSaveColors(bool value) async {
    if (_autoSaveColors == value) {
      return;
    }

    _autoSaveColors = value;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_autoSaveKey, value);
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) {
      return;
    }

    _locale = locale;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _localeKey,
      locale.languageCode,
    );
  }

  static Locale _localeFromCode(String? code) {
    if (code == null || code.isEmpty) {
      return defaultLocale;
    }

    return Locale(code);
  }

  static String _themeModeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  static ThemeMode _themeModeFromName(String? name) {
    switch (name) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
