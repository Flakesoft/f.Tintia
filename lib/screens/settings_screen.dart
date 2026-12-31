import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_dialog.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_toggle.dart';

/// Settings, styled after the Windows 8 Settings pages: flat sections
/// with semilight headings, plain text rows with hairline separators,
/// pill toggles and a Personalize-style accent color grid.
class SettingsScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const SettingsScreen({
    super.key,
    this.onNavigate,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _savedColorCount = 0;
  bool _isLoadingCount = true;

  @override
  void initState() {
    super.initState();
    _loadSavedColorCount();
  }

  Future<void> _loadSavedColorCount() async {
    final colors = await ColorHistoryService.getSavedColors();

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

    final shouldClear = await showMetroDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.settingsClearSavedColorsTitle),
          content: Text(l10n.settingsClearSavedColorsMessage),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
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

  String _themeModeLabel(ThemeMode mode, AppLocalizations l10n) {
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
    return showMetroDialog<T>(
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
                        onTap: () =>
                            Navigator.of(dialogContext).pop(option.value),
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
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: option.value == selected
                                        ? FontWeight.w600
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
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(cancelLabel),
            ),
          ],
        );
      },
    );
  }

  Future<void> _chooseLanguage(AppLocalizations l10n) async {
    final settings = SettingsService.instance;
    const supportedLocales = AppLocalizations.supportedLocales;
    final currentLocale = supportedLocales.contains(settings.locale)
        ? settings.locale
        : SettingsService.defaultLocale;

    final result = await _showChoiceDialog<Locale>(
      title: l10n.settingsLanguageTitle,
      cancelLabel: l10n.commonCancel,
      selected: currentLocale,
      options: supportedLocales
          .map(
            (locale) => _ChoiceOption<Locale>(locale, _localeLabel(locale)),
          )
          .toList(),
    );

    if (result != null) {
      await settings.setLocale(result);
    }
  }

  Future<void> _chooseThemeMode(AppLocalizations l10n) async {
    final settings = SettingsService.instance;

    final result = await _showChoiceDialog<ThemeMode>(
      title: l10n.settingsThemeTitle,
      cancelLabel: l10n.commonCancel,
      selected: settings.themeMode,
      options: ThemeMode.values
          .map(
            (mode) =>
                _ChoiceOption<ThemeMode>(mode, _themeModeLabel(mode, l10n)),
          )
          .toList(),
    );

    if (result != null) {
      await settings.setThemeMode(result);
    }
  }

  Future<void> _chooseColorFormat(AppLocalizations l10n) async {
    final settings = SettingsService.instance;

    final result = await _showChoiceDialog<ColorFormat>(
      title: l10n.settingsCopyFormatTitle,
      cancelLabel: l10n.commonCancel,
      selected: settings.colorFormat,
      options: ColorFormat.values
          .map(
            (format) => _ChoiceOption<ColorFormat>(format, format.label),
          )
          .toList(),
    );

    if (result != null) {
      await settings.setColorFormat(result);
    }
  }

  Future<void> _choosePaletteSize(AppLocalizations l10n) async {
    final settings = SettingsService.instance;

    final result = await _showChoiceDialog<int>(
      title: l10n.settingsPaletteSizeTitle,
      cancelLabel: l10n.commonCancel,
      selected: settings.paletteColorCount,
      options: [8, 16, 24]
          .map((count) => _ChoiceOption<int>(count, '$count'))
          .toList(),
    );

    if (result != null) {
      await settings.setPaletteColorCount(result);
    }
  }

  Future<void> _resetSettings() async {
    final l10n = AppLocalizations.of(context);

    final shouldReset = await showMetroDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.settingsResetTitle),
          content: Text(l10n.settingsResetMessage),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.commonClear),
            ),
          ],
        );
      },
    );

    if (shouldReset != true) {
      return;
    }

    await SettingsService.instance.resetSettings();
  }

  void _showAbout() {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    showMetroDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icon/icon.png',
                width: 72,
                height: 72,
              ),
              const SizedBox(height: 16),
              Text(
                'f.Tintia',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.settingsTagline,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: metro.inkSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                '1.2.0',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: metro.inkSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '(c) Flakesoft 2026 • GNU GPL v3.0',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 36, bottom: 4),
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        ...children,
      ],
    );
  }

  Widget _rowShell({
    required Widget child,
    VoidCallback? onTap,
  }) {
    final metro = MetroColors.of(context);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: metro.divider, width: 1),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        hoverColor: metro.hover,
        highlightColor: metro.hover,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
          child: child,
        ),
      ),
    );
  }

  Widget _choiceRow({
    required String title,
    required String subtitle,
    required String value,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return _rowShell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: metro.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right,
            size: 20,
            color: metro.inkSecondary,
          ),
        ],
      ),
    );
  }

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    // The row itself is not tappable: the toggle handles its own taps,
    // so the two never compete in the gesture arena.
    return _rowShell(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: metro.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          MetroToggle(value: value, onChanged: onChanged, label: title),
        ],
      ),
    );
  }

  Widget _actionRow({
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final enabled = onTap != null;

    return _rowShell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: enabled ? metro.ink : metro.inkSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Icon(
            Icons.chevron_right,
            size: 20,
            color: metro.inkSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildAccentPicker(AppLocalizations l10n) {
    final settings = SettingsService.instance;
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return _rowShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsAccentTitle,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 2),
          Text(
            l10n.settingsAccentSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: MetroLayout.tileGap,
            runSpacing: MetroLayout.tileGap,
            children: [
              for (final accent in MetroAccents.all)
                _buildAccentSwatch(accent, settings),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccentSwatch(Color accent, SettingsService settings) {
    final selected = settings.accentColor.toARGB32() == accent.toARGB32();
    final foreground = MetroColors.inkOn(accent);

    return GestureDetector(
      onTap: () => settings.setAccentColor(accent),
      child: Container(
        width: 44,
        height: 44,
        color: accent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (selected)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: foreground, width: 3),
                  ),
                ),
              ),
            if (selected)
              Center(
                child: Icon(Icons.check, size: 20, color: foreground),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        final l10n = AppLocalizations.of(context);
        const supportedLocales = AppLocalizations.supportedLocales;
        final currentLocale = supportedLocales.contains(settings.locale)
            ? settings.locale
            : SettingsService.defaultLocale;

        final savedCountLabel = _isLoadingCount
            ? l10n.commonLoading
            : _savedColorCount == 0
                ? l10n.historyNoColors
                : _savedColorCount == 1
                    ? l10n.settingsSavedColorsCountOne
                    : l10n.settingsSavedColorsCountMany(_savedColorCount);

        return MetroPageScaffold(
          selectedIndex: 5,
          onNavigate: widget.onNavigate ?? (_) {},
          commands: [
            MetroCommand(
              icon: Icons.bookmark_border,
              label: l10n.navSavedColors,
              onPressed: widget.onNavigate == null
                  ? null
                  : () => widget.onNavigate!(4),
            ),
            MetroCommand(
              icon: Icons.info_outline,
              label: l10n.settingsAboutSection,
              onPressed: _showAbout,
            ),
          ],
          child: LayoutBuilder(
            builder: (context, constraints) {
              final margin = MetroLayout.pageMargin(constraints.maxWidth);

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(margin, 4, margin, 48),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSection(l10n.settingsAppearanceSection, [
                          _buildAccentPicker(l10n),
                          _choiceRow(
                            title: l10n.settingsThemeTitle,
                            subtitle: l10n.settingsThemeSubtitle('f.Tintia'),
                            value: _themeModeLabel(
                              settings.themeMode,
                              l10n,
                            ),
                            onTap: () => _chooseThemeMode(l10n),
                          ),
                          _choiceRow(
                            title: l10n.settingsLanguageTitle,
                            subtitle: l10n.settingsLanguageSubtitle,
                            value: _localeLabel(currentLocale),
                            onTap: () => _chooseLanguage(l10n),
                          ),
                          _toggleRow(
                            title: l10n.settingsSimpleMode,
                            subtitle: l10n.settingsSimpleModeSubtitle,
                            value: settings.simpleMode,
                            onChanged: settings.setSimpleMode,
                          ),
                          _toggleRow(
                            title: l10n.settingsDragPickTitle,
                            subtitle: l10n.settingsDragPickSubtitle,
                            value: settings.dragPickMode,
                            onChanged: settings.setDragPickMode,
                          ),
                          _toggleRow(
                            title: l10n.settingsSimpleMode,
                            subtitle: l10n.settingsSimpleModeSubtitle,
                            value: settings.simpleMode,
                            onChanged: settings.setSimpleMode,
                          ),
                          _toggleRow(
                            title: l10n.settingsDragPickTitle,
                            subtitle: l10n.settingsDragPickSubtitle,
                            value: settings.dragPickMode,
                            onChanged: settings.setDragPickMode,
                          ),
                        ]),
                        _buildSection(l10n.settingsColorsSection, [
                          _choiceRow(
                            title: l10n.settingsCopyFormatTitle,
                            subtitle: l10n.settingsCopyFormatSubtitle,
                            value: settings.colorFormat.label,
                            onTap: () => _chooseColorFormat(l10n),
                          ),
                          _choiceRow(
                            title: l10n.settingsPaletteSizeTitle,
                            subtitle: l10n.settingsPaletteSizeSubtitle,
                            value: '${settings.paletteColorCount}',
                            onTap: () => _choosePaletteSize(l10n),
                          ),
                          _toggleRow(
                            title: l10n.settingsAutoSaveTitle,
                            subtitle: l10n.settingsAutoSaveSubtitle,
                            value: settings.autoSaveColors,
                            onChanged: settings.setAutoSaveColors,
                          ),
                        ]),
                        _buildSection(l10n.settingsDataSection, [
                          _actionRow(
                            title: l10n.settingsSavedColorsTitle,
                            subtitle: savedCountLabel,
                            onTap: widget.onNavigate == null
                                ? null
                                : () => widget.onNavigate!(4),
                          ),
                          _actionRow(
                            title: l10n.commonClear,
                            subtitle: l10n.settingsSavedColorsTitle,
                            onTap: _isLoadingCount || _savedColorCount == 0
                                ? null
                                : _clearSavedColors,
                          ),
                          _actionRow(
                            title: l10n.settingsResetTitle,
                            subtitle: l10n.settingsResetMessage,
                            onTap: _resetSettings,
                          ),
                        ]),
                        _buildSection(l10n.settingsAboutSection, [
                          _actionRow(
                            title: l10n.settingsAboutSection,
                            subtitle: l10n.settingsTagline,
                            onTap: _showAbout,
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ChoiceOption<T> {
  final T value;
  final String label;

  const _ChoiceOption(this.value, this.label);
}
