import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:screen_capturer/screen_capturer.dart';
import 'package:image/image.dart' as img;

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../models/saved_project.dart';
import '../services/color_history_service.dart';
import '../services/image_picker_service.dart';
import '../services/image_processing_service.dart';
import '../services/palette_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/color_info_card.dart';
import '../widgets/image_section.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_dialog.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_tile.dart';
import '../widgets/metro_turnstile.dart';
import 'color_history_screen.dart';
import 'color_palette_screen.dart';
import 'gradient_lab_screen.dart';
import 'mixer_screen.dart';
import 'setup_wizard.dart';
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

class _RedoPickIntent extends Intent {
  const _RedoPickIntent();
}

class _HomeScreenState extends State<HomeScreen> {
  ImageState? imageState;
  bool isLoading = false;

  List<Color> palette = const [];
  bool isPaletteLoading = false;
  int _paletteGeneration = 0;

  int _selectedIndex = SettingsService.instance.startPage.clamp(0, 5);

  final List<(Color, Offset?)> _pickHistory = [];
  final List<(Color, Offset?)> _redoStack = [];
  List<(Color, Offset?)> _recentPicks = [];
  ImageState? _compareState;
  bool _cropMode = false;
  bool _showAdjustments = false;
  bool _showCoach = !SettingsService.instance.coachSeen;
  bool _showWizard = !SettingsService.instance.wizardSeen;
  List<String> _recentImagePaths = [];
  List<SavedProject> _projects = [];
  List<Color>? _paletteOverride;
  (List<Color>, double)? _pendingMixerRecipe;
  (List<(Color, double)>, double)? _pendingGradientRecipe;

  List<Color> get _effectivePalette => _paletteOverride ?? palette;
  Offset? _selectedMarkerNorm;

