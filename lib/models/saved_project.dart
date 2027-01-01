import 'package:material_ui/material_ui.dart';

/// A named color project: a palette snapshot with a note and the
/// image it came from (path only used for its thumbnail).
///
/// Storage format: `name|note|imagePath|argb,argb,...` with `|`
/// sanitized out of free-text fields on save.
class SavedProject {
  final String name;
  final String note;
  final String imagePath;
  final List<Color> colors;

  const SavedProject({
    required this.name,
    this.note = '',
    this.imagePath = '',
    required this.colors,
  });

  static String _sanitize(String value) => value.replaceAll('|', '/').trim();

  String encode() =>
      '${_sanitize(name)}|${_sanitize(note)}|${_sanitize(imagePath)}|'
      '${colors.map((c) => c.toARGB32()).join(',')}';

  static SavedProject? decode(String raw) {
    final parts = raw.split('|');
    if (parts.length != 4) {
      return null;
    }

    final colors = <Color>[];
    for (final part in parts[3].split(',')) {
      final argb = int.tryParse(part);
      if (argb != null) {
        colors.add(Color(argb));
      }
    }

    return SavedProject(
      name: parts[0],
      note: parts[1],
      imagePath: parts[2],
      colors: colors,
    );
  }
}
