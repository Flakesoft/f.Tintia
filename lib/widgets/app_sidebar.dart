import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/metro_theme.dart';

/// A full-color Start-style navigation drawer.
class AppSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  const AppSidebar({
    super.key,
    this.selectedIndex = 0,
    this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    final destinations = <({IconData icon, String label})>[
      (icon: Icons.home_outlined, label: l10n.navHome),
      (icon: Icons.history_outlined, label: l10n.navSavedColors),
      (icon: Icons.palette_outlined, label: l10n.navColorPalette),
      (icon: Icons.settings_outlined, label: l10n.navSettings),
    ];

    return ColoredBox(
      color: metro.accent,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 4),
              child: Text(
                'f.Tintia',
                style: theme.textTheme.displaySmall?.copyWith(
                  fontSize: 44,
                  fontWeight: FontWeight.w200,
                  letterSpacing: 0,
                  color: metro.onAccent,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
              child: Text(
                l10n.settingsTagline,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w300,
                  color: metro.onAccent.withValues(alpha: 0.8),
                ),
              ),
            ),
            for (var index = 0; index < destinations.length; index++)
              _buildDestination(
                theme: theme,
                metro: metro,
                index: index,
                icon: destinations[index].icon,
                label: destinations[index].label,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestination({
    required ThemeData theme,
    required MetroColors metro,
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = index == selectedIndex;
    final foreground = selected ? metro.accent : metro.onAccent;

    return Material(
      color: selected ? metro.onAccent : Colors.transparent,
      child: InkWell(
        onTap: onDestinationSelected == null
            ? null
            : () => onDestinationSelected!(index),
        hoverColor: selected
            ? Colors.transparent
            : metro.onAccent.withValues(alpha: 0.10),
        highlightColor: metro.onAccent.withValues(alpha: 0.16),
        splashFactory: NoSplash.splashFactory,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(icon, size: 22, color: foreground),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 19,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w300,
                      letterSpacing: 0.3,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