  final GlobalKey _imageKey = GlobalKey();
  final GlobalKey _compareImageKey = GlobalKey();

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
    _projects = SettingsService.instance.projects
        .map(SavedProject.decode)
        .whereType<SavedProject>()
        .toList();
    _recentImagePaths =
        List.unmodifiable(SettingsService.instance.recentImagePaths);
  }

  Future<void> _takePhoto() async {
    final imageFile = await ImagePickerService.pickFromCamera();

    if (imageFile == null) {
      return;
    }

    await _openImageFile(imageFile.path);
  }

  bool _isFilePath(String path) =>
      path != 'clipboard' && path != 'screen' && path != 'link';

  /// Applies a picked color: updates the selection, marker, pick
  /// history, recent-picks strip and persisted restore state.
  void _applyPick(
    Color color,
    Offset? norm, {
    bool record = true,
    bool clearRedo = true,
  }) {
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
        if (clearRedo) {
          _redoStack.clear();
        }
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

  void _applyProject(SavedProject project) {
    setState(() {
      _paletteOverride = project.colors;
    });
    _selectPage(1);
  }

  void _saveProject(String name, String note) {
    final colors = List<Color>.of(_effectivePalette);
    if (colors.isEmpty) {
      return;
    }

    final project = SavedProject(
      name: name,
      note: note,
      imagePath: imageState != null && _isFilePath(imageState!.path)
          ? imageState!.path
          : '',
      colors: colors,
    );

    setState(() {
      _projects = [..._projects, project];
    });
    unawaited(
      SettingsService.instance.setProjects(
        _projects.map((entry) => entry.encode()).toList(),
      ),
    );
  }

  void _deleteProject(SavedProject project) {
    setState(() {
      _projects.remove(project);
    });
    unawaited(
      SettingsService.instance.setProjects(
        _projects.map((entry) => entry.encode()).toList(),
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

    final isFilePath = _isFilePath(path);
    final updatedRecentImages = !isFilePath
        ? _recentImagePaths
        : <String>[
            path,
            ..._recentImagePaths.where((entry) => entry != path),
          ].take(8).toList();

    setState(() {
      imageState = newImageState;
      isLoading = false;
      palette = const [];
      isPaletteLoading = true;
      _selectedMarkerNorm = null;
      _pickHistory.clear();
      _recentImagePaths = updatedRecentImages;
      _paletteOverride = null;
      _pendingMixerRecipe = null;
      _pendingGradientRecipe = null;
    });

    if (isFilePath) {
      unawaited(SettingsService.instance.setLastImagePath(path));
      unawaited(
        SettingsService.instance.setRecentImagePaths(updatedRecentImages),
      );
    }

    // Start with the center color already picked, so the details card
    // is useful immediately (and first-time users see it work).
    _applyPick(
      _sampleAverage(
        newImageState.image,
        newImageState.image.width ~/ 2,
        newImageState.image.height ~/ 2,
      ),
      const Offset(0.5, 0.5),
    );

    unawaited(_extractPalette(newImageState));
  }

  Future<void> _restoreLastImage() async {
    final settings = SettingsService.instance;

    if (!settings.restoreLastImage) {
      return;
    }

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

    final undone = _pickHistory.removeLast();
    _redoStack.add(undone);
    final previous = _pickHistory.last;

    _applyPick(previous.$1, previous.$2, record: false);
  }

  void _redoPick() {
    if (_redoStack.isEmpty || imageState == null) {
      return;
    }

    final entry = _redoStack.removeLast();
    _applyPick(entry.$1, entry.$2, clearRedo: false);
  }

  /// Average color of a 9x9 area around an image pixel.
  Color _sampleAverage(
    img.Image source,
    int centerX,
    int centerY, {
    int radius = 4,
  }) {
    var redSum = 0;
    var greenSum = 0;
    var blueSum = 0;
    var alphaSum = 0;
    var sampleCount = 0;

    for (var dy = -radius; dy <= radius; dy++) {
      for (var dx = -radius; dx <= radius; dx++) {
        final sampleX = (centerX + dx).clamp(0, source.width - 1);
        final sampleY = (centerY + dy).clamp(0, source.height - 1);
        final pixel = source.getPixel(sampleX, sampleY);
        redSum += pixel.r.toInt();
        greenSum += pixel.g.toInt();
        blueSum += pixel.b.toInt();
        alphaSum += pixel.a.toInt();
        sampleCount++;
      }
    }

    return Color.fromARGB(
      alphaSum ~/ sampleCount,
      redSum ~/ sampleCount,
      greenSum ~/ sampleCount,
      blueSum ~/ sampleCount,
    );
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

  void _handleImageTap(
    Offset localPosition, {
    required bool fromCompare,
    bool exact = false,
  }) {
    final sourceState = fromCompare ? _compareState : imageState;
    if (sourceState == null) {
      return;
    }

    final key = fromCompare ? _compareImageKey : _imageKey;
    final renderBox = key.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox == null) {
      return;
    }

    final displayedSize = renderBox.size;
    if (displayedSize.width <= 0 || displayedSize.height <= 0) {
      return;
    }

    // Floor (not round): scaled point -> the pixel AREA containing it.
    // Rounding would shift every pick by half a pixel.
    final x = (localPosition.dx * sourceState.image.width / displayedSize.width)
        .floor()
        .clamp(0, sourceState.image.width - 1);

    final y =
        (localPosition.dy * sourceState.image.height / displayedSize.height)
            .floor()
            .clamp(0, sourceState.image.height - 1);

    // Eyedropper/keyboard commits are pixel-exact; plain taps average
    // a small area unless the user turned tap averaging off.
    final color = _sampleAverage(
      sourceState.image,
      x,
      y,
      radius: (exact || !SettingsService.instance.tapAveraging) ? 0 : 4,
    );

    final normalized = fromCompare
        ? null
        : Offset(
            localPosition.dx / displayedSize.width,
            localPosition.dy / displayedSize.height,
          );

    _applyPick(color, normalized);

    if (SettingsService.instance.autoSaveColors) {
      unawaited(ColorHistoryService.saveColor(color));
    }
  }

  void _replaceImage(img.Image transformed) {
    final current = imageState;
    if (current == null) {
      return;
    }

    final bytes = Uint8List.fromList(img.encodePng(transformed));
    _applyProcessedImage(
      ProcessedImage(image: transformed, previewBytes: bytes),
      current.path,
    );
  }

  void _rotateImage() {
    final current = imageState;
    if (current == null) {
      return;
    }
    _replaceImage(img.copyRotate(current.image, angle: 90));
  }

  void _flipImage() {
    final current = imageState;
    if (current == null) {
      return;
    }
    _replaceImage(
      img.flip(current.image, direction: img.FlipDirection.horizontal),
    );
  }

  void _toggleCrop() {
    if (imageState == null) {
      return;
    }
    setState(() {
      _cropMode = !_cropMode;
      if (_cropMode) {
        _showAdjustments = false;
      }
    });
  }

  void _toggleAdjustments() {
    if (imageState == null) {
      return;
    }
    setState(() {
      _showAdjustments = !_showAdjustments;
      if (_showAdjustments) {
        _cropMode = false;
      }
    });
  }

  void _applyCrop(Rect norm) {
    final current = imageState;
    if (current == null) {
      return;
    }

    setState(() {
      _cropMode = false;
    });

    final source = current.image;
    final x = (norm.left * source.width).round().clamp(0, source.width - 1);
    final y = (norm.top * source.height).round().clamp(0, source.height - 1);
    final width =
        (norm.width * source.width).round().clamp(1, source.width - x);
    final height =
        (norm.height * source.height).round().clamp(1, source.height - y);

    _replaceImage(
      img.copyCrop(source, x: x, y: y, width: width, height: height),
    );
  }

  Future<void> _applyAdjustments((double, double, double) values) async {
    final current = imageState;
    if (current == null) {
      return;
    }

    setState(() {
      _showAdjustments = false;
      isLoading = true;
    });

    try {
      final processed = await ImageProcessingService.adjustImageBytes(
        current.previewBytes,
        values.$1,
        values.$2,
        values.$3,
      );
      _applyProcessedImage(processed, current.path);
    } catch (_) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleCompare() async {
    if (_compareState != null) {
      setState(() {
        _compareState = null;
      });
      return;
    }

    final imageFile = await ImagePickerService.pickImage();
    if (imageFile == null || !mounted) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    final processed = await ImageProcessingService.processImage(imageFile.path);

    if (!mounted) {
      return;
    }

    if (processed == null) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    final updatedRecentImages = <String>[
      imageFile.path,
      ..._recentImagePaths.where((entry) => entry != imageFile.path),
    ].take(8).toList();

    setState(() {
      _compareState = ImageState(
        path: imageFile.path,
        image: processed.image,
        previewBytes: processed.previewBytes,
      );
      _recentImagePaths = updatedRecentImages;
      isLoading = false;
    });

    unawaited(
      SettingsService.instance.setRecentImagePaths(updatedRecentImages),
    );
  }

  Future<void> _openMultipleImages() async {
    final files = await ImagePickerService.pickMultipleImages();
    if (files.isEmpty || !mounted) {
      return;
    }

    final paths = files.map((file) => file.path).toList();
    final updatedRecentImages = <String>[
      ...paths.reversed,
      ..._recentImagePaths.where((entry) => !paths.contains(entry)),
    ].take(8).toList();

    setState(() {
      _recentImagePaths = updatedRecentImages;
    });
    unawaited(
      SettingsService.instance.setRecentImagePaths(updatedRecentImages),
    );

    await _openImageFile(paths.first);
  }

  Future<void> _openFromLink() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();

    final url = await showMetroDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.commonOpenLink),
          content: SizedBox(
            width: 340,
            child: TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'https://'),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(controller.text.trim()),
              child: Text(l10n.commonOpenLink),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (url == null || url.isEmpty || !mounted) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(url));
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
      }
      client.close(force: true);

      final processed =
          await ImageProcessingService.processImageBytes(builder.takeBytes());
      _applyProcessedImage(processed, 'link');
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _captureScreen() async {
    try {
      final directory = await Directory.systemTemp.createTemp('ftintia');
      final imagePath = '${directory.path}/capture.png';
      final captured = await ScreenCapturer.instance.capture(
        mode: CaptureMode.region,
        imagePath: imagePath,
        copyToClipboard: false,
        silent: false,
      );
      final bytes = captured?.imageBytes;
      if (bytes == null || bytes.isEmpty || !mounted) {
        return;
      }

      setState(() {
        isLoading = true;
      });

      final processed = await ImageProcessingService.processImageBytes(bytes);
      _applyProcessedImage(processed, 'screen');
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _showInFolder() async {
    final path = imageState?.path;
    if (path == null || !_isFilePath(path)) {
      return;
    }

    try {
      if (Platform.isWindows) {
        await Process.run('explorer', ['/select,', path]);
      } else if (Platform.isMacOS) {
        await Process.run('open', ['-R', path]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [File(path).parent.path]);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _finishWizard() {
    setState(() {
      _showWizard = false;
    });
    unawaited(SettingsService.instance.setWizardSeen());
    unawaited(SettingsService.instance.setCoachSeen());
  }

  void _finishWizardAndPick() {
    _finishWizard();
    unawaited(_selectImage());
  }

  void _openWizard() {
    setState(() {
      _showWizard = true;
    });
  }

  void _dismissCoach() {
    setState(() {
      _showCoach = false;
    });
    unawaited(SettingsService.instance.setCoachSeen());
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
        return ColorPaletteScreen(
          selectedIndex: 1,
          onNavigate: _selectPage,
          imageState: imageState,
          palette: _effectivePalette,
          isPaletteLoading: isPaletteLoading,
          isLoadingImage: isLoading,
          onSelectImage: _selectImage,
          onRefreshPalette: _refreshPalette,
        );
      case 2:
        return MixerScreen(
          selectedIndex: 2,
          onNavigate: _selectPage,
          palette: _effectivePalette,
          pickedColor: imageState?.selectedColor,
          onSelectImage: _selectImage,
          initialWells: _pendingMixerRecipe?.$1,
          initialAmount: _pendingMixerRecipe?.$2,
        );
      case 3:
        return GradientLabScreen(
          selectedIndex: 3,
          onNavigate: _selectPage,
          pickedColor: imageState?.selectedColor,
          palette: _effectivePalette,
          onSelectImage: _selectImage,
          initialStops: _pendingGradientRecipe?.$1,
          initialAngle: _pendingGradientRecipe?.$2,
        );
      case 4:
        return ColorHistoryScreen(
          selectedIndex: 4,
          onNavigate: _selectPage,
          currentPalette: _effectivePalette,
          currentImagePath: imageState != null && _isFilePath(imageState!.path)
              ? imageState!.path
              : null,
          projects: _projects,
          onApplyMixerRecipe: (recipe) {
            setState(() {
              _pendingMixerRecipe = recipe;
            });
            _selectPage(2);
          },
          onApplyGradientRecipe: (recipe) {
            setState(() {
              _pendingGradientRecipe = recipe;
            });
            _selectPage(3);
          },
          onApplyProject: _applyProject,
          onSaveProject: _saveProject,
          onDeleteProject: _deleteProject,
        );
      case 5:
        return SettingsScreen(
          onNavigate: _selectPage,
          onReplayWizard: _openWizard,
        );
      default:
        return _HomePage(
          imageState: imageState,
          isLoading: isLoading,
          imageKey: _imageKey,
          transformationController: _transformationController,
          onImageTap: (local) => _handleImageTap(local, fromCompare: false),
          onTapCompare: (local) => _handleImageTap(local, fromCompare: true),
          onTapExact: (local) =>
              _handleImageTap(local, fromCompare: false, exact: true),
          onSelectImage: _selectImage,
          onRefreshPalette: _refreshPalette,
          isPaletteLoading: isPaletteLoading,
          recentImagePaths: _recentImagePaths,
          onTakePhoto: _takePhoto,
          onOpenPalette: () => _selectPage(1),
          onOpenSavedColors: () => _selectPage(4),
          onNavigate: _selectPage,
          onUndoPick: _undoPick,
          canUndo: _pickHistory.length > 1,
          externalMarkerNormalized: _selectedMarkerNorm,
          onOpenFilePath: (path) => unawaited(_openImageFile(path)),
          recentColors: _recentPicks.map((entry) => entry.$1).toList(),
          onSelectRecentColor: _selectRecentColor,
          onToggleCrop: _toggleCrop,
          onRotateImage: _rotateImage,
          onFlipImage: _flipImage,
          onToggleAdjustments: _toggleAdjustments,
          onToggleCompare: () => unawaited(_toggleCompare()),
          compareOn: _compareState != null,
          onRedoPick: _redoPick,
          canRedo: _redoStack.isNotEmpty,
          onCaptureScreen: () => unawaited(_captureScreen()),
          onShowInFolder: () => unawaited(_showInFolder()),
          showInFolder: imageState != null && _isFilePath(imageState!.path),
          showCoach: _showCoach,
          onDismissCoach: _dismissCoach,
          onSelectMultipleImages: () => unawaited(_openMultipleImages()),
          onOpenLink: () => unawaited(_openFromLink()),
          cropMode: _cropMode,
          onCropApplied: _applyCrop,
          onCropCancelled: () => setState(() => _cropMode = false),
          showAdjustments: _showAdjustments,
          onApplyAdjustments: (values) => unawaited(_applyAdjustments(values)),
          comparePreviewBytes: _compareState?.previewBytes,
          compareImageKey: _compareImageKey,
          compareImageSize: _compareState == null
              ? null
              : Size(
                  _compareState!.image.width.toDouble(),
                  _compareState!.image.height.toDouble(),
                ),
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
      child: Stack(
        children: [
          Shortcuts(
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.keyO, control: true):
                  _SelectImageIntent(),
              SingleActivator(LogicalKeyboardKey.keyZ, control: true):
                  _UndoPickIntent(),
              SingleActivator(LogicalKeyboardKey.keyV, control: true):
                  _PasteImageIntent(),
              SingleActivator(
                LogicalKeyboardKey.keyZ,
                control: true,
                shift: true,
              ): _RedoPickIntent(),
              SingleActivator(LogicalKeyboardKey.keyY, control: true):
                  _RedoPickIntent(),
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
                _RedoPickIntent: CallbackAction<_RedoPickIntent>(
                  onInvoke: (_) {
                    _redoPick();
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
          if (_showWizard)
            Positioned.fill(
              child: SetupWizard(
                onFinish: _finishWizard,
                onTryPhoto: _finishWizardAndPick,
              ),
            ),
        ],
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
  final bool isPaletteLoading;
  final List<String> recentImagePaths;
  final VoidCallback onTakePhoto;
  final VoidCallback onOpenPalette;
  final VoidCallback onOpenSavedColors;
  final ValueChanged<int> onNavigate;
  final VoidCallback onUndoPick;
  final bool canUndo;
  final Offset? externalMarkerNormalized;
  final ValueChanged<String> onOpenFilePath;
  final List<Color> recentColors;
  final ValueChanged<Color> onSelectRecentColor;
  final ValueChanged<Offset>? onTapCompare;
  final ValueChanged<Offset>? onTapExact;
  final VoidCallback onToggleCrop;
  final VoidCallback onRotateImage;
  final VoidCallback onFlipImage;
  final VoidCallback onToggleAdjustments;
  final VoidCallback onToggleCompare;
  final bool compareOn;
  final VoidCallback onRedoPick;
  final bool canRedo;
  final VoidCallback onCaptureScreen;
  final VoidCallback onShowInFolder;
  final bool showInFolder;
  final bool showCoach;
  final VoidCallback onDismissCoach;
  final VoidCallback onSelectMultipleImages;
  final VoidCallback onOpenLink;
  final bool cropMode;
  final ValueChanged<Rect> onCropApplied;
  final VoidCallback onCropCancelled;
  final bool showAdjustments;
  final ValueChanged<(double, double, double)> onApplyAdjustments;
  final Uint8List? comparePreviewBytes;
  final GlobalKey compareImageKey;
  final Size? compareImageSize;

  const _HomePage({
    required this.imageState,
    required this.isLoading,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    required this.onRefreshPalette,
    required this.isPaletteLoading,
    required this.recentImagePaths,
    required this.onTakePhoto,
    required this.onOpenPalette,
    required this.onOpenSavedColors,
    required this.onNavigate,
    required this.onUndoPick,
    required this.canUndo,
    required this.externalMarkerNormalized,
    required this.onOpenFilePath,
    required this.recentColors,
    required this.onSelectRecentColor,
    this.onTapCompare,
    this.onTapExact,
    required this.onToggleCrop,
    required this.onRotateImage,
    required this.onFlipImage,
    required this.onToggleAdjustments,
    required this.onToggleCompare,
    required this.compareOn,
    required this.onRedoPick,
    required this.canRedo,
    required this.onCaptureScreen,
    required this.onShowInFolder,
    required this.showInFolder,
    required this.showCoach,
    required this.onDismissCoach,
    required this.onSelectMultipleImages,
    required this.onOpenLink,
    required this.cropMode,
    required this.onCropApplied,
    required this.onCropCancelled,
    required this.showAdjustments,
    required this.onApplyAdjustments,
    required this.comparePreviewBytes,
    required this.compareImageKey,
    required this.compareImageSize,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final simpleMode = SettingsService.instance.simpleMode;
    final isDesktop =
        Platform.isWindows || Platform.isMacOS || Platform.isLinux;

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
        if (Platform.isAndroid || Platform.isIOS)
          MetroCommand(
            icon: Icons.photo_camera_outlined,
            label: l10n.commonTakePhoto,
            onPressed: isLoading ? null : onTakePhoto,
          ),
        MetroCommand(
          icon: Icons.crop,
          label: l10n.pickerCrop,
          onPressed: imageState == null || isLoading ? null : onToggleCrop,
        ),
        MetroCommand(
          icon: Icons.rotate_right,
          label: l10n.pickerRotate,
          onPressed: imageState == null ? null : onRotateImage,
        ),
        MetroCommand(
          icon: Icons.flip_outlined,
          label: l10n.pickerFlip,
          onPressed: imageState == null ? null : onFlipImage,
        ),
        if (!simpleMode)
          MetroCommand(
            icon: Icons.tune,
            label: l10n.settingsAppearanceSection,
            onPressed: imageState == null ? null : onToggleAdjustments,
          ),
        if (!simpleMode)
          MetroCommand(
            icon: Icons.compare_arrows,
            label: l10n.pickerCompare,
            onPressed: imageState == null || isLoading ? null : onToggleCompare,
          ),
        if (!simpleMode && isDesktop)
          MetroCommand(
            icon: Icons.screenshot_outlined,
            label: l10n.commonCaptureScreen,
            onPressed: isLoading ? null : onCaptureScreen,
          ),
        if (!simpleMode && isDesktop && showInFolder)
          MetroCommand(
            icon: Icons.folder_open_outlined,
            label: l10n.commonShowInFolder,
            onPressed: onShowInFolder,
          ),
        if (!simpleMode)
          MetroCommand(
            icon: Icons.refresh,
            label: l10n.commonRebuildPalette,
            onPressed: imageState == null || isPaletteLoading
                ? null
                : onRefreshPalette,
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
        if (!simpleMode)
          MetroCommand(
            icon: Icons.undo,
            label: l10n.commonUndo,
            onPressed: canUndo ? onUndoPick : null,
          ),
        if (!simpleMode)
          MetroCommand(
            icon: Icons.redo,
            label: l10n.commonRedo,
            onPressed: canRedo ? onRedoPick : null,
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
          externalMarkerNormalized: externalMarkerNormalized,
          recentColors: recentColors,
          onSelectRecentColor: onSelectRecentColor,
          recentImagePaths: recentImagePaths,
          onOpenFilePath: onOpenFilePath,
          onTapCompare: onTapCompare,
          onTapExact: onTapExact,
          cropMode: cropMode,
          onCropApplied: onCropApplied,
          onCropCancelled: onCropCancelled,
          showAdjustments: showAdjustments,
          onApplyAdjustments: onApplyAdjustments,
          comparePreviewBytes: comparePreviewBytes,
          compareImageKey: compareImageKey,
          compareImageSize: compareImageSize,
          dragPickMode: SettingsService.instance.dragPickMode,
          zoomTo100OnOpen: SettingsService.instance.zoomTo100,
          showCoach: showCoach,
          onDismissCoach: onDismissCoach,
          onSelectMultipleImages: onSelectMultipleImages,
          onOpenLink: onOpenLink,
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
  final Offset? externalMarkerNormalized;
  final List<Color> recentColors;
  final ValueChanged<Color> onSelectRecentColor;
  final List<String> recentImagePaths;
  final ValueChanged<String> onOpenFilePath;
  final ValueChanged<Offset>? onTapCompare;
  final ValueChanged<Offset>? onTapExact;
  final bool cropMode;
  final ValueChanged<Rect> onCropApplied;
  final VoidCallback onCropCancelled;
  final bool showAdjustments;
  final ValueChanged<(double, double, double)> onApplyAdjustments;
  final Uint8List? comparePreviewBytes;
  final GlobalKey compareImageKey;
  final Size? compareImageSize;
  final bool dragPickMode;
  final bool zoomTo100OnOpen;
  final bool showCoach;
  final VoidCallback onDismissCoach;
  final VoidCallback onSelectMultipleImages;
  final VoidCallback onOpenLink;

  const _HomeBody({
    required this.imageState,
    required this.isLoading,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    required this.externalMarkerNormalized,
    required this.recentColors,
    required this.onSelectRecentColor,
    required this.recentImagePaths,
    required this.onOpenFilePath,
    required this.onTapCompare,
    required this.onTapExact,
    required this.cropMode,
    required this.onCropApplied,
    required this.onCropCancelled,
    required this.showAdjustments,
    required this.onApplyAdjustments,
    required this.comparePreviewBytes,
    required this.compareImageKey,
    required this.compareImageSize,
    required this.dragPickMode,
    required this.zoomTo100OnOpen,
    required this.showCoach,
    required this.onDismissCoach,
    required this.onSelectMultipleImages,
    required this.onOpenLink,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final margin = MetroLayout.pageMargin(constraints.maxWidth);
        final wide = constraints.maxWidth >= 900;
        final simpleMode = SettingsService.instance.simpleMode;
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
          cropMode: cropMode,
          onCropApplied: onCropApplied,
          onCropCancelled: onCropCancelled,
          showAdjustments: showAdjustments,
          onApplyAdjustments: onApplyAdjustments,
          comparePreviewBytes: comparePreviewBytes,
          compareImageKey: compareImageKey,
          compareImageSize: compareImageSize,
          onTapCompare: onTapCompare,
          onTapExact: onTapExact,
          dragPickMode: dragPickMode,
          zoomTo100OnOpen: zoomTo100OnOpen,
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
                  if (showCoach) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: MetroColors.of(context).subtle,
                        border: Border.all(
                          color: MetroColors.of(context).divider,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            color: MetroColors.of(context).inkSecondary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context).pickerCoachHint,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: onDismissCoach,
                            child: Text(
                              AppLocalizations.of(context).commonGotIt,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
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
                  if (!simpleMode &&
                      SettingsService.instance.showRecentPicks &&
                      imageState != null &&
                      recentColors.isNotEmpty) ...[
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
                  if (!simpleMode &&
                      SettingsService.instance.showFilmstrip &&
                      recentImagePaths.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(
                      AppLocalizations.of(context).imagesRecentTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: MetroLayout.tileGap,
                      runSpacing: MetroLayout.tileGap,
                      children: [
                        for (final path in recentImagePaths)
                          GestureDetector(
                            onTap: () => onOpenFilePath(path),
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: Image.file(
                                File(path),
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                      ],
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: isLoading ? null : onSelectMultipleImages,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(l10n.commonSelectMultiple),
              ),
              OutlinedButton.icon(
                onPressed: isLoading ? null : onOpenLink,
                icon: const Icon(Icons.link, size: 18),
                label: Text(l10n.commonOpenLink),
              ),
            ],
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

    final norm = externalMarkerNormalized;
    return ColorInfoCard(
      color: imageState!.selectedColor!,
      pixelPosition: norm == null
          ? null
          : Offset(
              (norm.dx * (imageState!.image.width - 1)).roundToDouble(),
              (norm.dy * (imageState!.image.height - 1)).roundToDouble(),
            ),
    );
  }
}
