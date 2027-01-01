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
  static const String _paletteColorCountKey = 'settings_palette_color_count';
  static const String _lastImagePathKey = 'last_image_path';
  static const String _lastImageColorKey = 'last_image_color';
  static const String _lastMarkerXKey = 'last_marker_x';
  static const String _lastMarkerYKey = 'last_marker_y';
  static const String _recentPicksKey = 'recent_picks';
  static const String _recentImagesKey = 'recent_images';
  static const String _simpleModeKey = 'settings_simple_mode';
  static const String _dragPickModeKey = 'settings_drag_pick_mode';
  static const String _coachSeenKey = 'coach_seen';
  static const String _wizardSeenKey = 'wizard_seen';
  static const String _mixerRecipesKey = 'mixer_recipes';
  static const String _gradientRecipesKey = 'gradient_recipes';
  static const String _projectsKey = 'saved_projects';
  static const String _savedFoldersKey = 'saved_folders';

  static const Locale defaultLocale = Locale('en');

  ThemeMode _themeMode = ThemeMode.system;
  Color _accentColor = MetroColors.defaultAccent;
  ColorFormat _colorFormat = ColorFormat.hex;
  bool _autoSaveColors = false;
  Locale _locale = defaultLocale;
  bool _isLoaded = false;
  int _paletteColorCount = 8;
  String? _lastImagePath;
  int? _lastImageColor;
  double? _lastMarkerX;
  double? _lastMarkerY;
  List<String> _recentPickEntries = const [];
  List<String> _recentImagePaths = const [];
  bool _simpleMode = true;
  bool _dragPickMode = false;
  bool _coachSeen = false;
  bool _wizardSeen = false;
  List<String> _mixerRecipes = const [];
  List<String> _gradientRecipes = const [];
  List<String> _projects = const [];
  List<String> _savedFolders = const [];

  ThemeMode get themeMode => _themeMode;
  Color get accentColor => _accentColor;
  ColorFormat get colorFormat => _colorFormat;
  bool get autoSaveColors => _autoSaveColors;
  Locale get locale => _locale;
  bool get isLoaded => _isLoaded;
  int get paletteColorCount => _paletteColorCount;
  String? get lastImagePath => _lastImagePath;
  int? get lastImageColor => _lastImageColor;
  double? get lastMarkerX => _lastMarkerX;
  double? get lastMarkerY => _lastMarkerY;
  List<String> get recentPickEntries => _recentPickEntries;
  List<String> get recentImagePaths => _recentImagePaths;
  bool get simpleMode => _simpleMode;
  bool get dragPickMode => _dragPickMode;
  bool get coachSeen => _coachSeen;
  bool get wizardSeen => _wizardSeen;
  List<String> get mixerRecipes => _mixerRecipes;
  List<String> get gradientRecipes => _gradientRecipes;
  List<String> get projects => _projects;
  List<String> get savedFolders => _savedFolders;

  String formatColor(Color color) {
    return _colorFormat.format(color);
  }

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();

    _themeMode = _themeModeFromName(
      preferences.getString(_themeModeKey),
    );
    final accentValue = preferences.getInt(_accentColorKey);
    _accentColor =
        accentValue == null ? MetroColors.defaultAccent : Color(accentValue);
    _colorFormat = colorFormatFromName(
      preferences.getString(_colorFormatKey),
    );
    _autoSaveColors = preferences.getBool(_autoSaveKey) ?? false;
    _locale = _localeFromCode(
      preferences.getString(_localeKey),
    );
    _paletteColorCount = preferences.getInt(_paletteColorCountKey) ?? 8;
    _lastImagePath = preferences.getString(_lastImagePathKey);
    _lastImageColor = preferences.getInt(_lastImageColorKey);
    _lastMarkerX = preferences.getDouble(_lastMarkerXKey);
    _lastMarkerY = preferences.getDouble(_lastMarkerYKey);
    _recentPickEntries = preferences.getStringList(_recentPicksKey) ?? const [];
    _recentImagePaths = preferences.getStringList(_recentImagesKey) ?? const [];
    _simpleMode = preferences.getBool(_simpleModeKey) ?? true;
    _dragPickMode = preferences.getBool(_dragPickModeKey) ?? false;
    _coachSeen = preferences.getBool(_coachSeenKey) ?? false;
    _wizardSeen = preferences.getBool(_wizardSeenKey) ?? false;
    _mixerRecipes = preferences.getStringList(_mixerRecipesKey) ?? const [];
    _gradientRecipes =
        preferences.getStringList(_gradientRecipesKey) ?? const [];
    _projects = preferences.getStringList(_projectsKey) ?? const [];
    _savedFolders = preferences.getStringList(_savedFoldersKey) ?? const [];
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

  Future<void> setPaletteColorCount(int count) async {
    if (_paletteColorCount == count) {
      return;
    }

    _paletteColorCount = count;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_paletteColorCountKey, count);
  }

  Future<void> setLastImagePath(String path) async {
    _lastImagePath = path;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_lastImagePathKey, path);
  }

  Future<void> setLastImageColor(
    int argb,
    double normalizedX,
    double normalizedY,
  ) async {
    _lastImageColor = argb;
    _lastMarkerX = normalizedX;
    _lastMarkerY = normalizedY;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_lastImageColorKey, argb);
    await preferences.setDouble(_lastMarkerXKey, normalizedX);
    await preferences.setDouble(_lastMarkerYKey, normalizedY);
  }

  Future<void> setRecentPickEntries(List<String> entries) async {
    _recentPickEntries = entries;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_recentPicksKey, entries);
  }

  Future<void> setRecentImagePaths(List<String> paths) async {
    _recentImagePaths = paths;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_recentImagesKey, paths);
  }

  Future<void> setSimpleMode(bool value) async {
    if (_simpleMode == value) {
      return;
    }

    _simpleMode = value;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_simpleModeKey, value);
  }

  Future<void> setDragPickMode(bool value) async {
    if (_dragPickMode == value) {
      return;
    }

    _dragPickMode = value;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_dragPickModeKey, value);
  }

  Future<void> setCoachSeen() async {
    if (_coachSeen) {
      return;
    }

    _coachSeen = true;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_coachSeenKey, true);
  }

  Future<void> setWizardSeen() async {
    if (_wizardSeen) {
      return;
    }

    _wizardSeen = true;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_wizardSeenKey, true);
  }

  Future<void> setMixerRecipes(List<String> entries) async {
    _mixerRecipes = entries;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_mixerRecipesKey, entries);
  }

  Future<void> setGradientRecipes(List<String> entries) async {
    _gradientRecipes = entries;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_gradientRecipesKey, entries);
  }

  Future<void> setProjects(List<String> entries) async {
    _projects = entries;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_projectsKey, entries);
  }

  Future<void> setSavedFolders(List<String> folders) async {
    _savedFolders = folders;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_savedFoldersKey, folders);
  }

  Future<void> resetSettings() async {
    _themeMode = ThemeMode.system;
    _accentColor = MetroColors.defaultAccent;
    _colorFormat = ColorFormat.hex;
    _autoSaveColors = false;
    _locale = defaultLocale;
    _paletteColorCount = 8;
    _simpleMode = true;
    _dragPickMode = false;
    _wizardSeen = false;
    _mixerRecipes = const [];
    _gradientRecipes = const [];
    _projects = const [];
    _savedFolders = const [];
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_themeModeKey);
    await preferences.remove(_accentColorKey);
    await preferences.remove(_colorFormatKey);
    await preferences.remove(_autoSaveKey);
    await preferences.remove(_localeKey);
    await preferences.remove(_paletteColorCountKey);
    await preferences.remove(_simpleModeKey);
    await preferences.remove(_dragPickModeKey);
    await preferences.remove(_wizardSeenKey);
    await preferences.remove(_mixerRecipesKey);
    await preferences.remove(_gradientRecipesKey);
    await preferences.remove(_projectsKey);
    await preferences.remove(_savedFoldersKey);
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
