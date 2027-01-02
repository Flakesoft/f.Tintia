import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/saved_color_entry.dart';
import '../models/saved_project.dart';
import '../services/color_history_service.dart';
import '../services/color_picker_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_color_tile.dart';
import '../widgets/metro_dialog.dart';
import '../widgets/metro_empty_state.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_progress.dart';

enum _SavedSort { newest, oldest, hue, luminance, mostUsed }

/// The Saved tab: collections of saved colors (folders, tags,
/// sorting, counters), saved mixer/gradient recipes, and projects.
class ColorHistoryScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final List<Color> currentPalette;
  final String? currentImagePath;
  final List<SavedProject> projects;
  final ValueChanged<(List<Color>, double)> onApplyMixerRecipe;
  final ValueChanged<(List<(Color, double)>, double)> onApplyGradientRecipe;
  final ValueChanged<SavedProject> onApplyProject;
  final void Function(String name, String note) onSaveProject;
  final ValueChanged<SavedProject> onDeleteProject;

  const ColorHistoryScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    required this.currentPalette,
    required this.currentImagePath,
    required this.projects,
    required this.onApplyMixerRecipe,
    required this.onApplyGradientRecipe,
    required this.onApplyProject,
    required this.onSaveProject,
    required this.onDeleteProject,
  });

  @override
  State<ColorHistoryScreen> createState() => _ColorHistoryScreenState();
}

class _ColorHistoryScreenState extends State<ColorHistoryScreen> {
  List<SavedColorEntry> _entries = [];
  bool _isLoading = true;
  String _query = '';
  String? _folderFilter;
  _SavedSort _sort = _SavedSort.newest;
  int _section = 0;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final entries = await ColorHistoryService.getSavedEntries();

    if (!mounted) {
      return;
    }

