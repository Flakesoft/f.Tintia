import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

class HomePaletteSection extends StatelessWidget {
  final List<Color> palette;

  final bool isPaletteLoading;

  final VoidCallback onOpenPalette;

  const HomePaletteSection({
    super.key,
    required this.palette,
    required this.isPaletteLoading,
    required this.onOpenPalette,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.paletteTitle.toUpperCase(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: metro.inkSecondary,
                  letterSpacing: 1.4,
                ),
              ),
            ),
            if (palette.isNotEmpty)
              TextButton(
                onPressed: onOpenPalette,
                child: Text(l10n.commonViewAll),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (isPaletteLoading)
          _buildLoadingState(context)
        else if (palette.isEmpty)
          _buildEmptyState(context)
        else
          _buildPalette(context),
      ],
    );
  }

  Widget _buildPalette(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        int columns;

        if (width >= 680) {
          columns = 8;
        } else if (width >= 520) {
          columns = 6;
        } else if (width >= 360) {
          columns = 4;
        } else {
          columns = 3;
        }

        const spacing = 8.0;
        final itemWidth =
            (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: palette
              .map(
                (color) => SizedBox(
                  width: itemWidth,
                  child: _buildPaletteSwatch(
                    context,
                    color,
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildPaletteSwatch(
    BuildContext context,
    Color color,
  ) {
    final metro = MetroColors.of(context);
    final value = SettingsService.instance.formatColor(color);
    final inkOnColor = MetroColors.inkOn(color);

    return Tooltip(
      message: value,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: metro.divider),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => _copyColor(
                context,
                color,
              ),
              hoverColor: inkOnColor.withValues(alpha: 0.12),
              highlightColor: inkOnColor.withValues(alpha: 0.18),
              splashFactory: NoSplash.splashFactory,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(
    BuildContext context,
  ) {
    final metro = MetroColors.of(context);

    return Container(
      height: 96,
      decoration: BoxDecoration(
        color: metro.subtle,
        border: Border.all(color: metro.divider),
      ),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: metro.accent,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Container(
      height: 96,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: metro.subtle,
        border: Border.all(color: metro.divider),
      ),
      child: Center(
        child: Text(
          AppLocalizations.of(context).paletteNoDominantColors,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: metro.inkSecondary,
          ),
        ),
      ),
    );
  }

  Future<void> _copyColor(
    BuildContext context,
    Color color,
  ) async {
    final value = SettingsService.instance.formatColor(color);

    await Clipboard.setData(
      ClipboardData(text: value),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).commonValueCopied(value),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
