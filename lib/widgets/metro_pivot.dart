import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

/// Windows 8 Pivot header used at the top of every top-level page.
///
/// The current page title is large and light; the other destinations sit
/// smaller and dimmed on the same baseline. There is no underline, no
/// accent band and no app bar: the pivot sits directly on the page canvas,
/// exactly like built-in Windows 8 apps.
class MetroPivotHeader extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  const MetroPivotHeader({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final margin = MetroLayout.pageMargin(screenWidth);
    // Phone sizing: a slightly smaller selected title and tighter
    // spacing, like the Windows Phone pivot on a handset.
    final compact = screenWidth < 600;

    final labels = [
      l10n.navHome,
      l10n.navColorPalette,
      l10n.navMixer,
      l10n.navGradientLab,
      l10n.navSavedColors,
      l10n.navSettings,
    ];

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, compact ? 14 : 20, margin, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'f.Tintia',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
                color: metro.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  for (var index = 0; index < labels.length; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        right: index == labels.length - 1
                            ? 0
                            : (compact ? 24 : 36),
                      ),
                      child: InkWell(
                        onTap: index == selectedIndex
                            ? null
                            : () => onNavigate(index),
                        hoverColor: metro.hover,
                        highlightColor: metro.hover,
                        splashFactory: NoSplash.splashFactory,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 2,
                          ),
                          child: AnimatedDefaultTextStyle(
                            duration: SettingsService.instance.reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            curve: MetroMotion.pageCurve,
                            style: index == selectedIndex
                                ? theme.textTheme.displaySmall!.copyWith(
                                    fontSize: compact ? 34 : 42,
                                  )
                                : theme.textTheme.titleLarge!.copyWith(
                                    fontSize: compact ? 18 : 20,
                                    fontWeight: FontWeight.w400,
                                    color: metro.inkSecondary,
                                  ),
                            child: Text(labels[index]),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
