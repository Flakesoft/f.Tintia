import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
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
import '../widgets/metro_slider.dart';

enum _PaletteSort { extracted, hue, luminance }

class ColorPaletteScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final ImageState? imageState;
  final List<Color> palette;
  final bool isPaletteLoading;
  final bool isLoadingImage;
  final VoidCallback onSelectImage;
  final VoidCallback onRefreshPalette;

  const ColorPaletteScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    required this.imageState,
    required this.palette,
    required this.isPaletteLoading,
    required this.isLoadingImage,
    required this.onSelectImage,
    required this.onRefreshPalette,
  });

  @override
  State<ColorPaletteScreen> createState() => _ColorPaletteScreenState();
}

class _ColorPaletteScreenState extends State<ColorPaletteScreen> {
  Set<int> _savedColors = {};
  bool _isSavingAll = false;
  int _savedLoadGeneration = 0;
  final Map<int, Color> _locked = {};
  _PaletteSort _sort = _PaletteSort.extracted;

  /// The palette as displayed/exported: locked colors first (kept
  /// across rebuilds), then the fresh extraction, then sorted.
  List<Color> get _effectivePalette {
    var colors = widget.palette;

    if (_locked.isNotEmpty) {
      final lockedArgb = _locked.keys.toSet();
      colors = [
        ..._locked.values,
        ...colors.where((c) => !lockedArgb.contains(c.toARGB32())),
      ].take(widget.palette.length).toList();
    }

    switch (_sort) {
      case _PaletteSort.hue:
        colors = [...colors]..sort(
            (a, b) => HSVColor.fromColor(
              a,
            ).hue.compareTo(HSVColor.fromColor(b).hue),
          );
      case _PaletteSort.luminance:
        colors = [...colors]..sort(
            (a, b) => ColorPickerService.relativeLuminance(
              b,
            ).compareTo(ColorPickerService.relativeLuminance(a)),
          );
      case _PaletteSort.extracted:
        break;
    }

    return colors;
  }

