import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'companion_tile_grid.dart';
import 'metro_tile.dart';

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                l10n.paletteTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                  color: metro.inkSecondary,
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
        const SizedBox(height: 8),
        if (isPaletteLoading)
          _buildLoadingState(context)
        else if (palette.isEmpty)
          _buildEmptyState(context)
        else
          CompanionTileGrid(
            children: palette
                .map((color) => _buildPaletteSwatch(context, color))
                .toList(),
          ),
      ],
    );
  }

  Widget _buildPaletteSwatch(
    BuildContext context,
    Color color,
  ) {
    final theme = Theme.of(context);
    final value = SettingsService.instance.formatColor(color);
    final inkOnColor = MetroColors.inkOn(color);

    return Tooltip(
      message: value,
      child: MetroTile(
        color: color,
        hoverBorderColor: inkOnColor,
        onTap: () => _copyColor(
          context,
          color,
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: inkOnColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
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
      color: metro.subtle,
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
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
      color: metro.subtle,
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
    final l10n = AppLocalizations.of(context);

    await Clipboard.setData(
      ClipboardData(text: value),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.commonValueCopied(value),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
