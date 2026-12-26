import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'color_info_card.dart';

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
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: metro.subtle,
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
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: Column(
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
                  const SizedBox(height: 12),
                  _buildPalette(context),
                  const SizedBox(height: 32),
                  if (imageState!.selectedColor == null)
                    _buildSelectionHint(context)
                  else ...[
                    Text(
                      l10n.paletteSelectedColorTitle.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: metro.inkSecondary,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: metro.canvas,
                        border: Border.all(color: metro.divider),
                      ),
                      child: ColorInfoCard(
                        color: imageState!.selectedColor!,
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildPalette(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    if (isPaletteLoading) {
      return Container(
        height: 96,
        decoration: BoxDecoration(
          color: metro.canvas,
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

    if (palette.isEmpty) {
      return Container(
        height: 96,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: metro.canvas,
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

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: palette
          .map(
            (color) => _buildPaletteSwatch(
              context,
              color,
            ),
          )
          .toList(),
    );
  }

  Widget _buildPaletteSwatch(
    BuildContext context,
    Color color,
  ) {
    final metro = MetroColors.of(context);
    final hex = ColorFormat.hex.format(color);
    final inkOnColor = MetroColors.inkOn(color);

    return Tooltip(
      message: hex,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: metro.divider),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            hoverColor: inkOnColor.withValues(alpha: 0.12),
            highlightColor: inkOnColor.withValues(alpha: 0.18),
            splashFactory: NoSplash.splashFactory,
            onTap: () => _copyColor(context, color),
            child: const SizedBox(
              width: 40,
              height: 40,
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
      decoration: BoxDecoration(
        color: metro.canvas,
        border: Border.all(color: metro.divider),
      ),
      child: Column(
        children: [
          Icon(
            Icons.colorize_outlined,
            size: 34,
            color: metro.inkSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).paletteClickToPick,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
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
            Icon(
              icon,
              size: 44,
              color: metro.inkSecondary,
            ),
            const SizedBox(height: 16),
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
