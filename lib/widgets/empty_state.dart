import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/metro_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Padding(
      key: const ValueKey('empty'),
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: metro.subtle,
              border: Border.all(color: metro.divider),
            ),
            child: Icon(
              Icons.colorize_outlined,
              size: 40,
              color: metro.accent,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            AppLocalizations.of(context).paletteEmptyPickImage,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w300,
              color: metro.ink,
            ),
          ),
        ],
      ),
    );
  }
}
