import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
import '../services/settings_service.dart';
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
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    if (imageState == null) {
      return _buildEmptyState(
        context,
        icon: Icons.palette_outlined,
        message: l10n.paletteSelectImageHint,
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.paletteTitle,
                  style:
                      theme.textTheme.titleMedium,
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
              l10n.paletteSelectedColorTitle,
              style:
                  theme.textTheme.titleMedium,
            ),

            const SizedBox(height: 16),

            Card(
              elevation: 0,
              color:
                  colorScheme.surfaceContainerLow,
              child: Padding(
                padding:
                    const EdgeInsets.all(20),
                child: ColorInfoCard(
                  color:
                      imageState!.selectedColor!,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPalette(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (isPaletteLoading) {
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

    if (palette.isEmpty) {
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

    return Wrap(
      spacing: 8,
      runSpacing: 8,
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
    final colorScheme =
        Theme.of(context).colorScheme;
    final hex = ColorFormat.hex.format(color);

    return Tooltip(
      message: hex,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _copyColor(context, color),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant,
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

  Widget _buildSelectionHint(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.colorize_outlined,
            size: 40,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context)
                .paletteClickToPick,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(
              color: colorScheme.onSurfaceVariant,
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
    final colorScheme =
        theme.colorScheme;

    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color:
                  colorScheme.onSurfaceVariant,
            ),

            const SizedBox(
              height: 20,
            ),

            Text(
              message,
              textAlign:
                  TextAlign.center,
              style:
                  theme.textTheme.bodyLarge
                      ?.copyWith(
                color:
                    colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