    setState(() {
      _entries = entries.reversed.toList();
      _isLoading = false;
    });
  }

  List<String> get _allFolders {
    final result = <String>[];

    for (final folder in SettingsService.instance.savedFolders) {
      if (!result.contains(folder)) {
        result.add(folder);
      }
    }
    for (final entry in _entries) {
      if (entry.folder.isNotEmpty && !result.contains(entry.folder)) {
        result.add(entry.folder);
      }
    }

    return result;
  }

  List<SavedColorEntry> get _visibleEntries {
    var list = _entries;

    if (_folderFilter != null) {
      list = list.where((entry) => entry.folder == _folderFilter).toList();
    }

    final query = _query.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list
          .where(
            (entry) =>
                SettingsService.instance
                    .formatColor(entry.color)
                    .toLowerCase()
                    .contains(query) ||
                entry.name.toLowerCase().contains(query) ||
                entry.tags.any((tag) => tag.toLowerCase().contains(query)),
          )
          .toList();
    }

    list = [...list];
    switch (_sort) {
      case _SavedSort.newest:
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      case _SavedSort.oldest:
        list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
      case _SavedSort.hue:
        list.sort(
          (a, b) => HSVColor.fromColor(
            a.color,
          ).hue.compareTo(HSVColor.fromColor(b.color).hue),
        );
      case _SavedSort.luminance:
        list.sort(
          (a, b) => ColorPickerService.relativeLuminance(
            b.color,
          ).compareTo(ColorPickerService.relativeLuminance(a.color)),
        );
      case _SavedSort.mostUsed:
        list.sort((a, b) => b.copyCount.compareTo(a.copyCount));
    }

    return list;
  }

  Future<void> _persistEntries() async {
    await ColorHistoryService.saveEntries(_entries.reversed.toList());
  }

  Future<void> _copyEntry(SavedColorEntry entry, {bool hexOnly = false}) async {
    final l10n = AppLocalizations.of(context);
    final value = hexOnly
        ? ColorFormat.hex.format(entry.color)
        : SettingsService.instance.formatColor(entry.color);

    await Clipboard.setData(ClipboardData(text: value));
    await ColorHistoryService.incrementCopyCount(entry.color);

    if (!mounted) {
      return;
    }

    setState(() {
      entry.copyCount++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _removeEntry(
    SavedColorEntry entry, {
    bool skipConfirm = false,
  }) async {
    final l10n = AppLocalizations.of(context);

    if (!skipConfirm) {
      final confirmed = await confirmDelete(
        context,
        title: ColorFormat.hex.format(entry.color),
      );
      if (!confirmed || !mounted) {
        return;
      }
    }

    await ColorHistoryService.removeColor(entry.color);

    if (!mounted) {
      return;
    }

    setState(() {
      _entries.removeWhere((candidate) => candidate.rgb == entry.rgb);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.historyRemoved),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _clearHistory() async {
    if (_entries.isEmpty) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    final bool? shouldClear;
    if (!SettingsService.instance.askBeforeDelete) {
      shouldClear = true;
    } else {
      shouldClear = await showMetroDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text(l10n.historyClearTitle),
            content: Text(l10n.historyClearMessage),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.commonClear),
              ),
            ],
          );
        },
      );
    }

    if (shouldClear != true) {
      return;
    }

    // Snapshot in storage order (oldest first) so undo restores the
    // exact list, order included.
    final snapshot = _entries.reversed.toList();

    await ColorHistoryService.clearColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _entries = [];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.historyCleared),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: l10n.commonUndo,
          onPressed: () async {
            await ColorHistoryService.saveEntries(snapshot);
            await _loadEntries();
          },
        ),
      ),
    );
  }

  Future<void> _showEditSheet(SavedColorEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController(text: entry.name);
    final tagsController = TextEditingController(
      text: entry.tags.join(', '),
    );
    var folder = entry.folder;

    await showMetroDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final metro = MetroColors.of(dialogContext);

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(ColorFormat.hex.format(entry.color)),
              content: SizedBox(
                width: 340,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 64, color: entry.color),
                      const SizedBox(height: 16),
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          hintText: ColorFormat.hex.format(entry.color),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: tagsController,
                        decoration: const InputDecoration(
                          hintText: 'warm, brand',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: MetroLayout.tileGap,
                        runSpacing: MetroLayout.tileGap,
                        children: [
                          for (final name in ['', ..._allFolders])
                            GestureDetector(
                              onTap: () {
                                setDialogState(() {
                                  folder = name;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: folder == name
                                      ? metro.accent
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: folder == name
                                        ? metro.accent
                                        : metro.divider,
                                  ),
                                ),
                                child: Text(
                                  name.isEmpty ? '—' : name,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: folder == name
                                        ? metro.onAccent
                                        : metro.ink,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '×${entry.copyCount}'
                        '${entry.addedAt > 0 ? _dateLabel(entry.addedAt) : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: metro.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    final confirmed = await confirmDelete(
                      dialogContext,
                      title: ColorFormat.hex.format(entry.color),
                    );
                    if (!confirmed || !dialogContext.mounted) {
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    _removeEntry(entry, skipConfirm: true);
                  },
                  child: Text(l10n.commonRemoveColor),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    _copyEntry(entry, hexOnly: true);
                  },
                  child: const Text('HEX'),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: () async {
                    entry.name = nameController.text.trim();
                    entry.folder = folder;
                    entry.tags = tagsController.text
                        .split(',')
                        .map((tag) => tag.trim())
                        .where((tag) => tag.isNotEmpty)
                        .toList();
                    await _persistEntries();
                    if (!mounted) {
                      return;
                    }
                    setState(() {});
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: Text(l10n.commonSaveColor),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    tagsController.dispose();
  }

  String _dateLabel(int epochMs) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochMs);
    return ' · ${date.day}.${date.month}.${date.year}';
  }

  double _redmeanDistance(Color a, Color b) {
    final ar = (a.r * 255).round();
    final ag = (a.g * 255).round();
    final ab = (a.b * 255).round();
    final br = (b.r * 255).round();
    final bg = (b.g * 255).round();
    final bb = (b.b * 255).round();
    final meanRed = (ar + br) / 2;
    final dr = ar - br;
    final dg = ag - bg;
    final db = ab - bb;
    final value = (2 + meanRed / 256) * dr * dr +
        4 * dg * dg +
        (2 + (255 - meanRed) / 256) * db * db;
    return _sqrt(value);
  }

  double _sqrt(double value) {
    var guess = value / 2;
    if (guess == 0) {
      return 0;
    }
    for (var i = 0; i < 24; i++) {
      guess = (guess + value / guess) / 2;
    }
    return guess;
  }

  Future<void> _findDuplicates() async {
    final l10n = AppLocalizations.of(context);
    final pairs = <(SavedColorEntry older, SavedColorEntry newer)>[];

    for (var i = 0; i < _entries.length; i++) {
      for (var j = i + 1; j < _entries.length; j++) {
        final a = _entries[i];
        final b = _entries[j];
        if (_redmeanDistance(a.color, b.color) < 20) {
          final olderIsA =
              a.addedAt != b.addedAt ? a.addedAt < b.addedAt : i > j;
          pairs.add(olderIsA ? (a, b) : (b, a));
        }
      }
    }

    if (!mounted) {
      return;
    }

    if (pairs.isEmpty) {
      await showMetroDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.savedNearDuplicates),
          content: Text(l10n.savedNoDuplicates),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showMetroDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          title: Text(l10n.savedNearDuplicates),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final pair in pairs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            color: pair.$1.color,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            ColorFormat.hex.format(pair.$1.color),
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 16),
                          const SizedBox(width: 8),
                          Container(
                            width: 28,
                            height: 28,
                            color: pair.$2.color,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            ColorFormat.hex.format(pair.$2.color),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.commonClear),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final olderRgb = pairs.map((pair) => pair.$1.rgb).toSet();
    setState(() {
      _entries.removeWhere((entry) => olderRgb.contains(entry.rgb));
    });
    await _persistEntries();
    await _loadEntries();
  }

  Future<void> _importColors() async {
    final l10n = AppLocalizations.of(context);

    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'text', extensions: ['gpl', 'css', 'txt']),
        ],
      );
      if (file == null || !mounted) {
        return;
      }

      final text = await file.readAsString();
      final colors = RegExp(r'#([0-9A-Fa-f]{6})')
          .allMatches(text)
          .map((match) => Color(int.parse('FF${match.group(1)}', radix: 16)))
          .toList();

      final added = await ColorHistoryService.saveColors(colors);
      await _loadEntries();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added == 0
                ? l10n.historyNoColors
                : l10n.historyCountMany(_entries.length),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _backupLibrary() async {
    try {
      final data = {
        'saved': _entries.reversed.map((e) => e.encode()).toList(),
        'mixer_recipes': SettingsService.instance.mixerRecipes,
        'gradient_recipes': SettingsService.instance.gradientRecipes,
      };

      final location = await getSaveLocation(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
        suggestedName: 'f-tintia-backup.json',
      );
      if (location == null || !mounted) {
        return;
      }

      await File(location.path).writeAsString(jsonEncode(data));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _restoreLibrary() async {
    final l10n = AppLocalizations.of(context);

    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (file == null || !mounted) {
        return;
      }

      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('invalid backup');
      }

      final savedRaw = decoded['saved'];
      if (savedRaw is List) {
        final entries = savedRaw
            .whereType<String>()
            .map(SavedColorEntry.decode)
            .whereType<SavedColorEntry>()
            .toList();
        await ColorHistoryService.saveEntries(entries);
      }

      final mixerRaw = decoded['mixer_recipes'];
      if (mixerRaw is List) {
        await SettingsService.instance.setMixerRecipes(
          mixerRaw.whereType<String>().toList(),
        );
      }

      final gradientRaw = decoded['gradient_recipes'];
      if (gradientRaw is List) {
        await SettingsService.instance.setGradientRecipes(
          gradientRaw.whereType<String>().toList(),
        );
      }

      await _loadEntries();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.savedRestored),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _createFolder() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();

    final name = await showMetroDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.savedSectionColors),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(l10n.commonSaveColor),
          ),
        ],
      ),
    );
    controller.dispose();

    if (name == null || name.isEmpty || !mounted) {
      return;
    }

    final clean = name.replaceAll('|', '/').trim();
    if (clean.isEmpty ||
        SettingsService.instance.savedFolders.contains(clean)) {
      return;
    }

    await SettingsService.instance.setSavedFolders([
      ...SettingsService.instance.savedFolders,
      clean,
    ]);

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _deleteFolder(String folder) async {
    if (folder.isEmpty) {
      return;
    }

    final confirmed = await confirmDelete(context, title: folder);
    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      for (final entry in _entries) {
        if (entry.folder == folder) {
          entry.folder = '';
        }
      }
      if (_folderFilter == folder) {
        _folderFilter = null;
      }
    });

    await _persistEntries();
    await SettingsService.instance.setSavedFolders(
      SettingsService.instance.savedFolders
          .where((name) => name != folder)
          .toList(),
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).deletedMessage)),
    );
  }

  Widget _buildFolderChip(String? folder, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final selected = _folderFilter == folder;

    return GestureDetector(
      onTap: () {
        setState(() {
          _folderFilter = folder;
        });
      },
      onLongPress:
          folder == null || folder.isEmpty ? null : () => _deleteFolder(folder),
      onSecondaryTapDown: folder == null || folder.isEmpty
          ? null
          : (_) {
              MetroSecondaryTapSuppressor.suppressNext = true;
              _deleteFolder(folder);
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? metro.accent : Colors.transparent,
          border: Border.all(
            color: selected ? metro.accent : metro.divider,
          ),
        ),
        child: Text(
          folder ?? l10n.navSavedColors,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: selected ? metro.onAccent : metro.ink,
          ),
        ),
      ),
    );
  }

  String _sortLabel(_SavedSort mode, AppLocalizations l10n) {
    switch (mode) {
      case _SavedSort.newest:
        return l10n.savedSortNewest;
      case _SavedSort.oldest:
        return l10n.savedSortOldest;
      case _SavedSort.hue:
        return l10n.paletteSortHue;
      case _SavedSort.luminance:
        return l10n.paletteSortLuminance;
      case _SavedSort.mostUsed:
        return l10n.savedSortMostUsed;
    }
  }

  Widget _buildColorsSection() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final visible = _visibleEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: MetroLayout.tileGap,
          runSpacing: MetroLayout.tileGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildFolderChip(null, l10n),
            for (final folder in _allFolders) _buildFolderChip(folder, l10n),
            GestureDetector(
              onTap: _createFolder,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  border: Border.all(color: metro.divider),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.add, size: 20, color: metro.inkSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _query = value;
            });
          },
          decoration: InputDecoration(
            hintText: l10n.historySearchHint,
            prefixIcon: const Icon(Icons.search, size: 20),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mode in _SavedSort.values)
              if (mode == _sort)
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _sort = mode;
                    });
                  },
                  child: Text(_sortLabel(mode, l10n)),
                )
              else
                OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _sort = mode;
                    });
                  },
                  child: Text(_sortLabel(mode, l10n)),
                ),
            OutlinedButton.icon(
              onPressed: _entries.isEmpty ? null : _findDuplicates,
              icon: const Icon(Icons.find_replace_outlined, size: 18),
              label: Text(l10n.savedNearDuplicates),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (visible.isEmpty)
          Text(
            l10n.historyNoColors,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          )
        else
          MetroTileGrid(
            children: visible.map((entry) {
              return MetroColorTile(
                color: entry.color,
                label: _entryLabel(entry),
                onTap: () => _copyEntry(entry),
                onLongPress: () => _showEditSheet(entry),
                actionIcon: Icons.close,
                actionTooltip: l10n.commonRemoveColor,
                onAction: () => _removeEntry(entry),
              );
            }).toList(),
          ),
      ],
    );
  }

  String _entryLabel(SavedColorEntry entry) {
    final base = SettingsService.instance.formatColor(entry.color);
    if (entry.name.isNotEmpty) {
      return '${entry.name} · $base';
    }
    return base;
  }

  (List<Color>, double)? _parseMixerRecipe(String raw) {
    final halves = raw.split(';');
    if (halves.length != 2) {
      return null;
    }
    final colors = <Color>[];
    for (final part in halves[0].split(',')) {
      final argb = int.tryParse(part);
      if (argb != null) {
        colors.add(Color(argb));
      }
    }
    final amount = double.tryParse(halves[1]);
    if (colors.length < 2 || amount == null) {
      return null;
    }
    return (colors, amount.clamp(0.0, 1.0));
  }

  (List<(Color, double)>, double)? _parseGradientRecipe(String raw) {
    final halves = raw.split(';');
    if (halves.length != 2) {
      return null;
    }
    final angle = double.tryParse(halves[0]);
    if (angle == null) {
      return null;
    }
    final stops = <(Color, double)>[];
    for (final part in halves[1].split(',')) {
      final pieces = part.split('@');
      if (pieces.length != 2) {
        continue;
      }
      final argb = int.tryParse(pieces[0]);
      final pos = double.tryParse(pieces[1]);
      if (argb != null && pos != null) {
        stops.add((Color(argb), pos.clamp(0.0, 1.0)));
      }
    }
    if (stops.length < 2) {
      return null;
    }
    return (stops, angle);
  }

  Widget _buildRecipeTile({
    required List<Color> colors,
    List<double>? positions,
    required String trailing,
    required VoidCallback onTap,
    required VoidCallback onDelete,
  }) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            onLongPress: onDelete,
            onSecondaryTapDown: (_) {
              MetroSecondaryTapSuppressor.suppressNext = true;
              onDelete();
            },
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: colors, stops: positions),
              ),
              alignment: Alignment.bottomRight,
              child: Container(
                color: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  trailing,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: AppLocalizations.of(context).commonRemoveColor,
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteMixerRecipe(int index) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      title: l10n.savedSectionRecipes,
    );
    if (!confirmed || !mounted) {
      return;
    }

    final updated = [...SettingsService.instance.mixerRecipes]..removeAt(index);
    await SettingsService.instance.setMixerRecipes(updated);

    if (!mounted) {
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.deletedMessage)),
    );
  }

  Future<void> _confirmDeleteGradientRecipe(int index) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      title: l10n.savedSectionRecipes,
    );
    if (!confirmed || !mounted) {
      return;
    }

    final updated = [...SettingsService.instance.gradientRecipes]
      ..removeAt(index);
    await SettingsService.instance.setGradientRecipes(updated);

    if (!mounted) {
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.deletedMessage)),
    );
  }

  Future<void> _confirmDeleteProject(SavedProject project) async {
    final confirmed = await confirmDelete(context, title: project.name);
    if (!confirmed || !mounted) {
      return;
    }

    widget.onDeleteProject(project);

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).deletedMessage),
      ),
    );
  }

  Widget _buildRecipesSection() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final mixerRaw = SettingsService.instance.mixerRecipes;
    final gradientRaw = SettingsService.instance.gradientRecipes;

    final mixerRecipes = <(int, List<Color>, double)>[];
    for (var i = 0; i < mixerRaw.length; i++) {
      final parsed = _parseMixerRecipe(mixerRaw[i]);
      if (parsed != null) {
        mixerRecipes.add((i, parsed.$1, parsed.$2));
      }
    }

    final gradientRecipes = <(int, List<(Color, double)>, double)>[];
    for (var i = 0; i < gradientRaw.length; i++) {
      final parsed = _parseGradientRecipe(gradientRaw[i]);
      if (parsed != null) {
        gradientRecipes.add((i, parsed.$1, parsed.$2));
      }
    }

    if (mixerRecipes.isEmpty && gradientRecipes.isEmpty) {
      return Text(
        l10n.savedRecipesEmpty,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: metro.inkSecondary,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, colors, amount) in mixerRecipes) ...[
          _buildRecipeTile(
            colors: colors,
            trailing: '${(amount * 100).round()}%',
            onTap: () => widget.onApplyMixerRecipe((colors, amount)),
            onDelete: () => unawaited(_confirmDeleteMixerRecipe(index)),
          ),
          const SizedBox(height: MetroLayout.tileGap),
        ],
        for (final (index, stops, angle) in gradientRecipes) ...[
          _buildRecipeTile(
            colors: stops.map((s) => s.$1).toList(),
            positions: stops.map((s) => s.$2).toList(),
            trailing: '${angle.round()}°',
            onTap: () => widget.onApplyGradientRecipe((stops, angle)),
            onDelete: () => unawaited(_confirmDeleteGradientRecipe(index)),
          ),
          const SizedBox(height: MetroLayout.tileGap),
        ],
      ],
    );
  }

  Future<void> _createProject() async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController();
    final noteController = TextEditingController();

    final confirmed = await showMetroDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.savedSectionProjects),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: ColorFormat.hex.format(
                    widget.currentPalette.isNotEmpty
                        ? widget.currentPalette.first
                        : Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                return;
              }
              widget.onSaveProject(name, noteController.text.trim());
              Navigator.of(context).pop(true);
            },
            child: Text(l10n.commonSaveColor),
          ),
        ],
      ),
    );
    nameController.dispose();
    noteController.dispose();

    if (confirmed != true || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonColorSaved),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildProjectsSection() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.savedSectionProjects,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            IconButton(
              tooltip: l10n.savedSectionProjects,
              onPressed: widget.currentPalette.isEmpty ? null : _createProject,
              icon: const Icon(Icons.create_new_folder_outlined),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.projects.isEmpty)
          Text(
            l10n.historyNoColors,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          )
        else
          for (final project in widget.projects)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => widget.onApplyProject(project),
                onSecondaryTapDown: (_) {
                  MetroSecondaryTapSuppressor.suppressNext = true;
                  unawaited(_confirmDeleteProject(project));
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: metro.subtle,
                    border: Border.all(color: metro.divider, width: 1),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: project.colors.length == 1
                                ? [
                                    project.colors.first,
                                    project.colors.first,
                                  ]
                                : project.colors,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              project.name,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (project.note.isNotEmpty)
                              Text(
                                project.note,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: metro.inkSecondary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            const SizedBox(height: 6),
                            Container(
                              height: 12,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: project.colors.length == 1
                                      ? [
                                          project.colors.first,
                                          project.colors.first,
                                        ]
                                      : project.colors,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.commonRemoveColor,
                        onPressed: () =>
                            unawaited(_confirmDeleteProject(project)),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    final statusText = _isLoading
        ? l10n.historyLoading
        : _entries.isEmpty
            ? l10n.historyNoColors
            : _entries.length == 1
                ? l10n.historyCountOne
                : l10n.historyCountMany(_entries.length);

    final sectionLabels = [
      l10n.savedSectionColors,
      l10n.savedSectionRecipes,
      l10n.savedSectionProjects,
    ];

    final Widget content;
    if (_isLoading) {
      content = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MetroDotsProgress(),
            const SizedBox(height: 20),
            Text(l10n.historyLoading, style: theme.textTheme.headlineSmall),
          ],
        ),
      );
    } else {
      content = LayoutBuilder(
        builder: (context, constraints) {
          final margin = MetroLayout.pageMargin(constraints.maxWidth);

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(margin, 8, margin, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < sectionLabels.length; i++)
                          if (i == _section)
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _section = i;
                                });
                              },
                              child: Text(sectionLabels[i]),
                            )
                          else
                            OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _section = i;
                                });
                              },
                              child: Text(sectionLabels[i]),
                            ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_section == 0 && _entries.isNotEmpty)
                      Text(
                        statusText,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: metro.inkSecondary,
                        ),
                      ),
                    if (_section == 0 && _entries.isNotEmpty)
                      const SizedBox(height: 16),
                    if (_section == 0)
                      _entries.isEmpty
                          ? MetroEmptyState(
                              icon: Icons.history_outlined,
                              title: l10n.historyEmptyTitle,
                              message: l10n.historyEmptyMessage,
                              actions: [
                                FilledButton(
                                  onPressed: () => widget.onNavigate(0),
                                  child: Text(l10n.commonGoToHome),
                                ),
                              ],
                            )
                          : _buildColorsSection()
                    else if (_section == 1)
                      _buildRecipesSection()
                    else
                      _buildProjectsSection(),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return MetroPageScaffold(
      selectedIndex: widget.selectedIndex,
      onNavigate: widget.onNavigate,
      commands: [
        MetroCommand(
          icon: Icons.delete_sweep_outlined,
          label: l10n.commonClear,
          onPressed: _isLoading || _entries.isEmpty ? null : _clearHistory,
        ),
        MetroCommand(
          icon: Icons.file_download_outlined,
          label: l10n.savedImportColors,
          onPressed: _importColors,
        ),
        MetroCommand(
          icon: Icons.save_outlined,
          label: l10n.paletteExportGpl,
          onPressed: _backupLibrary,
        ),
        MetroCommand(
          icon: Icons.restore_outlined,
          label: l10n.savedRestored,
          onPressed: _restoreLibrary,
        ),
        MetroCommand(
          icon: Icons.home_outlined,
          label: l10n.commonGoToHome,
          onPressed: () => widget.onNavigate(0),
        ),
      ],
      child: content,
    );
  }
}
