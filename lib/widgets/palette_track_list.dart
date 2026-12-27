import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_picker_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

/// An Xbox Music style playlist of the current image palette.
///
/// Each color is shown as an alternating row with its HEX, RGB and HSV values.
class PaletteTrackList extends StatelessWidget {
  final List<Color> palette;
  final bool isLoading;

  const PaletteTrackList({
    super.key,
    required this.palette,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    if (isLoading) {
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

    if (palette.isEmpty) {
      return Container(
        height: 88,
        padding: const EdgeInsets.all(12),
        color: metro.subtle,
        child: Center(
          child: Text(
            l10n.paletteNoDominantColors,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(
        palette.length,
        (index) {
          final color = palette[index];
          return _buildRow(
            context,
            color: color,
            alternate: index.isEven,
          );
        },
      ),
    );
  }

  Widget _buildRow(
    BuildContext context, {
    required Color color,
    required bool alternate,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final hex = ColorPickerService.getHex(color);
    final rgb = ColorPickerService.getRgb(color);
    final hsv = ColorPickerService.getHsv(color);

    return Material(
      color: alternate ? metro.rowAlt : metro.canvas,
      child: InkWell(
        onTap: () => _copyColor(context, color),
        hoverColor: metro.hover,
        highlightColor: metro.hover,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 15,
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(
                    color: metro.divider,
                    width: 1,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 5,
                child: Text(
                  hex,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w400,
                    color: metro.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Text(
                  rgb,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    color: metro.inkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Text(
                  hsv,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    color: metro.inkSecondary,
                  ),
                ),
              ),
            ],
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
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
