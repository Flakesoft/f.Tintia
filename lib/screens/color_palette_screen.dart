import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_color_tile.dart';
import '../widgets/metro_empty_state.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_progress.dart';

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
    if (widget.palette.isEmpty || _isSavingAll) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    setState(() {
      _isSavingAll = true;
    });

    _savedLoadGeneration++;

    final added = await ColorHistoryService.saveColors(widget.palette);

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
    final lines = widget.palette.indexed.map(
      (entry) =>
          '  --color-${entry.$1 + 1}: ${ColorFormat.hex.format(entry.$2)};',
    );
    _copyPaletteText(':root {\n${lines.join('\n')}\n}', 'CSS');
  }

  Future<void> _exportPaletteAsGpl() async {
    final l10n = AppLocalizations.of(context);

    try {
      final rows = widget.palette.map((color) {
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
      final width = widget.palette.length * swatch.toInt();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (var i = 0; i < widget.palette.length; i++) {
        canvas.drawRect(
          Rect.fromLTWH(i * swatch, 0, swatch, height.toDouble()),
          Paint()..color = widget.palette[i],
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
    final items = widget.palette.map((color) {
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
                    widget.palette.length == 1
                        ? l10n.paletteSummaryOne
                        : l10n.paletteSummaryMany(widget.palette.length),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: metro.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  MetroTileGrid(
                    children: widget.palette.map((color) {
                      final isSaved = _savedColors.contains(color.toARGB32());
                      return MetroColorTile(
                        color: color,
                        label: SettingsService.instance.formatColor(color),
                        onTap: () => _copyColor(color),
                        onLongPress: () => _copyHex(color),
                        actionIcon:
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                        actionTooltip: isSaved
                            ? l10n.commonRemoveSavedColor
                            : l10n.commonSaveColor,
                        onAction: () => _toggleSavedColor(color),
                      );
                    }).toList(),
                  ),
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
    } else if (widget.palette.isEmpty) {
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
              widget.palette.isEmpty || _isSavingAll ? null : _saveAllColors,
        ),
        MetroCommand(
          icon: Icons.code,
          label: l10n.paletteCopyCss,
          onPressed: widget.palette.isEmpty ? null : _copyPaletteAsCss,
        ),
        MetroCommand(
          icon: Icons.data_object,
          label: l10n.paletteCopyJson,
          onPressed: widget.palette.isEmpty ? null : _copyPaletteAsJson,
        ),
        MetroCommand(
          icon: Icons.save_outlined,
          label: l10n.paletteExportGpl,
          onPressed: widget.palette.isEmpty ? null : _exportPaletteAsGpl,
        ),
        MetroCommand(
          icon: Icons.image_outlined,
          label: l10n.paletteExportImage,
          onPressed: widget.palette.isEmpty ? null : _exportPaletteAsImage,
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
