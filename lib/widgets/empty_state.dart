import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('empty'),
      children: [
        Icon(
          Icons.colorize,
          size: 96,
          color: Theme.of(context)
              .colorScheme
              .primary,
        ),

        const SizedBox(
          height: 16,
        ),

        Text(
          AppLocalizations.of(context)
              .paletteEmptyPickImage,
          style: Theme.of(context)
              .textTheme
              .titleMedium,
        ),

        const SizedBox(
          height: 4,
        ),
      ],
    );
  }
}
