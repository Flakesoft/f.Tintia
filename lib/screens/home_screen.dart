import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:pasteboard/pasteboard.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
import '../services/color_history_service.dart';
import '../services/image_picker_service.dart';
import '../services/image_processing_service.dart';
import '../services/palette_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/color_info_card.dart';
import '../widgets/image_section.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_color_tile.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_progress.dart';
import '../widgets/metro_tile.dart';
import '../widgets/metro_turnstile.dart';
import 'color_history_screen.dart';
import 'color_palette_screen.dart';
import 'mixer_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _SelectImageIntent extends Intent {
  const _SelectImageIntent();
}

class _UndoPickIntent extends Intent {
  const _UndoPickIntent();
}

class _PasteImageIntent extends Intent {
  const _PasteImageIntent();
}

class _HomeScreenState extends State<HomeScreen> {
  ImageState? imageState;
  bool isLoading = false;

  List<Color> palette = const [];
  bool isPaletteLoading = false;
  int _paletteGeneration = 0;

  int _selectedIndex = 0;

  final List<(Color, Offset?)> _pickHistory = [];
  List<(Color, Offset?)> _recentPicks = [];
  Offset? _selectedMarkerNorm;

  final GlobalKey _imageKey = GlobalKey();

  final TransformationController _transformationController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _loadRecentPicks();
    unawaited(_restoreLastImage());
  }

  void _loadRecentPicks() {
    final parsed = <(Color, Offset?)>[];

    for (final entry in SettingsService.instance.recentPickEntries) {
      final parts = entry.split(':');
      if (parts.length != 3) {
        continue;
      }
      final argb = int.tryParse(parts[0]);
      final normX = double.tryParse(parts[1]);
      final normY = double.tryParse(parts[2]);
      if (argb == null || normX == null || normY == null) {
        continue;
      }
      parsed.add((
        Color(argb),
        normX < 0 ? null : Offset(normX, normY),
      ));
    }

    _recentPicks = parsed;
  }

  /// Applies a picked color: updates the selection, marker, pick
  /// history, recent-picks strip and persisted restore state.
  void _applyPick(Color color, Offset? norm, {bool record = true}) {
    if (imageState == null) {
      return;
    }

    final updatedRecent = <(Color, Offset?)>[
      (color, norm),
      ..._recentPicks.where(
        (entry) => entry.$1.toARGB32() != color.toARGB32(),
      ),
    ].take(12).toList();

    setState(() {
      imageState = imageState!.copyWith(selectedColor: color);
      _selectedMarkerNorm = norm;
      _recentPicks = updatedRecent;
      if (record) {
        _pickHistory.add((color, norm));
      }
    });

    unawaited(
      SettingsService.instance.setLastImageColor(
        color.toARGB32(),
        norm?.dx ?? 0,
        norm?.dy ?? 0,
      ),
    );

    unawaited(
      SettingsService.instance.setRecentPickEntries(
        updatedRecent
            .map(
              (entry) =>
                  '${entry.$1.toARGB32()}:${entry.$2?.dx ?? -1}:${entry.$2?.dy ?? -1}',
            )
            .toList(),
      ),
    );
  }

  void _selectRecentColor(Color color) {
    Offset? norm;
    for (final entry in _recentPicks) {
      if (entry.$1.toARGB32() == color.toARGB32()) {
        norm = entry.$2;
        break;
      }
    }
    _applyPick(color, norm);
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  Future<void> _selectImage() async {
    final imageFile = await ImagePickerService.pickImage();

    if (imageFile == null) {
      return;
    }

    await _openImageFile(imageFile.path);
  }

  /// Shared entry point for the gallery picker, drag-and-drop and
  /// restoring the last image on launch.
  Future<void> _openImageFile(String path) async {
    if (!mounted) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    final processedImage = await ImageProcessingService.processImage(path);

    _applyProcessedImage(processedImage, path);
  }

  Future<void> _pasteImage() async {
    Uint8List? bytes;
    try {
      bytes = await Pasteboard.image;
    } catch (_) {
      return;
    }

    if (bytes == null || bytes.isEmpty || !mounted) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    final processedImage =
        await ImageProcessingService.processImageBytes(bytes);

    _applyProcessedImage(processedImage, 'clipboard');
  }

  void _applyProcessedImage(ProcessedImage? processedImage, String path) {
    if (!mounted) {
      return;
    }

    if (processedImage == null) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    _transformationController.value = Matrix4.identity();

    final newImageState = ImageState(
      path: path,
      image: processedImage.image,
      previewBytes: processedImage.previewBytes,
    );

    setState(() {
      imageState = newImageState;
      isLoading = false;
      palette = const [];
      isPaletteLoading = true;
      _selectedMarkerNorm = null;
      _pickHistory.clear();
    });

    if (path != 'clipboard') {
      unawaited(SettingsService.instance.setLastImagePath(path));
    }

    unawaited(_extractPalette(newImageState));
  }

  Future<void> _restoreLastImage() async {
    final settings = SettingsService.instance;
    final path = settings.lastImagePath;

    if (path == null || path.isEmpty) {
      return;
    }

    bool exists;
    try {
      exists = await File(path).exists();
    } catch (_) {
      return;
    }

    if (!exists || !mounted) {
      return;
    }

    await _openImageFile(path);

    final argb = settings.lastImageColor;
    if (!mounted || argb == null || imageState == null) {
      return;
    }

    final color = Color(argb);
    final normX = settings.lastMarkerX;
    final normY = settings.lastMarkerY;
    final norm = (normX != null && normY != null) ? Offset(normX, normY) : null;

    _applyPick(color, norm);
  }

  void _undoPick() {
    if (_pickHistory.length < 2 || imageState == null) {
      return;
    }

    _pickHistory.removeLast();
    final previous = _pickHistory.last;

    _applyPick(previous.$1, previous.$2, record: false);
  }

  Future<void> _extractPalette(ImageState source) async {
    final generation = ++_paletteGeneration;

    if (mounted) {
      setState(() {
        isPaletteLoading = true;
      });
    }

    try {
      final colors = await PaletteService.extractPalette(
        source.previewBytes,
        colorCount: SettingsService.instance.paletteColorCount,
      );

      if (!mounted ||
          generation != _paletteGeneration ||
          imageState?.path != source.path) {
        return;
      }

      setState(() {
        palette = colors;
        isPaletteLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to build palette: $error');

      if (!mounted || generation != _paletteGeneration) {
        return;
      }

      setState(() {
        palette = const [];
        isPaletteLoading = false;
      });
    }
  }

  void _refreshPalette() {
    final currentImage = imageState;

    if (currentImage == null) {
      return;
    }

    unawaited(_extractPalette(currentImage));
  }

  void _onImageTap(Offset localPosition) {
    if (imageState == null) {
      return;
    }

    final renderBox =
        _imageKey.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox == null) {
      return;
    }

    final displayedSize = renderBox.size;
    if (displayedSize.width <= 0 || displayedSize.height <= 0) {
      return;
    }

    final x = (localPosition.dx * imageState!.image.width / displayedSize.width)
        .clamp(0, imageState!.image.width - 1)
        .round();

    final y =
        (localPosition.dy * imageState!.image.height / displayedSize.height)
            .clamp(0, imageState!.image.height - 1)
            .round();

    // Average a small area around the tap instead of a single noisy
    // pixel (JPEG artifacts make one-pixel picks unreliable).
    final source = imageState!.image;
    var redSum = 0;
    var greenSum = 0;
    var blueSum = 0;
    var alphaSum = 0;
    var sampleCount = 0;

    const radius = 4;
    for (var dy = -radius; dy <= radius; dy++) {
      for (var dx = -radius; dx <= radius; dx++) {
        final sampleX = (x + dx).clamp(0, source.width - 1);
        final sampleY = (y + dy).clamp(0, source.height - 1);
        final pixel = source.getPixel(sampleX, sampleY);
        redSum += pixel.r.toInt();
        greenSum += pixel.g.toInt();
        blueSum += pixel.b.toInt();
        alphaSum += pixel.a.toInt();
        sampleCount++;
      }
    }

    final color = Color.fromARGB(
      alphaSum ~/ sampleCount,
      redSum ~/ sampleCount,
      greenSum ~/ sampleCount,
      blueSum ~/ sampleCount,
    );

    final normalized = Offset(
      localPosition.dx / displayedSize.width,
      localPosition.dy / displayedSize.height,
    );

    _applyPick(color, normalized);

    if (SettingsService.instance.autoSaveColors) {
      unawaited(ColorHistoryService.saveColor(color));
    }
  }

  void _selectPage(int index) {
    if (_selectedIndex == index) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 1:
        return ColorHistoryScreen(
          selectedIndex: 1,
          onNavigate: _selectPage,
        );
      case 2:
        return ColorPaletteScreen(
          selectedIndex: 2,
          onNavigate: _selectPage,
          imageState: imageState,
          palette: palette,
          isPaletteLoading: isPaletteLoading,
          isLoadingImage: isLoading,
          onSelectImage: _selectImage,
          onRefreshPalette: _refreshPalette,
        );
      case 3:
        return SettingsScreen(onNavigate: _selectPage);
      case 4:
        return MixerScreen(
          selectedIndex: 4,
          onNavigate: _selectPage,
          palette: palette,
          pickedColor: imageState?.selectedColor,
          onSelectImage: _selectImage,
        );
      default:
        return _HomePage(
          imageState: imageState,
          isLoading: isLoading,
          imageKey: _imageKey,
          transformationController: _transformationController,
          onImageTap: _onImageTap,
          onSelectImage: _selectImage,
          onRefreshPalette: _refreshPalette,
          palette: palette,
          isPaletteLoading: isPaletteLoading,
          onOpenPalette: () => _selectPage(2),
          onOpenSavedColors: () => _selectPage(1),
          onNavigate: _selectPage,
          onUndoPick: _undoPick,
          canUndo: _pickHistory.length > 1,
          externalMarkerNormalized: _selectedMarkerNorm,
          onOpenFilePath: (path) => unawaited(_openImageFile(path)),
          recentColors: _recentPicks.map((entry) => entry.$1).toList(),
          onSelectRecentColor: _selectRecentColor,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedIndex != 0) {
          setState(() {
            _selectedIndex = 0;
          });
        }
      },
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.keyO, control: true):
              _SelectImageIntent(),
          SingleActivator(LogicalKeyboardKey.keyZ, control: true):
              _UndoPickIntent(),
          SingleActivator(LogicalKeyboardKey.keyV, control: true):
              _PasteImageIntent(),
        },
        child: Actions(
          actions: {
            _SelectImageIntent: CallbackAction<_SelectImageIntent>(
              onInvoke: (_) {
                unawaited(_selectImage());
                return null;
              },
            ),
            _UndoPickIntent: CallbackAction<_UndoPickIntent>(
              onInvoke: (_) {
                _undoPick();
                return null;
              },
            ),
            _PasteImageIntent: CallbackAction<_PasteImageIntent>(
              onInvoke: (_) {
                unawaited(_pasteImage());
                return null;
              },
            ),
          },
          child: Focus(
            autofocus: true,
            child: MetroTurnstileSwitcher(
              index: _selectedIndex,
              builder: _buildPage,
            ),
          ),
        ),
      ),
    );
  }
}

