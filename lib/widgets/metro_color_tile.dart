import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';
import 'metro_feather.dart';
import 'metro_tile.dart';

/// A uniform square color tile with its value printed in the bottom-left
/// corner, Start-screen style. Used for every color collection in the
/// app: home palette, full palette and saved colors share this one tile.
class MetroColorTile extends StatelessWidget {
  final Color color;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final IconData? secondaryActionIcon;
  final String? secondaryActionTooltip;
  final VoidCallback? onSecondaryAction;
  final IconData? actionIcon;
  final String? actionTooltip;
  final VoidCallback? onAction;

  const MetroColorTile({
    super.key,
    required this.color,
    required this.label,
    this.onTap,
    this.onLongPress,
    this.secondaryActionIcon,
    this.secondaryActionTooltip,
    this.onSecondaryAction,
    this.actionIcon,
    this.actionTooltip,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inkOnColor = MetroColors.inkOn(color);

    return Tooltip(
      message: label,
      child: MetroTile(
        color: color,
        hoverBorderColor: inkOnColor,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 8,
              right: actionIcon != null ? 36 : 8,
              bottom: 8,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: inkOnColor,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            if (secondaryActionIcon != null)
              Positioned(
                top: 2,
                left: 2,
                child: IconButton(
                  tooltip: secondaryActionTooltip,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  style: IconButton.styleFrom(
                    foregroundColor: inkOnColor,
                    overlayColor: inkOnColor.withValues(alpha: 0.18),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onSecondaryAction,
                  icon: Icon(
                    secondaryActionIcon,
                    size: 16,
                    color: inkOnColor,
                  ),
                ),
              ),
            if (actionIcon != null)
              Positioned(
                top: 2,
                right: 2,
                child: IconButton(
                  tooltip: actionTooltip,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  style: IconButton.styleFrom(
                    foregroundColor: inkOnColor,
                    overlayColor: inkOnColor.withValues(alpha: 0.18),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onAction,
                  icon: Icon(actionIcon, size: 18, color: inkOnColor),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A uniform grid of square tiles with the standard Metro tile gap.
/// Every tile gets the same size; there is no oversized hero tile.
///
/// With [feather] set, tiles turn in one after another (Windows Phone
/// feather entrance) when the grid first appears.
class MetroTileGrid extends StatelessWidget {
  final List<Widget> children;
  final bool feather;

  const MetroTileGrid({
    super.key,
    required this.children,
    this.feather = false,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (!width.isFinite || width <= 0) {
          return const SizedBox.shrink();
        }

        final columns = width >= 620
            ? 6
            : width >= 420
                ? 4
                : 3;

        const gap = MetroLayout.tileGap;
        final cell = (width - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < children.length; i++)
              SizedBox(
                width: cell,
                height: cell,
                child: feather
                    ? MetroFeather(index: i, child: children[i])
                    : children[i],
              ),
          ],
        );
      },
    );
  }
}