  void _toggleLock(Color color) {
    final argb = color.toARGB32();
    setState(() {
      if (_locked.containsKey(argb)) {
        _locked.remove(argb);
      } else {
        _locked[argb] = color;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _loadSavedColors();
  }

  @override
  void didUpdateWidget(
    covariant ColorPaletteScreen oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.palette != widget.palette ||
        oldWidget.imageState?.path != widget.imageState?.path) {
      _loadSavedColors();
    }
  }

  String _sortLabel(_PaletteSort mode, AppLocalizations l10n) {
    switch (mode) {
      case _PaletteSort.extracted:
        return l10n.paletteSortExtracted;
      case _PaletteSort.hue:
        return l10n.paletteSortHue;
      case _PaletteSort.luminance:
        return l10n.paletteSortLuminance;
    }
  }

  Future<void> _loadSavedColors() async {
    final generation = ++_savedLoadGeneration;

    final colors = await ColorHistoryService.getSavedColors();

    if (!mounted || generation != _savedLoadGeneration) {
      return;
    }

    setState(() {
      _savedColors = colors.map((color) => color.toARGB32()).toSet();
    });
  }

  Future<void> _toggleSavedColor(Color color) async {
    final l10n = AppLocalizations.of(context);
    _savedLoadGeneration++;

    final argb = color.toARGB32();
    final isSaved = _savedColors.contains(argb);

    if (isSaved) {
      await ColorHistoryService.removeColor(color);
    } else {
      await ColorHistoryService.saveColor(color);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      if (isSaved) {
        _savedColors.remove(argb);
      } else {
        _savedColors.add(argb);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isSaved ? l10n.commonColorRemovedFromSaved : l10n.commonColorSaved,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveAllColors() async {
    if (_effectivePalette.isEmpty || _isSavingAll) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    setState(() {
      _isSavingAll = true;
    });

    _savedLoadGeneration++;

    final added = await ColorHistoryService.saveColors(_effectivePalette);

    await _loadSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _isSavingAll = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? l10n.paletteAllSaved
              : added == 1
                  ? l10n.paletteSavedCountOne
                  : l10n.paletteSavedCountMany(added),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyPaletteText(String text, String label) async {
    final l10n = AppLocalizations.of(context);

    await Clipboard.setData(ClipboardData(text: text));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonFormatCopied(label)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copyPaletteAsCss() {
    final lines = _effectivePalette.indexed.map(
      (entry) =>
          '  --color-${entry.$1 + 1}: ${ColorFormat.hex.format(entry.$2)};',
    );
    _copyPaletteText(':root {\n${lines.join('\n')}\n}', 'CSS');
  }

  Future<void> _exportPaletteAsGpl() async {
    final l10n = AppLocalizations.of(context);

    try {
      final rows = _effectivePalette.map((color) {
        final red = (color.r * 255).round();
        final green = (color.g * 255).round();
        final blue = (color.b * 255).round();
        return '$red $green $blue ${ColorFormat.hex.format(color)}';
      }).join('\n');
      final content = 'GIMP Palette\nName: f.Tintia\nColumns: 8\n#\n$rows\n';

      final location = await getSaveLocation(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'GIMP palette', extensions: ['gpl']),
        ],
        suggestedName: 'f-tintia-palette.gpl',
      );

      if (location == null || !mounted) {
        return;
      }

      await File(location.path).writeAsString(content);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.commonFormatCopied('GPL')),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _exportPaletteAsImage() async {
    final l10n = AppLocalizations.of(context);

    try {
      const swatch = 80.0;
      const height = 80;
      final width = _effectivePalette.length * swatch.toInt();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (var i = 0; i < _effectivePalette.length; i++) {
        canvas.drawRect(
          Rect.fromLTWH(i * swatch, 0, swatch, height.toDouble()),
          Paint()..color = _effectivePalette[i],
        );
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(width, height);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      image.dispose();

      if (byteData == null || !mounted) {
        return;
      }

      final location = await getSaveLocation(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'PNG image', extensions: ['png']),
        ],
        suggestedName: 'f-tintia-palette.png',
      );

      if (location == null || !mounted) {
        return;
      }

      await File(location.path).writeAsBytes(
        byteData.buffer.asUint8List(),
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.commonFormatCopied('PNG')),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  void _copyPaletteAsJson() {
    final items = _effectivePalette.map((color) {
      final hex = ColorFormat.hex.format(color);
      final red = (color.r * 255).round();
      final green = (color.g * 255).round();
      final blue = (color.b * 255).round();
      return '{"hex":"$hex","rgb":[$red,$green,$blue]}';
    }).join(',');
    _copyPaletteText('[$items]', 'JSON');
  }

  Future<void> _copyHex(Color color) async {
    final l10n = AppLocalizations.of(context);
    final value = ColorFormat.hex.format(color);

    await Clipboard.setData(ClipboardData(text: value));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyColor(Color color) async {
    final l10n = AppLocalizations.of(context);
    final value = SettingsService.instance.formatColor(color);

    await Clipboard.setData(ClipboardData(text: value));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _mergeIntoSaved() async {
    final l10n = AppLocalizations.of(context);
    final effective = _effectivePalette;
    if (effective.isEmpty) {
      return;
    }

    final saved = await ColorHistoryService.getSavedColors();
    final savedArgb = saved.map((c) => c.toARGB32()).toSet();
    final toAdd =
        effective.where((c) => !savedArgb.contains(c.toARGB32())).toList();

    if (!mounted) {
      return;
    }

    if (toAdd.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.paletteAllSaved),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final confirmed = await showMetroDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.paletteMergeSaved),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: MetroLayout.tileGap,
                runSpacing: MetroLayout.tileGap,
                children: [
                  for (final color in toAdd)
                    Container(width: 36, height: 36, color: color),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                toAdd.length == 1
                    ? l10n.paletteSavedCountOne
                    : l10n.paletteSavedCountMany(toAdd.length),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.commonSaveAllColors),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    _savedLoadGeneration++;
    final added = await ColorHistoryService.saveColors(toAdd);
    await _loadSavedColors();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? l10n.paletteAllSaved
              : added == 1
                  ? l10n.paletteSavedCountOne
                  : l10n.paletteSavedCountMany(added),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildHarmonyRow(
    String label,
    List<double> hueOffsets,
    Color baseColor,
  ) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final hsv = HSVColor.fromColor(baseColor);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: metro.inkSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: MetroLayout.tileGap,
            runSpacing: MetroLayout.tileGap,
            children: [
              for (final offset in hueOffsets)
                GestureDetector(
                  onTap: () => _copyColor(
                    hsv.withHue((hsv.hue + offset) % 360).toColor(),
                  ),
                  child: Container(
                    width: 44,
                    height: 44,
                    color: hsv.withHue((hsv.hue + offset) % 360).toColor(),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(String message) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MetroDotsProgress(),
          const SizedBox(height: 20),
          Text(message, style: theme.textTheme.headlineSmall),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return LayoutBuilder(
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
                  Text(
                    _effectivePalette.length == 1
                        ? l10n.paletteSummaryOne
                        : l10n.paletteSummaryMany(_effectivePalette.length),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: metro.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _effectivePalette.length == 1
                            ? [
                                _effectivePalette.first,
                                _effectivePalette.first,
                              ]
                            : _effectivePalette,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final mode in _PaletteSort.values)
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
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        l10n.settingsPaletteSizeTitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: metro.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetroSlider(
                          value:
                              (SettingsService.instance.paletteColorCount - 8) /
                                  16,
                          onChanged: (value) {
                            final snapped =
                                value < 0.34 ? 8 : (value < 0.75 ? 16 : 24);
                            if (snapped !=
                                SettingsService.instance.paletteColorCount) {
                              unawaited(
                                SettingsService.instance
                                    .setPaletteColorCount(snapped),
                              );
                              widget.onRefreshPalette();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${SettingsService.instance.paletteColorCount}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: metro.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  MetroTileGrid(
                    children: _effectivePalette.map((color) {
                      final isSaved = _savedColors.contains(color.toARGB32());
                      final isLocked = _locked.containsKey(color.toARGB32());
                      return MetroColorTile(
                        color: color,
                        label: SettingsService.instance.formatColor(color),
                        onTap: () => _copyColor(color),
                        onLongPress: () => _copyHex(color),
                        secondaryActionIcon:
                            isLocked ? Icons.lock : Icons.lock_open_outlined,
                        secondaryActionTooltip:
                            isLocked ? l10n.paletteUnlock : l10n.paletteLock,
                        onSecondaryAction: () => _toggleLock(color),
                        actionIcon:
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                        actionTooltip: isSaved
                            ? l10n.commonRemoveSavedColor
                            : l10n.commonSaveColor,
                        onAction: () => _toggleSavedColor(color),
                      );
                    }).toList(),
                  ),
                  if (widget.imageState?.selectedColor != null) ...[
                    const SizedBox(height: 28),
                    Text(
                      l10n.harmoniesTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    _buildHarmonyRow(
                      l10n.harmonyComplementary,
                      [0, 180],
                      widget.imageState!.selectedColor!,
                    ),
                    _buildHarmonyRow(
                      l10n.harmonyAnalogous,
                      [0, 30, 330],
                      widget.imageState!.selectedColor!,
                    ),
                    _buildHarmonyRow(
                      l10n.harmonyTriadic,
                      [0, 120, 240],
                      widget.imageState!.selectedColor!,
                    ),
                    _buildHarmonyRow(
                      l10n.harmonySplitComplementary,
                      [0, 150, 210],
                      widget.imageState!.selectedColor!,
                    ),
                    _buildHarmonyRow(
                      l10n.harmonyTetradic,
                      [0, 90, 180, 270],
                      widget.imageState!.selectedColor!,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final Widget content;
    if (widget.isLoadingImage) {
      content = _buildLoading(l10n.loadingImage);
    } else if (widget.imageState == null) {
      content = MetroEmptyState(
        icon: Icons.palette_outlined,
        title: l10n.paletteNoImageTitle,
        message: l10n.paletteNoImageMessage('f.Tintia'),
        actions: [
          FilledButton.icon(
            onPressed: widget.onSelectImage,
            icon: const Icon(Icons.image_outlined, size: 18),
            label: Text(l10n.commonSelectImage),
          ),
          OutlinedButton(
            onPressed: () => widget.onNavigate(0),
            child: Text(l10n.commonGoToHome),
          ),
        ],
      );
    } else if (widget.isPaletteLoading) {
      content = _buildLoading(l10n.paletteBuilding);
    } else if (_effectivePalette.isEmpty) {
      content = MetroEmptyState(
        icon: Icons.colorize_outlined,
        title: l10n.paletteNoColorsTitle,
        message: l10n.paletteNoColorsMessage,
        actions: [
          FilledButton.icon(
            onPressed: widget.onRefreshPalette,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.commonRebuildPalette),
          ),
          OutlinedButton.icon(
            onPressed: widget.onSelectImage,
            icon: const Icon(Icons.image_outlined, size: 18),
            label: Text(l10n.commonPickAnotherImage),
          ),
        ],
      );
    } else {
      content = _buildContent();
    }

    return MetroPageScaffold(
      selectedIndex: widget.selectedIndex,
      onNavigate: widget.onNavigate,
      commands: [
        MetroCommand(
          icon: Icons.bookmark_add_outlined,
          label: l10n.commonSaveAllColors,
          onPressed:
              _effectivePalette.isEmpty || _isSavingAll ? null : _saveAllColors,
        ),
        MetroCommand(
          icon: Icons.merge_type,
          label: l10n.paletteMergeSaved,
          onPressed: _effectivePalette.isEmpty ? null : _mergeIntoSaved,
        ),
        MetroCommand(
          icon: Icons.code,
          label: l10n.paletteCopyCss,
          onPressed: _effectivePalette.isEmpty ? null : _copyPaletteAsCss,
        ),
        MetroCommand(
          icon: Icons.data_object,
          label: l10n.paletteCopyJson,
          onPressed: _effectivePalette.isEmpty ? null : _copyPaletteAsJson,
        ),
        MetroCommand(
          icon: Icons.save_outlined,
          label: l10n.paletteExportGpl,
          onPressed: _effectivePalette.isEmpty ? null : _exportPaletteAsGpl,
        ),
        MetroCommand(
          icon: Icons.image_outlined,
          label: l10n.paletteExportImage,
          onPressed: _effectivePalette.isEmpty ? null : _exportPaletteAsImage,
        ),
        MetroCommand(
          icon: Icons.refresh,
          label: l10n.commonRebuildPalette,
          onPressed: widget.imageState == null ? null : widget.onRefreshPalette,
        ),
        MetroCommand(
          icon: Icons.image_outlined,
          label: l10n.commonSelectImage,
          onPressed: widget.isLoadingImage ? null : widget.onSelectImage,
        ),
      ],
      child: content,
    );
  }
}
