import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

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

    return NavigationDrawer(
      selectedIndex: selectedIndex,
      onDestinationSelected:
          onDestinationSelected,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            28,
            24,
            16,
            12,
          ),
          child: Text(
            'f.Tintia',
          ),
        ),

        NavigationDrawerDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: Text(l10n.navHome),
        ),

        NavigationDrawerDestination(
          icon: const Icon(
            Icons.history_outlined,
          ),
          selectedIcon: const Icon(
            Icons.history,
          ),
          label: Text(l10n.navSavedColors),
        ),

        NavigationDrawerDestination(
          icon: const Icon(
            Icons.palette_outlined,
          ),
          selectedIcon: const Icon(
            Icons.palette,
          ),
          label: Text(l10n.navColorPalette),
        ),

        NavigationDrawerDestination(
          icon: const Icon(
            Icons.settings_outlined,
          ),
          selectedIcon: const Icon(
            Icons.settings,
          ),
          label: Text(l10n.navSettings),
        ),
      ],
    );
  }
}
