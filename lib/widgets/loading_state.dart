import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/metro_theme.dart';

class LoadingState extends StatelessWidget {
  const LoadingState({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Padding(
      key: const ValueKey('loading'),
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Container(
            width: 112,
            height: 112,
            color: metro.accent,
            child: Center(
              child: SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: metro.onAccent,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            AppLocalizations.of(context).loadingImage,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w300,
              color: metro.ink,
            ),
          ),
        ],
      ),
    );
  }
}
