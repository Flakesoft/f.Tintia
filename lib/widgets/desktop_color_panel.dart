import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'color_info_card.dart';
import 'metro_tile.dart';

class DesktopColorPanel extends StatelessWidget {
  final ImageState? imageState;

  final List<Color> palette;

  final bool isPaletteLoading;

  final VoidCallback onOpenPalette;

  const DesktopColorPanel({
    super.key,
    required this.imageState,
    required this.palette,
    required this.isPaletteLoading,
    required this.onOpenPalette,
  });

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: metro.canvas,
        border: Border(
          left: BorderSide(color: metro.divider),
        ),
      ),
      child: imageState == null
          ? _buildEmptyState(
              context,
              icon: Icons.palette_outlined,
              message: l10n.paletteSelectImageHint,
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildSectionLabel(
                          context,
                          l10n.paletteTitle,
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
                  _buildPalette(context),
                  const SizedBox(height: 32),
                  if (imageState!.selectedColor == null)
                    _buildSelectionHint(context)
                  else ...[
                    _buildSectionLabel(
                      context,
                      l10n.paletteSelectedColorTitle,
                    ),
                    const SizedBox(height: 16),
                    ColorInfoCard(
                      color: imageState!.selectedColor!,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSectionLabel(
    BuildContext context,
    String text,
  ) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Text(
      text.toUpperCase(),
      style: theme.textTheme.labelMedium?.copyWith(
        color: metro.accent,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
      ),
    );
  }

  Widget _buildPalette(BuildContext context) {
    final metro = MetroColors.of(context);

    if (isPaletteLoading) {
      return Container(
        height: 88,
        color: metro.subtle,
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

    if (palette.isEmpty) {
      return Container(
        height: 88,
        padding: const EdgeInsets.all(12),
        color: metro.subtle,
        child: Center(
          child: Text(
            AppLocalizations.of(context).paletteNoDominantColors,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: metro.inkSecondary,
                ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 4;
        const spacing = 8.0;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: palette
              .map(
                (color) => SizedBox(
                  width: itemWidth,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _buildPaletteSwatch(context, color),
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
    final theme = Theme.of(context);
    final hex = ColorFormat.hex.format(color);
    final inkOnColor = MetroColors.inkOn(color);

    return Tooltip(
      message: hex,
      child: MetroTile(
        color: color,
        hoverBorderColor: inkOnColor,
        onTap: () => _copyColor(context, color),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Text(
              hex,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: theme.textTheme.labelSmall?.copyWith(
                color: inkOnColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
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

  Widget _buildSelectionHint(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      color: metro.accent,
      child: Column(
        children: [
          Icon(
            Icons.colorize_outlined,
            size: 36,
            color: metro.onAccent,
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).paletteClickToPick,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.onAccent,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required IconData icon,
    required String message,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              color: metro.accent,
              child: Icon(
                icon,
                size: 40,
                color: metro.onAccent,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: metro.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
