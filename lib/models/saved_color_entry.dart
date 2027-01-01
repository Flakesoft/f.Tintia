import 'package:material_ui/material_ui.dart';

/// One saved color with its library metadata (folder, name, tags,
/// copy count, when it was saved).
///
/// Storage format is backward compatible: legacy entries are plain
/// `#RRGGBB` strings, which decode with empty metadata. New entries
/// append `|folder|name|tag1,tag2|copyCount|addedAtMs` fields.
class SavedColorEntry {
  final Color color;
  String folder;
  String name;
  List<String> tags;
  int copyCount;
  int addedAt;

  SavedColorEntry({
    required this.color,
    this.folder = '',
    this.name = '',
    List<String>? tags,
    this.copyCount = 0,
    this.addedAt = 0,
  }) : tags = tags ?? [];

  int get rgb => color.toARGB32() & 0x00FFFFFF;

  String get hex {
    final value = color.toARGB32().toRadixString(16).padLeft(8, '0');
    return '#${value.substring(2).toUpperCase()}';
  }

  static String _sanitize(String value) =>
      value.replaceAll('|', '/').replaceAll(',', ' ').trim();

  String encode() {
    final cleanTags =
        tags.map(_sanitize).where((tag) => tag.isNotEmpty).join(',');
    return '$hex|${_sanitize(folder)}|${_sanitize(name)}|$cleanTags|$copyCount|$addedAt';
  }

  static SavedColorEntry? decode(String raw) {
    final parts = raw.split('|');
    final color = _colorFromHex(parts.first);
    if (color == null) {
      return null;
    }

    String field(int index) => index < parts.length ? parts[index] : '';

    return SavedColorEntry(
      color: color,
      folder: field(1),
      name: field(2),
      tags: field(3).isEmpty
          ? const []
          : field(3).split(',').where((t) => t.isNotEmpty).toList(),
      copyCount: int.tryParse(field(4)) ?? 0,
      addedAt: int.tryParse(field(5)) ?? 0,
    );
  }

  static Color? _colorFromHex(String hex) {
    try {
      final normalized = hex.replaceFirst('#', '');
      if (normalized.length != 6) {
        return null;
      }
      return Color(int.parse('FF$normalized', radix: 16));
    } catch (_) {
      return null;
    }
  }
}
