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
  static const String _textScaleKey = 'settings_text_scale';
  static const String _highContrastKey = 'settings_high_contrast';
  static const String _reduceMotionKey = 'settings_reduce_motion';
  static const String _startPageKey = 'settings_start_page';
  static const String _askBeforeDeleteKey = 'settings_ask_before_delete';
  static const String _tapAveragingKey = 'settings_tap_averaging';
  static const String _hapticsKey = 'settings_haptics';
  static const String _colorNamesKey = 'settings_color_names';
  static const String _showRecentPicksKey = 'settings_show_recent_picks';
  static const String _showFilmstripKey = 'settings_show_filmstrip';
  static const String _restoreLastImageKey = 'settings_restore_last_image';
  static const String _zoom100Key = 'settings_zoom_100';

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
  double _textScale = 1.0;
  bool _highContrast = false;
  bool _reduceMotion = false;
  int _startPage = 0;
  bool _askBeforeDelete = true;
  bool _tapAveraging = false;
  bool _haptics = true;
  bool _colorNames = true;
  bool _showRecentPicks = true;
  bool _showFilmstrip = true;
  bool _restoreLastImage = true;
  bool _zoomTo100 = false;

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
  double get textScale => _textScale;
  bool get highContrast => _highContrast;
  bool get reduceMotion => _reduceMotion;
  int get startPage => _startPage;
  bool get askBeforeDelete => _askBeforeDelete;
  bool get tapAveraging => _tapAveraging;
  bool get haptics => _haptics;
  bool get colorNames => _colorNames;
  bool get showRecentPicks => _showRecentPicks;
  bool get showFilmstrip => _showFilmstrip;
  bool get restoreLastImage => _restoreLastImage;
  bool get zoomTo100 => _zoomTo100;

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
    _textScale = preferences.getDouble(_textScaleKey) ?? 1.0;
    _highContrast = preferences.getBool(_highContrastKey) ?? false;
    _reduceMotion = preferences.getBool(_reduceMotionKey) ?? false;
    _startPage = preferences.getInt(_startPageKey) ?? 0;
    _askBeforeDelete = preferences.getBool(_askBeforeDeleteKey) ?? true;
    _tapAveraging = preferences.getBool(_tapAveragingKey) ?? false;
    _haptics = preferences.getBool(_hapticsKey) ?? true;
    _colorNames = preferences.getBool(_colorNamesKey) ?? true;
    _showRecentPicks = preferences.getBool(_showRecentPicksKey) ?? true;
    _showFilmstrip = preferences.getBool(_showFilmstripKey) ?? true;
    _restoreLastImage = preferences.getBool(_restoreLastImageKey) ?? true;
    _zoomTo100 = preferences.getBool(_zoom100Key) ?? false;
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

  Future<void> _setBool(String key, bool value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(key, value);
  }

  Future<void> setTextScale(double value) async {
    final clamped = value.clamp(0.9, 1.3);
    if (_textScale == clamped) {
      return;
    }

    _textScale = clamped;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_textScaleKey, clamped);
  }

  Future<void> setHighContrast(bool value) async {
    if (_highContrast == value) {
      return;
    }
    _highContrast = value;
    notifyListeners();
    await _setBool(_highContrastKey, value);
  }

  Future<void> setReduceMotion(bool value) async {
    if (_reduceMotion == value) {
      return;
    }
    _reduceMotion = value;
    notifyListeners();
    await _setBool(_reduceMotionKey, value);
  }

  Future<void> setStartPage(int value) async {
    final clamped = value.clamp(0, 5);
    if (_startPage == clamped) {
      return;
    }
    _startPage = clamped;
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_startPageKey, clamped);
  }

  Future<void> setAskBeforeDelete(bool value) async {
    if (_askBeforeDelete == value) {
      return;
    }
    _askBeforeDelete = value;
    notifyListeners();
    await _setBool(_askBeforeDeleteKey, value);
  }

  Future<void> setTapAveraging(bool value) async {
    if (_tapAveraging == value) {
      return;
    }
    _tapAveraging = value;
    notifyListeners();
    await _setBool(_tapAveragingKey, value);
  }

  Future<void> setHaptics(bool value) async {
    if (_haptics == value) {
      return;
    }
    _haptics = value;
    notifyListeners();
    await _setBool(_hapticsKey, value);
  }

  Future<void> setColorNames(bool value) async {
    if (_colorNames == value) {
      return;
    }
    _colorNames = value;
    notifyListeners();
    await _setBool(_colorNamesKey, value);
  }

  Future<void> setShowRecentPicks(bool value) async {
    if (_showRecentPicks == value) {
      return;
    }
    _showRecentPicks = value;
    notifyListeners();
    await _setBool(_showRecentPicksKey, value);
  }

  Future<void> setShowFilmstrip(bool value) async {
    if (_showFilmstrip == value) {
      return;
    }
    _showFilmstrip = value;
    notifyListeners();
    await _setBool(_showFilmstripKey, value);
  }

  Future<void> setRestoreLastImage(bool value) async {
    if (_restoreLastImage == value) {
      return;
    }
    _restoreLastImage = value;
    notifyListeners();
    await _setBool(_restoreLastImageKey, value);
  }

  Future<void> setZoomTo100(bool value) async {
    if (_zoomTo100 == value) {
      return;
    }
    _zoomTo100 = value;
    notifyListeners();
    await _setBool(_zoom100Key, value);
  }

  /// Serializes the user-facing settings (not recipes/projects/folders
  /// or last-image state) for the settings export/import actions.
  Map<String, dynamic> exportSettings() {
    return {
      'theme_mode': _themeModeName(_themeMode),
      'accent': _accentColor.toARGB32(),
      'color_format': _colorFormat.name,
      'auto_save': _autoSaveColors,
      'locale': _locale.languageCode,
      'palette_color_count': _paletteColorCount,
      'simple_mode': _simpleMode,
      'drag_pick_mode': _dragPickMode,
      'text_scale': _textScale,
      'high_contrast': _highContrast,
      'reduce_motion': _reduceMotion,
      'start_page': _startPage,
      'ask_before_delete': _askBeforeDelete,
      'tap_averaging': _tapAveraging,
      'haptics': _haptics,
      'color_names': _colorNames,
      'show_recent_picks': _showRecentPicks,
      'show_filmstrip': _showFilmstrip,
      'restore_last_image': _restoreLastImage,
      'zoom_to_100': _zoomTo100,
    };
  }

  Future<void> importSettings(Map<String, dynamic> data) async {
    final themeMode = data['theme_mode'];
    if (themeMode is String) {
      await setThemeMode(_themeModeFromName(themeMode));
    }

    final accent = data['accent'];
    if (accent is num) {
      await setAccentColor(Color(accent.toInt()));
    }

    final colorFormat = data['color_format'];
    if (colorFormat is String) {
      await setColorFormat(colorFormatFromName(colorFormat));
    }

    final autoSave = data['auto_save'];
    if (autoSave is bool) {
      await setAutoSaveColors(autoSave);
    }

    final locale = data['locale'];
    if (locale is String && locale.isNotEmpty) {
      await setLocale(Locale(locale));
    }

    final paletteCount = data['palette_color_count'];
    if (paletteCount is num) {
      await setPaletteColorCount(paletteCount.toInt());
    }

    final simpleMode = data['simple_mode'];
    if (simpleMode is bool) {
      await setSimpleMode(simpleMode);
    }

    final dragPickMode = data['drag_pick_mode'];
    if (dragPickMode is bool) {
      await setDragPickMode(dragPickMode);
    }

    final textScale = data['text_scale'];
    if (textScale is num) {
      await setTextScale(textScale.toDouble());
    }

    final highContrast = data['high_contrast'];
    if (highContrast is bool) {
      await setHighContrast(highContrast);
    }

    final reduceMotion = data['reduce_motion'];
    if (reduceMotion is bool) {
      await setReduceMotion(reduceMotion);
    }

    final startPage = data['start_page'];
    if (startPage is num) {
      await setStartPage(startPage.toInt());
    }

    final askBeforeDelete = data['ask_before_delete'];
    if (askBeforeDelete is bool) {
      await setAskBeforeDelete(askBeforeDelete);
    }

    final tapAveraging = data['tap_averaging'];
    if (tapAveraging is bool) {
      await setTapAveraging(tapAveraging);
    }

    final haptics = data['haptics'];
    if (haptics is bool) {
      await setHaptics(haptics);
    }

    final colorNames = data['color_names'];
    if (colorNames is bool) {
      await setColorNames(colorNames);
    }

    final showRecentPicks = data['show_recent_picks'];
    if (showRecentPicks is bool) {
      await setShowRecentPicks(showRecentPicks);
    }

    final showFilmstrip = data['show_filmstrip'];
    if (showFilmstrip is bool) {
      await setShowFilmstrip(showFilmstrip);
    }

    final restoreLastImage = data['restore_last_image'];
    if (restoreLastImage is bool) {
      await setRestoreLastImage(restoreLastImage);
    }

    final zoomTo100 = data['zoom_to_100'];
    if (zoomTo100 is bool) {
      await setZoomTo100(zoomTo100);
    }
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
    _textScale = 1.0;
    _highContrast = false;
    _reduceMotion = false;
    _startPage = 0;
    _askBeforeDelete = true;
    _tapAveraging = false;
    _haptics = true;
    _colorNames = true;
    _showRecentPicks = true;
    _showFilmstrip = true;
    _restoreLastImage = true;
    _zoomTo100 = false;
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
    await preferences.remove(_textScaleKey);
    await preferences.remove(_highContrastKey);
    await preferences.remove(_reduceMotionKey);
    await preferences.remove(_startPageKey);
    await preferences.remove(_askBeforeDeleteKey);
    await preferences.remove(_tapAveragingKey);
    await preferences.remove(_hapticsKey);
    await preferences.remove(_colorNamesKey);
    await preferences.remove(_showRecentPicksKey);
    await preferences.remove(_showFilmstripKey);
    await preferences.remove(_restoreLastImageKey);
    await preferences.remove(_zoom100Key);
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
