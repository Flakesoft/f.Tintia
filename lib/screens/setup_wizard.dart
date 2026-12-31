import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_dialog.dart';
import '../widgets/metro_turnstile.dart';

/// The first-run setup wizard, Windows 8 OOBE style: full-screen pages
/// on a solid accent background, turning in with the turnstile, with
/// skip/back/next square buttons pinned to the bottom. Every line of
/// text is lowercase, matching the app's copy convention.
class SetupWizard extends StatefulWidget {
  final VoidCallback onFinish;
  final VoidCallback onTryPhoto;

  const SetupWizard({
    super.key,
    required this.onFinish,
    required this.onTryPhoto,
  });

  @override
  State<SetupWizard> createState() => _SetupWizardState();
}

class _SetupWizardState extends State<SetupWizard> {
  int _page = 0;

  static const int _pageCount = 4;

  void _next() {
    if (_page < _pageCount - 1) {
      setState(() {
        _page++;
      });
    }
  }

  void _back() {
    if (_page > 0) {
      setState(() {
        _page--;
      });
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

  Future<void> _chooseLanguage() async {
    final settings = SettingsService.instance;
    const supportedLocales = AppLocalizations.supportedLocales;
    final currentLocale = supportedLocales.contains(settings.locale)
        ? settings.locale
        : SettingsService.defaultLocale;
    final l10n = AppLocalizations.of(context);

    final result = await showMetroDialog<Locale>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final metro = MetroColors.of(dialogContext);

        return AlertDialog(
          title: Text(l10n.settingsLanguageTitle),
          contentPadding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final locale in supportedLocales)
                    Material(
                      color: locale == currentLocale
                          ? metro.accent
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(dialogContext).pop(locale),
                        hoverColor: locale == currentLocale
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
                                  _localeLabel(locale),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: locale == currentLocale
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: locale == currentLocale
                                        ? metro.onAccent
                                        : metro.ink,
                                  ),
                                ),
                              ),
                              if (locale == currentLocale)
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
              child: Text(l10n.commonCancel),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await settings.setLocale(result);
    }
  }

  Widget _buildPage(int page) {
    switch (page) {
      case 1:
        return _buildPersonalizePage();
      case 2:
        return _buildTryPage();
      case 3:
        return _buildDonePage();
      default:
        return _buildWelcomePage();
    }
  }

  Widget _buildWelcomePage() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final foreground = metro.onAccent;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icon/icon.png', width: 96, height: 96),
            const SizedBox(height: 28),
            Text(
              'f.Tintia',
              style: theme.textTheme.displayMedium?.copyWith(
                color: foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.wizardTagline,
              style: theme.textTheme.titleLarge?.copyWith(
                color: foreground.withValues(alpha: 0.85),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeTile(
    ThemeMode mode,
    String label,
    ThemeMode current,
    Color foreground,
    Color background,
  ) {
    final selected = mode == current;

    return Expanded(
      child: GestureDetector(
        onTap: () => SettingsService.instance.setThemeMode(mode),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: selected ? foreground : Colors.transparent,
            border: Border.all(color: foreground, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? background : foreground,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalizePage() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final settings = SettingsService.instance;
    final foreground = metro.onAccent;
    final background = metro.accent;

    const supportedLocales = AppLocalizations.supportedLocales;
    final currentLocale = supportedLocales.contains(settings.locale)
        ? settings.locale
        : SettingsService.defaultLocale;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.wizardPersonalize,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: foreground,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                l10n.settingsThemeTitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: foreground.withValues(alpha: 0.8),
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildThemeTile(
                    ThemeMode.light,
                    l10n.settingsThemeLight,
                    settings.themeMode,
                    foreground,
                    background,
                  ),
                  const SizedBox(width: MetroLayout.tileGap),
                  _buildThemeTile(
                    ThemeMode.dark,
                    l10n.settingsThemeDark,
                    settings.themeMode,
                    foreground,
                    background,
                  ),
                  const SizedBox(width: MetroLayout.tileGap),
                  _buildThemeTile(
                    ThemeMode.system,
                    l10n.settingsThemeSystem,
                    settings.themeMode,
                    foreground,
                    background,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                l10n.settingsAccentTitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: foreground.withValues(alpha: 0.8),
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: MetroLayout.tileGap,
                runSpacing: MetroLayout.tileGap,
                children: [
                  for (final accent in MetroAccents.all)
                    _buildAccentSwatch(accent, settings, foreground),
                ],
              ),
              const SizedBox(height: 24),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _chooseLanguage,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsLanguageTitle,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: foreground,
                            ),
                          ),
                          Text(
                            _localeLabel(currentLocale),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: foreground.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: foreground.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsSimpleMode,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: foreground,
                          ),
                        ),
                        Text(
                          l10n.settingsSimpleModeSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: foreground.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  _WizardToggle(
                    value: settings.simpleMode,
                    background: background,
                    foreground: foreground,
                    onChanged: settings.setSimpleMode,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccentSwatch(
    Color accent,
    SettingsService settings,
    Color foreground,
  ) {
    final selected = settings.accentColor.toARGB32() == accent.toARGB32();
    final ink = MetroColors.inkOn(accent);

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
                    border: Border.all(color: ink, width: 3),
                  ),
                ),
              ),
            if (selected)
              Center(child: Icon(Icons.check, size: 20, color: ink)),
          ],
        ),
      ),
    );
  }

  Widget _buildTryPage() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final foreground = metro.onAccent;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.wizardTryTitle,
              style: theme.textTheme.displaySmall?.copyWith(
                color: foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.wizardTryHint,
              style: theme.textTheme.titleLarge?.copyWith(
                color: foreground.withValues(alpha: 0.85),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: metro.accent,
              ),
              onPressed: widget.onTryPhoto,
              icon: const Icon(Icons.image_outlined, size: 18),
              label: Text(l10n.commonSelectImage),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonePage() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final foreground = metro.onAccent;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 72, color: foreground),
            const SizedBox(height: 24),
            Text(
              l10n.wizardDoneTitle,
              style: theme.textTheme.displaySmall?.copyWith(
                color: foreground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.wizardDoneHint,
              style: theme.textTheme.titleLarge?.copyWith(
                color: foreground.withValues(alpha: 0.85),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: SettingsService.instance,
      builder: (context, child) {
        final metro = MetroColors.of(context);
        final foreground = metro.onAccent;
        final margin = MetroLayout.pageMargin(
          MediaQuery.of(context).size.width,
        );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              if (_page > 0) {
                _back();
              } else {
                widget.onFinish();
              }
            }
          },
          child: AnimatedContainer(
            duration: MetroMotion.pageDuration,
            curve: MetroMotion.pageCurve,
            color: metro.accent,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: MetroTurnstileSwitcher(
                      index: _page,
                      builder: _buildPage,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(margin, 8, margin, 16),
                    child: Row(
                      children: [
                        if (_page < _pageCount - 1)
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: foreground,
                            ),
                            onPressed: widget.onFinish,
                            child: Text(l10n.wizardSkip),
                          ),
                        if (_page > 0)
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: foreground,
                            ),
                            onPressed: _back,
                            child: Text(l10n.wizardBack),
                          ),
                        const Spacer(),
                        for (var i = 0; i < _pageCount; i++)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(
                              horizontal: 3,
                            ),
                            color: i == _page
                                ? foreground
                                : foreground.withValues(alpha: 0.35),
                          ),
                        const Spacer(),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: metro.accent,
                          ),
                          onPressed:
                              _page == _pageCount - 1 ? widget.onFinish : _next,
                          child: Text(
                            _page == _pageCount - 1
                                ? l10n.wizardStart
                                : l10n.wizardNext,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Pill toggle restyled for the accent background: white track/thumb
/// inverted against the accent field.
class _WizardToggle extends StatelessWidget {
  final bool value;
  final Color background;
  final Color foreground;
  final ValueChanged<bool> onChanged;

  const _WizardToggle({
    required this.value,
    required this.background,
    required this.foreground,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 56,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: value ? foreground : Colors.transparent,
          border: Border.all(color: foreground, width: 2),
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              top: 2,
              bottom: 2,
              left: value ? 28 : 2,
              child: Container(
                width: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? background : foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
