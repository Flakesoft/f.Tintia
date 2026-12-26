import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/metro_theme.dart';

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
    final l10n = AppLocalizations.of(context);

    final destinations = <({IconData icon, String label})>[
      (icon: Icons.home_outlined, label: l10n.navHome),
      (icon: Icons.history_outlined, label: l10n.navSavedColors),
      (icon: Icons.palette_outlined, label: l10n.navColorPalette),
      (icon: Icons.settings_outlined, label: l10n.navSettings),
    ];

    return ColoredBox(
      color: MetroColors.chrome,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, 4),
              child: Text(
                'f.Tintia',
                style: TextStyle(
                  color: MetroColors.chromeInk,
                  fontSize: 30,
                  fontWeight: FontWeight.w200,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Text(
                l10n.settingsTagline,
                style: const TextStyle(
                  color: MetroColors.chromeInkSecondary,
                  fontSize: 12,
                ),
              ),
            ),
            for (var index = 0; index < destinations.length; index++)
              _buildDestination(
                context,
                index: index,
                icon: destinations[index].icon,
                label: destinations[index].label,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestination(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final metro = MetroColors.of(context);
    final selected = index == selectedIndex;
    final foreground = selected ? metro.onAccent : MetroColors.chromeInk;

    return Material(
      color: selected ? metro.accent : Colors.transparent,
      child: InkWell(
        onTap: onDestinationSelected == null
            ? null
            : () => onDestinationSelected!(index),
        hoverColor: Colors.white.withValues(alpha: 0.08),
        highlightColor: Colors.white.withValues(alpha: 0.12),
        splashFactory: NoSplash.splashFactory,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(icon, size: 20, color: foreground),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 15,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w400,
                      letterSpacing: 0.2,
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
