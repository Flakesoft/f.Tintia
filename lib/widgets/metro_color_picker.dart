import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../theme/metro_theme.dart';
import 'metro_dialog.dart';
import 'metro_slider.dart';

/// A Windows Phone style color picker dialog: big preview swatch,
/// hue/saturation/value square sliders with live gradient tracks, and
/// quick swatches for the colors already in play.
class MetroColorPickerDialog extends StatefulWidget {
  final String title;
  final Color initialColor;
  final List<Color> quickColors;

  const MetroColorPickerDialog({
    super.key,
    required this.title,
    required this.initialColor,
    this.quickColors = const [],
  });

  static Future<Color?> show(
    BuildContext context, {
    required String title,
    required Color initialColor,
    List<Color> quickColors = const [],
  }) {
    return showMetroDialog<Color>(
      context: context,
      builder: (context) => MetroColorPickerDialog(
        title: title,
        initialColor: initialColor,
        quickColors: quickColors,
      ),
    );
  }

  @override
  State<MetroColorPickerDialog> createState() => _MetroColorPickerDialogState();
}

class _MetroColorPickerDialogState extends State<MetroColorPickerDialog> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
  }

  Color get _color => _hsv.toColor();

  LinearGradient _hueGradient() {
    return LinearGradient(
      colors: const [
        HSVColor.fromAHSV(1, 0, 1, 1),
        HSVColor.fromAHSV(1, 60, 1, 1),
        HSVColor.fromAHSV(1, 120, 1, 1),
        HSVColor.fromAHSV(1, 180, 1, 1),
        HSVColor.fromAHSV(1, 240, 1, 1),
        HSVColor.fromAHSV(1, 300, 1, 1),
        HSVColor.fromAHSV(1, 360, 1, 1),
      ].map((hsv) => hsv.toColor()).toList(),
    );
  }

  LinearGradient _saturationGradient() {
    return LinearGradient(
      colors: [
        HSVColor.fromAHSV(1, _hsv.hue, 0, _hsv.value).toColor(),
        HSVColor.fromAHSV(1, _hsv.hue, 1, _hsv.value).toColor(),
      ],
    );
  }

  LinearGradient _valueGradient() {
    return LinearGradient(
      colors: [
        Colors.black,
        HSVColor.fromAHSV(1, _hsv.hue, _hsv.saturation, 1).toColor(),
      ],
    );
  }

  Widget _buildSliderRow(String label, Widget slider) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: metro.inkSecondary,
            letterSpacing: 0.8,
          ),
        ),
        slider,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final color = _color;
    final inkOnColor = MetroColors.inkOn(color);

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 64,
                padding: const EdgeInsets.all(10),
                alignment: Alignment.bottomLeft,
                color: color,
                child: Text(
                  ColorFormat.hex.format(color),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: inkOnColor,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildSliderRow(
                l10n.pickerHue.toUpperCase(),
                MetroSlider(
                  value: _hsv.hue / 360,
                  trackGradient: _hueGradient(),
                  onChanged: (value) {
                    setState(() {
                      _hsv = _hsv.withHue(value * 360);
                    });
                  },
                ),
              ),
              _buildSliderRow(
                l10n.pickerSaturation.toUpperCase(),
                MetroSlider(
                  value: _hsv.saturation,
                  trackGradient: _saturationGradient(),
                  onChanged: (value) {
                    setState(() {
                      _hsv = _hsv.withSaturation(value);
                    });
                  },
                ),
              ),
              _buildSliderRow(
                l10n.pickerValue.toUpperCase(),
                MetroSlider(
                  value: _hsv.value,
                  trackGradient: _valueGradient(),
                  onChanged: (value) {
                    setState(() {
                      _hsv = _hsv.withValue(value);
                    });
                  },
                ),
              ),
              if (widget.quickColors.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: MetroLayout.tileGap,
                  runSpacing: MetroLayout.tileGap,
                  children: [
                    for (final quick in widget.quickColors)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _hsv = HSVColor.fromColor(quick);
                          });
                        },
                        child: Container(
                          width: 28,
                          height: 28,
                          color: quick,
                          child: quick.toARGB32() == color.toARGB32()
                              ? Icon(
                                  Icons.check,
                                  size: 16,
                                  color: MetroColors.inkOn(quick),
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 4),
              Text(
                ColorFormat.hex.format(color),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: metro.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(color),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
