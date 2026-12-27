import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

/// A circular outlined action button, like the round controls on the Xbox
/// Music playlist screen.
class MetroCircleButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const MetroCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  @override
  State<MetroCircleButton> createState() => _MetroCircleButtonState();
}

class _MetroCircleButtonState extends State<MetroCircleButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);
    final enabled = widget.onTap != null;
    final foreground = enabled ? metro.ink : metro.inkSecondary;
    final filled = enabled && (_hovered || _pressed);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) {
          if (!_hovered && enabled) {
            setState(() {
              _hovered = true;
            });
          }
        },
        onExit: (_) {
          if (_hovered) {
            setState(() {
              _hovered = false;
            });
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: enabled
              ? (_) {
                  setState(() {
                    _pressed = true;
                  });
                }
              : null,
          onTapUp: enabled
              ? (_) {
                  setState(() {
                    _pressed = false;
                  });
                }
              : null,
          onTapCancel: enabled
              ? () {
                  setState(() {
                    _pressed = false;
                  });
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? foreground : Colors.transparent,
              border: Border.all(
                color: foreground,
                width: 2,
              ),
            ),
            child: Icon(
              widget.icon,
              size: 22,
              color: filled ? metro.canvas : foreground,
            ),
          ),
        ),
      ),
    );
  }
}
