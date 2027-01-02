import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

/// A Windows Phone feather entrance for one element: it turns in about
/// a hinge just left of itself, starting 40 ms after the previous
/// element (capped), over 350 ms. Forward entries start edge-on at
/// -80 degrees; backward entries start at +50 degrees, matching the
/// Windows Phone Toolkit TurnstileFeatherEffect.
class MetroFeather extends StatefulWidget {
  final int index;
  final bool forward;
  final Widget child;

  const MetroFeather({
    super.key,
    required this.index,
    required this.child,
    this.forward = true,
  });

  @override
  State<MetroFeather> createState() => _MetroFeatherState();
}

class _MetroFeatherState extends State<MetroFeather>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final int _delayMs;
  double? _originY;

  @override
  void initState() {
    super.initState();
    _delayMs = math.min(
      widget.index * MetroMotion.featherStagger.inMilliseconds,
      600,
    );
    _controller = AnimationController(
      vsync: this,
      duration: MetroMotion.featherDuration + Duration(milliseconds: _delayMs),
    )..forward();

    // Share the screen's vertical center as the vanishing point, like
    // the toolkit: measure this element's top once it is laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = context.findRenderObject() as RenderBox?;
      if (!mounted || box == null || !box.hasSize) {
        return;
      }
      final top = box.localToGlobal(Offset.zero).dy;
      final screenHeight = MediaQuery.of(context).size.height;
      setState(() {
        _originY = screenHeight / 2 - top;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (SettingsService.instance.reduceMotion) {
      return widget.child;
    }

    final totalMs = MetroMotion.featherDuration.inMilliseconds + _delayMs;
    final startDegrees = widget.forward ? -80.0 : 50.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final elapsedMs = _controller.value * totalMs;
            final progress = ((elapsedMs - _delayMs) /
                    MetroMotion.featherDuration.inMilliseconds)
                .clamp(0.0, 1.0);
            final eased = MetroMotion.turnstileInCurve.transform(progress);
            final angle = startDegrees * (1 - eased) * math.pi / 180;

            final matrix = Matrix4.identity()
              ..setEntry(3, 2, 1 / MetroMotion.perspective)
              ..rotateY(angle);

            return Transform(
              transform: matrix,
              origin: Offset(-0.2 * width, _originY ?? 0),
              child: child,
            );
          },
          child: widget.child,
        );
      },
    );
  }
}