/// The home page: picked image on one side, picked color and palette on
/// the other. Wide screens put them side by side; narrow screens stack
/// them. The pivot header and bottom app bar come from
/// [MetroPageScaffold], like every other page.
class _HomePage extends StatelessWidget {
  final ImageState? imageState;
  final bool isLoading;
  final GlobalKey imageKey;
  final TransformationController transformationController;
  final ValueChanged<Offset> onImageTap;
  final VoidCallback onSelectImage;
  final VoidCallback onRefreshPalette;
  final List<Color> palette;
  final bool isPaletteLoading;
  final VoidCallback onOpenPalette;
  final VoidCallback onOpenSavedColors;
  final ValueChanged<int> onNavigate;
  final VoidCallback onUndoPick;
  final bool canUndo;
  final Offset? externalMarkerNormalized;
  final ValueChanged<String> onOpenFilePath;
  final List<Color> recentColors;
  final ValueChanged<Color> onSelectRecentColor;

  const _HomePage({
    required this.imageState,
    required this.isLoading,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    required this.onRefreshPalette,
    required this.palette,
    required this.isPaletteLoading,
    required this.onOpenPalette,
    required this.onOpenSavedColors,
    required this.onNavigate,
    required this.onUndoPick,
    required this.canUndo,
    required this.externalMarkerNormalized,
    required this.onOpenFilePath,
    required this.recentColors,
    required this.onSelectRecentColor,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return MetroPageScaffold(
      selectedIndex: 0,
      onNavigate: onNavigate,
      commands: [
        MetroCommand(
          icon: Icons.image_outlined,
          label: imageState == null
              ? l10n.commonSelectImage
              : l10n.commonPickAnotherImage,
          onPressed: isLoading ? null : onSelectImage,
        ),
        MetroCommand(
          icon: Icons.refresh,
          label: l10n.commonRebuildPalette,
          onPressed:
              imageState == null || isPaletteLoading ? null : onRefreshPalette,
        ),
        MetroCommand(
          icon: Icons.palette_outlined,
          label: l10n.navColorPalette,
          onPressed: imageState == null ? null : onOpenPalette,
        ),
        MetroCommand(
          icon: Icons.bookmark_border,
          label: l10n.navSavedColors,
          onPressed: onOpenSavedColors,
        ),
        MetroCommand(
          icon: Icons.undo,
          label: l10n.commonUndo,
          onPressed: canUndo ? onUndoPick : null,
        ),
      ],
      child: DropTarget(
        onDragDone: (details) {
          if (details.files.isNotEmpty) {
            final path = details.files.first.path;
            if (path.isNotEmpty) {
              onOpenFilePath(path);
            }
          }
        },
        child: _HomeBody(
          imageState: imageState,
          isLoading: isLoading,
          imageKey: imageKey,
          transformationController: transformationController,
          onImageTap: onImageTap,
          onSelectImage: onSelectImage,
          palette: palette,
          isPaletteLoading: isPaletteLoading,
          onOpenPalette: onOpenPalette,
          externalMarkerNormalized: externalMarkerNormalized,
          recentColors: recentColors,
          onSelectRecentColor: onSelectRecentColor,
        ),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  final ImageState? imageState;
  final bool isLoading;
  final GlobalKey imageKey;
  final TransformationController transformationController;
  final ValueChanged<Offset> onImageTap;
  final VoidCallback onSelectImage;
  final List<Color> palette;
  final bool isPaletteLoading;
  final VoidCallback onOpenPalette;
  final Offset? externalMarkerNormalized;
  final List<Color> recentColors;
  final ValueChanged<Color> onSelectRecentColor;

  const _HomeBody({
    required this.imageState,
    required this.isLoading,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    required this.palette,
    required this.isPaletteLoading,
    required this.onOpenPalette,
    required this.externalMarkerNormalized,
    required this.recentColors,
    required this.onSelectRecentColor,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final margin = MetroLayout.pageMargin(constraints.maxWidth);
        final wide = constraints.maxWidth >= 900;
        // On phones the stage height follows the screen height instead
        // of a fixed box, so portrait photos get a usable preview.
        final narrowHeight =
            (MediaQuery.of(context).size.height * 0.42).clamp(260.0, 420.0);

        final imageColumn = ImageSection(
          isLoading: isLoading,
          imageState: imageState,
          imageKey: imageKey,
          transformationController: transformationController,
          onImageTap: onImageTap,
          onSelectImage: onSelectImage,
          maxHeight: wide ? 440 : narrowHeight,
          externalMarkerNormalized: externalMarkerNormalized,
        );

        final detailsColumn = _buildDetails(context);

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(margin, 8, margin, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: imageColumn),
                        const SizedBox(width: 48),
                        Expanded(flex: 4, child: detailsColumn),
                      ],
                    )
                  else ...[
                    imageColumn,
                    const SizedBox(height: 32),
                    detailsColumn,
                  ],
                  if (imageState != null && recentColors.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(
                      AppLocalizations.of(context).homeRecentTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: MetroLayout.tileGap,
                      runSpacing: MetroLayout.tileGap,
                      children: [
                        for (final recent in recentColors)
                          Tooltip(
                            message:
                                SettingsService.instance.formatColor(recent),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: MetroTile(
                                color: recent,
                                hoverBorderColor: MetroColors.inkOn(recent),
                                onTap: () => onSelectRecentColor(recent),
                                child: const SizedBox.shrink(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (imageState != null) ...[
                    const SizedBox(height: 40),
                    _buildPaletteSection(context),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetails(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    if (imageState == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.paletteSelectedColorTitle,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.paletteSelectImageHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: isLoading ? null : onSelectImage,
            icon: const Icon(Icons.image_outlined, size: 18),
            label: Text(l10n.commonSelectImage),
          ),
        ],
      );
    }

    if (imageState!.selectedColor == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.paletteSelectedColorTitle,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: metro.subtle,
              border: Border.all(color: metro.divider, width: 1),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.colorize_outlined,
                  size: 28,
                  color: metro.inkSecondary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    l10n.paletteClickToPick,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ColorInfoCard(color: imageState!.selectedColor!);
  }

  Widget _buildPaletteSection(BuildContext context) {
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
                l10n.paletteTitle,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            if (palette.isNotEmpty)
              OutlinedButton(
                onPressed: onOpenPalette,
                child: Text(l10n.commonViewAll),
              ),
          ],
        ),
        if (palette.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            palette.length == 1
                ? l10n.paletteSummaryOne
                : l10n.paletteSummaryMany(palette.length),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (isPaletteLoading)
          Container(
            height: 96,
            decoration: BoxDecoration(
              color: metro.subtle,
              border: Border.all(color: metro.divider, width: 1),
            ),
            child: const Center(child: MetroDotsProgress()),
          )
        else if (palette.isEmpty)
          Container(
            height: 96,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: metro.subtle,
              border: Border.all(color: metro.divider, width: 1),
            ),
            child: Center(
              child: Text(
                l10n.paletteNoDominantColors,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: metro.inkSecondary,
                ),
              ),
            ),
          )
        else
          MetroTileGrid(
            feather: true,
            children: palette
                .map(
                  (color) => MetroColorTile(
                    color: color,
                    label: SettingsService.instance.formatColor(color),
                    onTap: () => _copyColor(context, color),
                    onLongPress: () => _copyHex(context, color),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  Future<void> _copyHex(BuildContext context, Color color) async {
    final value = ColorFormat.hex.format(color);
    final l10n = AppLocalizations.of(context);

    await Clipboard.setData(ClipboardData(text: value));

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyColor(BuildContext context, Color color) async {
    final value = SettingsService.instance.formatColor(color);
    final l10n = AppLocalizations.of(context);

    await Clipboard.setData(ClipboardData(text: value));

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
