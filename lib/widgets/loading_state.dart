import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('loading'),
      children: [
        Icon(
          Icons.hourglass_top,
          size: 72,
          color: Theme.of(context)
              .colorScheme
              .primary,
        ),

        const SizedBox(
          height: 20,
        ),

        Text(
          AppLocalizations.of(context).loadingImage,
          style: Theme.of(context)
              .textTheme
              .titleMedium,
        ),
      ],
    );
  }
}
