import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

/// The Windows 8 indeterminate progress indicator: a short row of dots
/// that swell and fade in sequence. Used for every loading state instead
/// of a Material spinner.
class MetroDotsProgress extends StatefulWidget {
  final Color? color;

  const MetroDotsProgress({
    super.key,
    this.color,
  });

  @override
  State<MetroDotsProgress> createState() =>
      _MetroDotsProgressState();
}

class _MetroDotsProgressState extends State<MetroDotsProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);
    final color = widget.color ?? metro.accent;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _dot(color, t, i),
            ],
          ],
        );
      },
    );
  }

  Widget _dot(Color color, double t, int index) {
    final wave = (math.sin(t * 2 * math.pi - index * 0.7) + 1) / 2;
    final size = 5.0 + wave * 4.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.25 + wave * 0.75),
      ),
    );
  }
}
