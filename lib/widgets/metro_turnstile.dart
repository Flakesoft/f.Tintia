import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

/// A Windows Phone turnstile page switcher.
///
/// Navigation is sequential, out then in, like the phone frame: the
/// outgoing page rotates away over 128 ms (forward to -50 degrees,
/// backward to +80), then the incoming page rotates in over 300 ms
/// (forward from +80 degrees, backward from -50), about a hinge 40 px
/// left of the page with a 600 px perspective. A page in transition
/// takes no input. On first mount the page plays the entrance only,
/// like an app launch.
class MetroTurnstileSwitcher extends StatefulWidget {
  final int index;
  final Widget Function(int index) builder;

  const MetroTurnstileSwitcher({
    super.key,
    required this.index,
    required this.builder,
  });

  @override
  State<MetroTurnstileSwitcher> createState() => _MetroTurnstileSwitcherState();
}

class _MetroTurnstileSwitcherState extends State<MetroTurnstileSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  int _displayIndex = 0;
  int? _pendingIndex;
  bool _forward = true;
  bool _initial = true;

  static const int _outMs = 128;
  static const int _inMs = 300;
  static const int _totalMs = _outMs + _inMs;

  @override
  void initState() {
    super.initState();
    _displayIndex = widget.index;
    _pendingIndex = widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    )..addListener(_tick);

    if (SettingsService.instance.reduceMotion) {
      _pendingIndex = null;
      _initial = false;
    } else {
      _controller.forward();
    }
  }

  void _tick() {
    // At the 128 ms mark the outgoing page is gone: swap to the
    // incoming page, which then plays its entrance.
    if (_pendingIndex != null && _controller.value * _totalMs >= _outMs) {
      final pending = _pendingIndex!;
      _pendingIndex = null;
      _displayIndex = pending;
      _initial = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void didUpdateWidget(covariant MetroTurnstileSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (SettingsService.instance.reduceMotion) {
      _controller.stop();
      _displayIndex = widget.index;
      _pendingIndex = null;
      _initial = false;
      return;
    }

    final target = _pendingIndex ?? _displayIndex;
    if (widget.index == target) {
      return;
    }

    if (_controller.isAnimating) {
      // A newer navigation supersedes one still in flight: finish the
      // current swap instantly, then start the new turnstile from there.
      _controller.stop();
      _displayIndex = _pendingIndex ?? _displayIndex;
      _pendingIndex = null;
      _initial = false;
    }

    _forward = widget.index > _displayIndex;
    _pendingIndex = widget.index;
    _initial = false;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _angleDegrees(double elapsedMs) {
    final outPhase = _pendingIndex != null && !_initial && elapsedMs < _outMs;
    if (outPhase) {
      final p = MetroMotion.turnstileOutCurve
          .transform((elapsedMs / _outMs).clamp(0.0, 1.0));
      final end = _forward ? -50.0 : 80.0;
      return end * p;
    }
    final p = MetroMotion.turnstileInCurve.transform(
      ((elapsedMs - _outMs) / _inMs).clamp(0.0, 1.0),
    );
    final start = _forward ? 80.0 : -50.0;
    return start * (1 - p);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // At rest there is no transform wrapper at all: the page sits
        // in the tree exactly as if no switcher were present.
        if (!_controller.isAnimating && _pendingIndex == null) {
          return widget.builder(_displayIndex);
        }

        final elapsedMs = _controller.value * _totalMs;
        final outPhase =
            _pendingIndex != null && !_initial && elapsedMs < _outMs;
        final shownIndex =
            outPhase ? _displayIndex : (_pendingIndex ?? _displayIndex);
        final angle = _angleDegrees(elapsedMs) * math.pi / 180;

        return IgnorePointer(
          ignoring: _controller.isAnimating,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final matrix = Matrix4.identity()
                ..setEntry(3, 2, 1 / MetroMotion.perspective)
                ..rotateY(angle);
              return Transform(
                transform: matrix,
                origin: Offset(
                  -MetroMotion.hingeOffset,
                  constraints.maxHeight / 2,
                ),
                child: widget.builder(shownIndex),
              );
            },
          ),
        );
      },
    );
  }
}
