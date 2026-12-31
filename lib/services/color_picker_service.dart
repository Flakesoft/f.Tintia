import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;

import '../models/color_format.dart';

class ColorPickerService {
  static Future<Color?> getPixelColor({
    required String imagePath,
    required int x,
    required int y,
  }) async {
    try {
      final bytes = await File(imagePath).readAsBytes();

      final image = img.decodeImage(bytes);

      if (image == null) {
        return null;
      }

      if (x < 0 || y < 0 || x >= image.width || y >= image.height) {
        return null;
      }

      final pixel = image.getPixel(x, y);

      return Color.fromARGB(
        pixel.a.toInt(),
        pixel.r.toInt(),
        pixel.g.toInt(),
        pixel.b.toInt(),
      );
    } catch (e) {
      debugPrint('Failed to read pixel color: $e');
      return null;
    }
  }

  /// A short list of common named colors (CSS basic/extended). Names
  /// are data, like format labels, so they stay in English.
  static const List<(String, Color)> _namedColors = [
    ('black', Color(0xFF000000)),
    ('white', Color(0xFFFFFFFF)),
    ('red', Color(0xFFFF0000)),
    ('lime', Color(0xFF00FF00)),
    ('green', Color(0xFF008000)),
    ('forest green', Color(0xFF228B22)),
    ('blue', Color(0xFF0000FF)),
    ('royal blue', Color(0xFF4169E1)),
    ('steel blue', Color(0xFF4682B4)),
    ('sky blue', Color(0xFF87CEEB)),
    ('navy', Color(0xFF000080)),
    ('yellow', Color(0xFFFFFF00)),
    ('gold', Color(0xFFFFD700)),
    ('orange', Color(0xFFFFA500)),
    ('coral', Color(0xFFFF7F50)),
    ('tomato', Color(0xFFFF6347)),
    ('salmon', Color(0xFFFA8072)),
    ('crimson', Color(0xFFDC143C)),
    ('hot pink', Color(0xFFFF69B4)),
    ('pink', Color(0xFFFFC0CB)),
    ('magenta', Color(0xFFFF00FF)),
    ('purple', Color(0xFF800080)),
    ('violet', Color(0xFFEE82EE)),
    ('orchid', Color(0xFFDA70D6)),
    ('plum', Color(0xFFDDA0DD)),
    ('lavender', Color(0xFFE6E6FA)),
    ('indigo', Color(0xFF4B0082)),
    ('cyan', Color(0xFF00FFFF)),
    ('turquoise', Color(0xFF40E0D0)),
    ('teal', Color(0xFF008080)),
    ('brown', Color(0xFFA52A2A)),
    ('chocolate', Color(0xFFD2691E)),
    ('peru', Color(0xFFCD853F)),
    ('tan', Color(0xFFD2B48C)),
    ('beige', Color(0xFFF5F5DC)),
    ('ivory', Color(0xFFFFFFF0)),
    ('khaki', Color(0xFFF0E68C)),
    ('olive', Color(0xFF808000)),
    ('maroon', Color(0xFF800000)),
    ('silver', Color(0xFFC0C0C0)),
    ('gray', Color(0xFF808080)),
    ('slate gray', Color(0xFF708090)),
  ];

  /// Nearest named color by weighted RGB distance (redmean).
  static String colorName(Color color) {
    final red = (color.r * 255).round();
    final green = (color.g * 255).round();
    final blue = (color.b * 255).round();

    var bestName = _namedColors.first.$1;
    var bestDistance = double.infinity;

    for (final (name, named) in _namedColors) {
      final nr = (named.r * 255).round();
      final ng = (named.g * 255).round();
      final nb = (named.b * 255).round();
      final meanRed = (red + nr) / 2;
      final dr = red - nr;
      final dg = green - ng;
      final db = blue - nb;
      final distance = (2 + meanRed / 256) * dr * dr +
          4 * dg * dg +
          (2 + (255 - meanRed) / 256) * db * db;

      if (distance < bestDistance) {
        bestDistance = distance;
        bestName = name;
      }
    }

    return bestName.isEmpty
        ? bestName
        : bestName[0].toUpperCase() + bestName.substring(1);
  }

  /// WCAG relative luminance (sRGB linearization, Rec. 709 weights).
  static double relativeLuminance(Color color) {
    double linearize(double channel) {
      return channel <= 0.03928
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * linearize(color.r) +
        0.7152 * linearize(color.g) +
        0.0722 * linearize(color.b);
  }

  /// WCAG contrast ratio between two colors (1..21).
  static double contrastRatio(Color a, Color b) {
    final lumA = relativeLuminance(a);
    final lumB = relativeLuminance(b);
    final lighter = lumA > lumB ? lumA : lumB;
    final darker = lumA > lumB ? lumB : lumA;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Short WCAG grade for a contrast ratio.
  static String contrastGrade(double ratio) {
    if (ratio >= 7) {
      return 'AAA';
    }
    if (ratio >= 4.5) {
      return 'AA';
    }
    if (ratio >= 3) {
      return 'AA large';
    }
    return 'fail';
  }

  static String getHex(Color color) {
    return ColorFormat.hex.format(color);
  }

  static String getRgb(Color color) {
    return ColorFormat.rgb.format(color);
  }

  static String getHsv(Color color) {
    return ColorFormat.hsv.format(color);
  }

  static String getHsl(Color color) {
    return ColorFormat.hsl.format(color);
  }
}
