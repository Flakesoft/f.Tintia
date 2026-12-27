import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_tile.dart';

class SettingsScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const SettingsScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<SettingsScreen> createState() =>
      _SettingsScreenState();
}

class _SettingsScreenState
    extends State<SettingsScreen> {
  int _savedColorCount = 0;
  bool _isLoadingCount = true;

  @override
  void initState() {
    super.initState();
    _loadSavedColorCount();
  }

  Future<void> _loadSavedColorCount() async {
    final colors =
        await ColorHistoryService.getSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColorCount = colors.length;
      _isLoadingCount = false;
    });
  }

  Future<void> _clearSavedColors() async {
    if (_savedColorCount == 0) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.settingsClearSavedColorsTitle),
          content: Text(
            l10n.settingsClearSavedColorsMessage,
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(true),
              child: Text(l10n.commonClear),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    await ColorHistoryService.clearColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColorCount = 0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.settingsSavedColorsCleared),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _themeModeLabel(
    ThemeMode mode,
    AppLocalizations l10n,
  ) {
    switch (mode) {
      case ThemeMode.light:
        return l10n.settingsThemeLight;
      case ThemeMode.dark:
        return l10n.settingsThemeDark;
      case ThemeMode.system:
        return l10n.settingsThemeSystem;
    }
  }

  String _localeLabel(Locale locale) {
    switch (locale.languageCode) {
      case 'en':
        return 'English';
      case 'fr':
        return 'Français';
      case 'hr':
        return 'Hrvatski';
      case 'sk':
        return 'Slovenčina';
      case 'sr':
        return 'Srpski';
      default:
        return locale.toLanguageTag();
    }
  }

  Future<T?> _showChoiceDialog<T>({
    required String title,
    required String cancelLabel,
    required List<_ChoiceOption<T>> options,
    required T selected,
  }) {
    return showDialog<T>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final metro = MetroColors.of(dialogContext);

        return AlertDialog(
          title: Text(title),
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final option in options)
                    Material(
                      color: option.value == selected
                          ? metro.accent
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(dialogContext)
                            .pop(option.value),
                        hoverColor: option.value == selected
                            ? Colors.transparent
                            : metro.hover,
                        splashFactory: NoSplash.splashFactory,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  option.label,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(
                                    fontSize: 15,
                                    fontWeight: option.value == selected
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                    color: option.value == selected
                                        ? metro.onAccent
                                        : metro.ink,
                                  ),
                                ),
                              ),
                              if (option.value == selected)
                                Icon(
                                  Icons.check,
                                  size: 18,
                                  color: metro.onAccent,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(),
              child: Text(cancelLabel),
            ),
          ],
        );
      },
    );
  }

  Future<void> _chooseLanguage(
    AppLocalizations l10n,
  ) async {
    final settings = SettingsService.instance;
    const supportedLocales = AppLocalizations.supportedLocales;
    final currentLocale = supportedLocales.contains(
      settings.locale,
    )
        ? settings.locale
        : SettingsService.defaultLocale;

    final result = await _showChoiceDialog<Locale>(
      title: l10n.settingsLanguageTitle,
      cancelLabel: l10n.commonCancel,
      selected: currentLocale,
      options: supportedLocales
          .map(
            (locale) => _ChoiceOption<Locale>(
              locale,
              _localeLabel(locale),
            ),
          )
          .toList(),
    );

    if (result != null) {
      await settings.setLocale(result);
    }
  }

  Future<void> _chooseThemeMode(
    AppLocalizations l10n,
  ) async {
    final settings = SettingsService.instance;

    final result = await _showChoiceDialog<ThemeMode>(
      title: l10n.settingsThemeTitle,
      cancelLabel: l10n.commonCancel,
      selected: settings.themeMode,
      options: ThemeMode.values
          .map(
            (mode) => _ChoiceOption<ThemeMode>(
              mode,
              _themeModeLabel(mode, l10n),
            ),
          )
          .toList(),
    );

    if (result != null) {
      await settings.setThemeMode(result);
    }
  }

  Future<void> _chooseColorFormat(
    AppLocalizations l10n,
  ) async {
    final settings = SettingsService.instance;

    final result = await _showChoiceDialog<ColorFormat>(
      title: l10n.settingsCopyFormatTitle,
      cancelLabel: l10n.commonCancel,
      selected: settings.colorFormat,
      options: ColorFormat.values
          .map(
            (format) => _ChoiceOption<ColorFormat>(
              format,
              format.label,
            ),
          )
          .toList(),
    );

    if (result != null) {
      await settings.setColorFormat(result);
    }
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'f.Tintia',
      applicationLegalese:
          '(c) Flakesoft 2026 • GNU GPL v3.0',
    );
  }

  Widget _buildPivot(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final tabs = [
      l10n.navHome,
      l10n.navSavedColors,
      l10n.navColorPalette,
      l10n.navSettings,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final active = index == 3;

          return Padding(
            padding: EdgeInsets.only(
              right: index == tabs.length - 1 ? 0 : 24,
            ),
            child: InkWell(
              onTap: active || widget.onNavigate == null
                  ? null
                  : () => widget.onNavigate!(index),
              hoverColor: Colors.white.withValues(alpha: 0.06),
              highlightColor: Colors.white.withValues(alpha: 0.10),
              splashFactory: NoSplash.splashFactory,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 4,
                  horizontal: 1,
                ),
                child: Text(
                  tabs[index],
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight:
                        active ? FontWeight.w400 : FontWeight.w300,
                    letterSpacing: 0.2,
                    color: Colors.white.withValues(
                      alpha: active ? 0.95 : 0.55,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHubTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    required VoidCallback? onTap,
    bool showCheck = false,
    bool dimmed = false,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    final background = dimmed
        ? Color.alphaBlend(
            metro.tile.withValues(alpha: 0.30),
            const Color(0xFF232725),
          )
        : metro.tile;
    final foreground = dimmed
        ? Colors.white.withValues(alpha: 0.62)
        : metro.onTile;

    return MetroTile(
      color: background,
      hoverBorderColor: foreground,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Center(
                    child: Icon(
                      icon,
                      size: 30,
                      color: foreground,
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.1,
                    height: 1.15,
                    color: foreground,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.1,
                      height: 1.15,
                      color: foreground.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ],
            ),
            if (showCheck)
              Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.check,
                  size: 18,
                  color: foreground,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTiles(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final settings = SettingsService.instance;
    const supportedLocales = AppLocalizations.supportedLocales;
    final currentLocale = supportedLocales.contains(
      settings.locale,
    )
        ? settings.locale
        : SettingsService.defaultLocale;

    final savedCountLabel = _isLoadingCount
        ? l10n.commonLoading
        : _savedColorCount == 0
            ? l10n.historyNoColors
            : _savedColorCount == 1
                ? l10n.historyCountOne
                : l10n.historyCountMany(_savedColorCount);

    final tiles = <Widget>[
      _buildHubTile(
        context,
        icon: Icons.translate_outlined,
        label: l10n.settingsLanguageTitle,
        subtitle: _localeLabel(currentLocale),
        onTap: () => _chooseLanguage(l10n),
      ),
      _buildHubTile(
        context,
        icon: Icons.brightness_6_outlined,
        label: l10n.settingsThemeTitle,
        subtitle: _themeModeLabel(settings.themeMode, l10n),
        onTap: () => _chooseThemeMode(l10n),
      ),
      _buildHubTile(
        context,
        icon: Icons.palette_outlined,
        label: l10n.settingsDynamicColorTitle,
        showCheck: settings.useDynamicColor,
        dimmed: !settings.useDynamicColor,
        onTap: () => settings.setUseDynamicColor(
          !settings.useDynamicColor,
        ),
      ),
      _buildHubTile(
        context,
        icon: Icons.copy_all_outlined,
        label: l10n.settingsCopyFormatTitle,
        subtitle: settings.colorFormat.label,
        onTap: () => _chooseColorFormat(l10n),
      ),
      _buildHubTile(
        context,
        icon: Icons.auto_awesome_outlined,
        label: l10n.settingsAutoSaveTitle,
        showCheck: settings.autoSaveColors,
        dimmed: !settings.autoSaveColors,
        onTap: () => settings.setAutoSaveColors(
          !settings.autoSaveColors,
        ),
      ),
      _buildHubTile(
        context,
        icon: Icons.bookmark_border,
        label: l10n.settingsSavedColorsTitle,
        subtitle: savedCountLabel,
        onTap: widget.onNavigate == null
            ? null
            : () => widget.onNavigate!(1),
      ),
      _buildHubTile(
        context,
        icon: Icons.delete_sweep_outlined,
        label: l10n.commonClear,
        subtitle: l10n.settingsSavedColorsTitle,
        dimmed: _isLoadingCount || _savedColorCount == 0,
        onTap: _isLoadingCount || _savedColorCount == 0
            ? null
            : _clearSavedColors,
      ),
      _buildHubTile(
        context,
        icon: Icons.info_outline,
        label: l10n.settingsAboutSection,
        subtitle: 'f.Tintia',
        onTap: _showAbout,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 620
            ? 4
            : width >= 400
                ? 3
                : 2;
        const gap = 5.0;
        final itemWidth = (width - gap * (columns - 1)) / columns;
        final itemHeight = itemWidth * 0.78;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tiles
              .map(
                (tile) => SizedBox(
                  width: itemWidth,
                  height: itemHeight,
                  child: tile,
                ),
              )
              .toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        final theme = Theme.of(context);
        final metro = MetroColors.of(context);
        final l10n = AppLocalizations.of(context);

        return Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.25),
              radius: 1.15,
              colors: [
                Color(0xFF3A3E3C),
                Color(0xFF242726),
                Color(0xFF171919),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.15, 0.85),
                        radius: 0.9,
                        colors: [
                          metro.tile.withValues(alpha: 0.16),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPivot(context, l10n),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          child: ConstrainedBox(
                            constraints:
                                const BoxConstraints(maxWidth: 820),
                            child: _buildTiles(context, l10n),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
                      child: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: metro.tile,
                            ),
                            child: Center(
                              child: Text(
                                'A',
                                style: theme.textTheme.labelSmall
                                    ?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  height: 1,
                                  color: metro.onTile,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'select',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w300,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChoiceOption<T> {
  final T value;
  final String label;

  const _ChoiceOption(
    this.value,
    this.label,
  );
}
