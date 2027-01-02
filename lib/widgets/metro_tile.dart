import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/services.dart';

import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'metro_page_scaffold.dart';

/// A flat, solid-color Metro tile, like a Windows 8 Start screen tile.
///
/// The whole tile is the tap target. Pressing applies the Windows Phone
/// tilt effect: the tile leans toward the touch point (up to about
/// 0.3 rad) about the finger itself and sinks slightly, instead of
/// showing a ripple. On hover a contrast-colored border appears.
class MetroTile extends StatefulWidget {
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget child;
  final Color? hoverBorderColor;

  const MetroTile({
    super.key,
    required this.color,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.hoverBorderColor,
  });

  @override
  State<MetroTile> createState() => _MetroTileState();
}

class _MetroTileState extends State<MetroTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tiltController;

  bool _hovered = false;
  bool _pressed = false;
  Offset? _tiltOrigin;
  Size? _tileSize;

  @override
  void initState() {
    super.initState();
    _tiltController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  void dispose() {
    _tiltController.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    // Desktop right-click mirrors long-press (and must not also toggle
    // the scaffold app bars or start a tilt).
    if (event.kind == ui.PointerDeviceKind.mouse &&
        event.buttons & kSecondaryMouseButton != 0) {
      if (widget.onLongPress != null) {
        MetroSecondaryTapSuppressor.suppressNext = true;
        widget.onLongPress!.call();
      }
      return;
    }

    if (widget.onTap == null && widget.onLongPress == null) {
      return;
    }

    if (SettingsService.instance.haptics) {
      HapticFeedback.selectionClick();
    }

    final box = context.findRenderObject() as RenderBox?;
    setState(() {
      _pressed = true;
      _tiltOrigin = event.localPosition;
      _tileSize = box?.size;
    });
    _tiltController.animateTo(
      1,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
    );
  }

  void _onPointerReleased() {
    if (widget.onTap == null && widget.onLongPress == null) {
      return;
    }

    setState(() {
      _pressed = false;
    });
    _tiltController.animateTo(
      0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor =
        widget.hoverBorderColor ?? MetroColors.inkOn(widget.color);
    final showBorder = (_hovered || _pressed) &&
        (widget.onTap != null || widget.onLongPress != null);

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerUp: (_) => _onPointerReleased(),
      onPointerCancel: (_) => _onPointerReleased(),
      child: AnimatedBuilder(
        animation: _tiltController,
        builder: (context, child) {
          final t = _tiltController.value;
          final origin = _tiltOrigin ?? Offset.zero;
          final size = _tileSize;

          var angleX = 0.0;
          var angleY = 0.0;
          if (size != null && size.width > 0 && size.height > 0 && t > 0) {
            final relativeX = (origin.dx / size.width).clamp(0.0, 1.0);
            final relativeY = (origin.dy / size.height).clamp(0.0, 1.0);
            // Lean toward the finger: at most 0.3 rad across the tile.
            angleY = -(relativeX - 0.5) * 0.3 * t;
            angleX = (relativeY - 0.5) * 0.3 * t;
          }

          final sink = 1 - 0.03 * t;
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 1 / MetroMotion.perspective)
            ..rotateX(angleX)
            ..rotateY(angleY);
          matrix.multiply(Matrix4.diagonal3Values(sink, sink, 1));

          return Transform(
            transform: matrix,
            origin: origin,
            child: child,
          );
        },
        child: Material(
          color: widget.color,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onHover: (hovering) {
              if (_hovered != hovering) {
                setState(() {
                  _hovered = hovering;
                });
              }
            },
            onHighlightChanged: (pressed) {
              if (!pressed && _pressed) {
                setState(() {
                  _pressed = false;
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
        ),
      ),
    );
  }
}
