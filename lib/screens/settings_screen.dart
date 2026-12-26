import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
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
      default:
        return locale.toLanguageTag();
    }
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            title.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: metro.inkSecondary,
              letterSpacing: 1.4,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: metro.subtle,
            border: Border.all(color: metro.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: metro.divider,
                  ),
                children[index],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return InkWell(
      onTap: onTap,
      hoverColor: metro.hover,
      highlightColor: metro.hover,
      splashFactory: NoSplash.splashFactory,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: metro.accent),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: metro.ink,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: metro.inkSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChoice({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final metro = MetroColors.of(context);

    return InkWell(
      onTap: onTap,
      hoverColor: metro.hover,
      highlightColor: metro.hover,
      splashFactory: NoSplash.splashFactory,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? metro.accent : Colors.transparent,
          border: Border.all(
            color: selected ? metro.accent : metro.divider,
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
            color: selected ? metro.onAccent : metro.ink,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    final l10n = AppLocalizations.of(context);
    const supportedLocales =
        AppLocalizations.supportedLocales;
    final currentLocale = supportedLocales.contains(
      settings.locale,
    )
        ? settings.locale
        : SettingsService.defaultLocale;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        final theme = Theme.of(context);
        final metro = MetroColors.of(context);
        final dropdownStyle = theme.textTheme.bodyMedium?.copyWith(
          color: metro.accent,
          fontWeight: FontWeight.w600,
        );

        return Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                24,
                24,
                24,
                40,
              ),
              children: [
                _buildSection(
                  title: l10n.settingsLanguageSection,
                  children: [
                    _buildRow(
                      icon: Icons.translate_outlined,
                      title: l10n.settingsLanguageTitle,
                      subtitle: l10n.settingsLanguageSubtitle,
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<Locale>(
                          value: currentLocale,
                          isDense: true,
                          borderRadius: BorderRadius.zero,
                          dropdownColor:
                              theme.colorScheme.surfaceContainerHigh,
                          style: dropdownStyle,
                          icon: Icon(
                            Icons.expand_more,
                            size: 20,
                            color: metro.accent,
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              settings.setLocale(value);
                            }
                          },
                          items: supportedLocales
                              .map(
                                (locale) => DropdownMenuItem(
                                  value: locale,
                                  child: Text(
                                    _localeLabel(locale),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _buildSection(
                  title: l10n.settingsAppearanceSection,
                  children: [
                    _buildRow(
                      icon: Icons.brightness_6_outlined,
                      title: l10n.settingsThemeTitle,
                      subtitle: l10n.settingsThemeSubtitle(
                        'f.Tintia',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        16,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ThemeMode.values
                            .map(
                              (mode) => _buildChoice(
                                label: _themeModeLabel(
                                  mode,
                                  l10n,
                                ),
                                selected:
                                    settings.themeMode == mode,
                                onTap: () =>
                                    settings.setThemeMode(mode),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    _buildRow(
                      icon: Icons.palette_outlined,
                      title: l10n.settingsDynamicColorTitle,
                      subtitle:
                          l10n.settingsDynamicColorSubtitle,
                      onTap: () => settings.setUseDynamicColor(
                        !settings.useDynamicColor,
                      ),
                      trailing: _MetroToggle(
                        value: settings.useDynamicColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _buildSection(
                  title: l10n.settingsColorsSection,
                  children: [
                    _buildRow(
                      icon: Icons.copy_all_outlined,
                      title: l10n.settingsCopyFormatTitle,
                      subtitle:
                          l10n.settingsCopyFormatSubtitle,
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<ColorFormat>(
                          value: settings.colorFormat,
                          isDense: true,
                          borderRadius: BorderRadius.zero,
                          dropdownColor:
                              theme.colorScheme.surfaceContainerHigh,
                          style: dropdownStyle,
                          icon: Icon(
                            Icons.expand_more,
                            size: 20,
                            color: metro.accent,
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              settings.setColorFormat(value);
                            }
                          },
                          items: ColorFormat.values
                              .map(
                                (format) => DropdownMenuItem(
                                  value: format,
                                  child: Text(format.label),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    _buildRow(
                      icon: Icons.auto_awesome_outlined,
                      title: l10n.settingsAutoSaveTitle,
                      subtitle: l10n.settingsAutoSaveSubtitle,
                      onTap: () => settings.setAutoSaveColors(
                        !settings.autoSaveColors,
                      ),
                      trailing: _MetroToggle(
                        value: settings.autoSaveColors,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _buildSection(
                  title: l10n.settingsDataSection,
                  children: [
                    _buildRow(
                      icon: Icons.bookmark_border,
                      title: l10n.settingsSavedColorsTitle,
                      subtitle: _isLoadingCount
                          ? l10n.commonLoading
                          : _savedColorCount == 1
                              ? l10n.settingsSavedColorsCountOne
                              : l10n.settingsSavedColorsCountMany(
                                  _savedColorCount,
                                ),
                      trailing: TextButton(
                        onPressed: _savedColorCount == 0
                            ? null
                            : _clearSavedColors,
                        child: Text(l10n.commonClear),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _buildSection(
                  title: l10n.settingsAboutSection,
                  children: [
                    _buildRow(
                      icon: Icons.info_outline,
                      title: 'f.Tintia',
                      subtitle: l10n.settingsTagline,
                      trailing: Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: metro.inkSecondary,
                      ),
                      onTap: () {
                        showAboutDialog(
                          context: context,
                          applicationName: 'f.Tintia',
                          applicationLegalese:
                              '(c) Flakesoft 2026 • GNU GPL v3.0',
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetroToggle extends StatelessWidget {
  final bool value;

  const _MetroToggle({
    super.key,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);

    return Container(
      width: 44,
      height: 22,
      decoration: BoxDecoration(
        color: value ? metro.accent : Colors.transparent,
        border: Border.all(
          color: value ? metro.accent : metro.inkSecondary,
          width: 2,
        ),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        alignment:
            value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 10,
          height: 14,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          color: value ? metro.onAccent : metro.inkSecondary,
        ),
      ),
    );
  }
}
