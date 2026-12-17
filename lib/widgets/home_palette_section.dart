import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';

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
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.paletteTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (palette.isNotEmpty)
              TextButton(
                onPressed: onOpenPalette,
                child: Text(l10n.commonViewAll),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (isPaletteLoading)
          _buildLoadingState(context)
        else if (palette.isEmpty)
          _buildEmptyState(context)
        else
          _buildPalette(context, colorScheme),
      ],
    );
  }

  Widget _buildPalette(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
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

        const spacing = 10.0;
        final itemWidth =
            (width - spacing * (columns - 1)) /
                columns;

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
                    colorScheme,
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
    ColorScheme colorScheme,
  ) {
    final value =
        SettingsService.instance.formatColor(color);

    return Tooltip(
      message: value,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _copyColor(
                context,
                color,
              ),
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
    final colorScheme =
        Theme.of(context).colorScheme;

    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      height: 100,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Center(
        child: Text(
          AppLocalizations.of(context)
              .paletteNoDominantColors,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium
              ?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Future<void> _copyColor(
    BuildContext context,
    Color color,
  ) async {
    final value =
        SettingsService.instance.formatColor(color);

    await Clipboard.setData(
      ClipboardData(text: value),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)
              .commonValueCopied(value),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
