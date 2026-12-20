import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';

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

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          8,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...children,
          ],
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
        return Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildSectionCard(
                  title: l10n.settingsLanguageSection,
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.translate_outlined,
                      ),
                      title: Text(
                        l10n.settingsLanguageTitle,
                      ),
                      subtitle: Text(
                        l10n.settingsLanguageSubtitle,
                      ),
                      trailing:
                          DropdownButton<Locale>(
                        value: currentLocale,
                        underline:
                            const SizedBox.shrink(),
                        onChanged: (value) {
                          if (value != null) {
                            settings.setLocale(
                              value,
                            );
                          }
                        },
                        items: supportedLocales
                            .map(
                              (locale) =>
                                  DropdownMenuItem(
                                value: locale,
                                child: Text(
                                  _localeLabel(
                                    locale,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: l10n.settingsAppearanceSection,
                  children: [
                    ListTile(
                      contentPadding:
                          const EdgeInsets.all(0),
                      leading: const Icon(
                        Icons.brightness_6_outlined,
                      ),
                      title: Text(
                        l10n.settingsThemeTitle,
                      ),
                      subtitle: Text(
                        l10n.settingsThemeSubtitle(
                          'f.Tintia',
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ThemeMode.values
                            .map(
                              (mode) => ChoiceChip(
                                label: Text(
                                  _themeModeLabel(
                                    mode,
                                    l10n,
                                  ),
                                ),
                                selected: settings
                                        .themeMode ==
                                    mode,
                                onSelected: (_) =>
                                    settings
                                        .setThemeMode(
                                  mode,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding:
                          EdgeInsets.zero,
                      secondary: const Icon(
                        Icons.palette_outlined,
                      ),
                      title: Text(
                        l10n.settingsDynamicColorTitle,
                      ),
                      subtitle: Text(
                        l10n.settingsDynamicColorSubtitle,
                      ),
                      value: settings.useDynamicColor,
                      onChanged: (value) {
                        settings.setUseDynamicColor(
                          value,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: l10n.settingsColorsSection,
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.copy_all_outlined,
                      ),
                      title: Text(
                        l10n.settingsCopyFormatTitle,
                      ),
                      subtitle: Text(
                        l10n.settingsCopyFormatSubtitle,
                      ),
                      trailing:
                          DropdownButton<ColorFormat>(
                        value: settings.colorFormat,
                        underline:
                            const SizedBox.shrink(),
                        onChanged: (value) {
                          if (value != null) {
                            settings.setColorFormat(
                              value,
                            );
                          }
                        },
                        items: ColorFormat.values
                            .map(
                              (format) =>
                                  DropdownMenuItem(
                                value: format,
                                child: Text(
                                  format.label,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding:
                          EdgeInsets.zero,
                      secondary: const Icon(
                        Icons.auto_awesome_outlined,
                      ),
                      title: Text(
                        l10n.settingsAutoSaveTitle,
                      ),
                      subtitle: Text(
                        l10n.settingsAutoSaveSubtitle,
                      ),
                      value:
                          settings.autoSaveColors,
                      onChanged: (value) {
                        settings.setAutoSaveColors(
                          value,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: l10n.settingsDataSection,
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.bookmark_border,
                      ),
                      title: Text(
                        l10n.settingsSavedColorsTitle,
                      ),
                      subtitle: Text(
                        _isLoadingCount
                            ? l10n.commonLoading
                            : _savedColorCount == 1
                                ? l10n
                                    .settingsSavedColorsCountOne
                                : l10n
                                    .settingsSavedColorsCountMany(
                                    _savedColorCount,
                                  ),
                      ),
                      trailing: TextButton(
                        onPressed:
                            _savedColorCount == 0
                                ? null
                                : _clearSavedColors,
                        child: Text(l10n.commonClear),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  title: l10n.settingsAboutSection,
                  children: [
                    ListTile(
                      contentPadding:
                          EdgeInsets.zero,
                      leading: const Icon(
                        Icons.info_outline,
                      ),
                      title: const Text('f.Tintia'),
                      subtitle: Text(
                        l10n.settingsTagline,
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
