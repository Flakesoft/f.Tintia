import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

/// A flat, solid-color Metro tile.
///
/// The whole tile is the tap target. Like the Windows 8 Start screen, a
/// contrast-colored border appears on hover or press instead of a ripple.
class MetroTile extends StatefulWidget {
  final Color color;
  final VoidCallback? onTap;
  final Widget child;
  final Color? hoverBorderColor;

  const MetroTile({
    super.key,
    required this.color,
    required this.child,
    this.onTap,
    this.hoverBorderColor,
  });

  @override
  State<MetroTile> createState() => _MetroTileState();
}

class _MetroTileState extends State<MetroTile> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        widget.hoverBorderColor ?? MetroColors.inkOn(widget.color);
    final showBorder =
        (_hovered || _pressed) && widget.onTap != null;

    return Material(
      color: widget.color,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (hovering) {
          if (_hovered != hovering) {
            setState(() {
              _hovered = hovering;
            });
          }
        },
        onHighlightChanged: (pressed) {
          if (_pressed != pressed) {
            setState(() {
              _pressed = pressed;
            });
          }
        },
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (showBorder)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: borderColor,
                      width: 3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
