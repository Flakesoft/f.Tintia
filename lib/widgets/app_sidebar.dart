import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/metro_theme.dart';

/// The dark Xbox Music style navigation sidebar.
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

    return ColoredBox(
      color: MetroColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBrand(),
            const SizedBox(height: 20),
            _buildPrimaryItem(
              context,
              index: 0,
              label: l10n.navHome,
            ),
            _buildPrimaryItem(
              context,
              index: 2,
              label: l10n.navColorPalette,
            ),
            _buildPrimaryItem(
              context,
              index: 1,
              label: l10n.navSavedColors,
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: MetroColors.sidebarDivider),
              ),
            ),
            _buildSecondaryItem(
              context,
              index: 3,
              icon: Icons.settings_outlined,
              label: l10n.navSettings,
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 22),
              child: Text(
                l10n.settingsTagline,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: MetroColors.sidebarInkSecondary.withValues(
                        alpha: 0.45,
                      ),
                      fontSize: 11,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrand() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 20, 0),
      child: Row(
        children: [
          Image.asset(
            'assets/icon/icon.png',
            width: 36,
            height: 36,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'f.Tintia',
              style: TextStyle(
                color: MetroColors.sidebarInk,
                fontSize: 20,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.1,
              ),
            ),
          ),
          const Icon(
            Icons.menu,
            color: Color(0xFF3FAE2A),
            size: 24,
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryItem(
    BuildContext context, {
    required int index,
    required String label,
  }) {
    final selected = index == selectedIndex;
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Material(
      color: selected ? metro.accent : Colors.transparent,
      child: InkWell(
        onTap: onDestinationSelected == null
            ? null
            : () => onDestinationSelected!(index),
        hoverColor: selected
            ? Colors.transparent
            : MetroColors.sidebarInk.withValues(alpha: 0.06),
        highlightColor: MetroColors.sidebarInk.withValues(alpha: 0.10),
        splashFactory: NoSplash.splashFactory,
        child: SizedBox(
          height: 56,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                label,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: selected ? FontWeight.w400 : FontWeight.w300,
                  letterSpacing: 0.2,
                  color: selected
                      ? metro.onAccent
                      : MetroColors.sidebarInkSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = index == selectedIndex;
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Material(
      color: selected ? metro.accent : Colors.transparent,
      child: InkWell(
        onTap: onDestinationSelected == null
            ? null
            : () => onDestinationSelected!(index),
        hoverColor: selected
            ? Colors.transparent
            : MetroColors.sidebarInk.withValues(alpha: 0.06),
        highlightColor: MetroColors.sidebarInk.withValues(alpha: 0.10),
        splashFactory: NoSplash.splashFactory,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? metro.onAccent
                      : MetroColors.sidebarInkSecondary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                      letterSpacing: 0.1,
                      color: selected
                          ? metro.onAccent
                          : MetroColors.sidebarInkSecondary,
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
