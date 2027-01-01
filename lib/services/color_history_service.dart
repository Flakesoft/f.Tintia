import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_color_entry.dart';

/// Saved-colors storage. Entries are stored as encoded
/// [SavedColorEntry] strings (legacy plain `#RRGGBB` entries decode
/// with empty metadata). The legacy color-only API is preserved for
/// existing callers.
class ColorHistoryService {
  static const String _storageKey = 'saved_colors';

  static Future<List<SavedColorEntry>> getSavedEntries() async {
    final preferences = await SharedPreferences.getInstance();
    final values = preferences.getStringList(_storageKey) ?? [];

    final entries = <SavedColorEntry>[];
    final seen = <int>{};

    for (final value in values) {
      final entry = SavedColorEntry.decode(value);
      if (entry != null && seen.add(entry.rgb)) {
        entries.add(entry);
      }
    }

    return entries;
  }

  static Future<void> saveEntries(List<SavedColorEntry> entries) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _storageKey,
      entries.map((entry) => entry.encode()).toList(),
    );
  }

  static Future<void> incrementCopyCount(Color color) async {
    final entries = await getSavedEntries();
    final rgb = color.toARGB32() & 0x00FFFFFF;

    for (final entry in entries) {
      if (entry.rgb == rgb) {
        entry.copyCount++;
        await saveEntries(entries);
        return;
      }
    }
  }

  static Future<List<Color>> getSavedColors() async {
    final entries = await getSavedEntries();
    return entries.map((entry) => entry.color).toList();
  }

  static Future<void> saveColor(Color color) async {
    await saveColors([color]);
  }

  static Future<int> saveColors(
    Iterable<Color> colors,
  ) async {
    final entries = await getSavedEntries();
    final known = entries.map((entry) => entry.rgb).toSet();
    final now = DateTime.now().millisecondsSinceEpoch;
    var added = 0;

    for (final color in colors) {
      final rgb = color.toARGB32() & 0x00FFFFFF;
      if (known.add(rgb)) {
        entries.add(SavedColorEntry(color: color, addedAt: now));
        added++;
      }
    }

    if (added > 0) {
      await saveEntries(entries);
    }

    return added;
  }

  static Future<void> removeColor(Color color) async {
    final entries = await getSavedEntries();
    final rgb = color.toARGB32() & 0x00FFFFFF;

    entries.removeWhere((entry) => entry.rgb == rgb);
    await saveEntries(entries);
  }

  static Future<void> clearColors() async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.remove(_storageKey);
  }

  static bool containsColor(
    List<Color> colors,
    Color color,
  ) {
    final targetRgb = color.toARGB32() & 0x00FFFFFF;

    return colors.any(
      (savedColor) => (savedColor.toARGB32() & 0x00FFFFFF) == targetRgb,
    );
  }
}
