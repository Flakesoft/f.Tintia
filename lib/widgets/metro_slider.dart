import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

/// A Windows Phone style slider: a thin flat track with a square thumb.
/// With [trackGradient] set the whole track shows the gradient (used for
/// hue/saturation/value tracks); otherwise the filled portion uses
/// [activeColor] (or the accent).
class MetroSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final Gradient? trackGradient;
  final Color? activeColor;
  final Color? thumbColor;

  const MetroSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.trackGradient,
    this.activeColor,
    this.thumbColor,
  });

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);
    final fill = activeColor ?? metro.accent;
    final thumb = thumbColor ?? metro.accent;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        void update(Offset local) {
          onChanged((local.dx / width).clamp(0.0, 1.0));
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => update(details.localPosition),
          onHorizontalDragUpdate: (details) => update(details.localPosition),
          child: SizedBox(
            height: 44,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: trackGradient == null ? metro.divider : null,
                      gradient: trackGradient,
                    ),
                  ),
                ),
                if (trackGradient == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: value,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 4,
                        color: fill,
                      ),
                    ),
                  ),
                Positioned(
                  left: (value * width - 10).clamp(0.0, width - 20),
                  top: 12,
                  child: Container(
                    width: 20,
                    height: 20,
                    color: thumb,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
