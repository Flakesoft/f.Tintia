import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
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
import 'color_history_screen.dart';
import 'color_palette_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ImageState? imageState;
  bool isLoading = false;

  List<Color> palette = const [];
  bool isPaletteLoading = false;
  int _paletteGeneration = 0;

  int _selectedIndex = 0;

  final GlobalKey _imageKey = GlobalKey();

  final TransformationController _transformationController =
      TransformationController();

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

    if (!mounted) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    final processedImage =
        await ImageProcessingService.processImage(imageFile.path);

    if (processedImage == null) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
      });

      return;
    }

    if (!mounted) {
      return;
    }

    _transformationController.value = Matrix4.identity();

    final newImageState = ImageState(
      path: imageFile.path,
      image: processedImage.image,
      previewBytes: processedImage.previewBytes,
    );

    setState(() {
      imageState = newImageState;
      isLoading = false;
      palette = const [];
      isPaletteLoading = true;
    });

    unawaited(_extractPalette(newImageState));
  }

  Future<void> _extractPalette(ImageState source) async {
    final generation = ++_paletteGeneration;

    if (mounted) {
      setState(() {
        isPaletteLoading = true;
      });
    }

    try {
      final colors =
          await PaletteService.extractPalette(source.previewBytes);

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

  void _onImageTap(TapUpDetails details) {
    if (imageState == null) {
      return;
    }

    final renderBox =
        _imageKey.currentContext?.findRenderObject() as RenderBox?;

    if (renderBox == null) {
      return;
    }

    final displayedSize = renderBox.size;
    final localPosition = details.localPosition;

    final x = (localPosition.dx *
            imageState!.image.width /
            displayedSize.width)
        .clamp(0, imageState!.image.width - 1)
        .round();

    final y = (localPosition.dy *
            imageState!.image.height /
            displayedSize.height)
        .clamp(0, imageState!.image.height - 1)
        .round();

    final pixel = imageState!.image.getPixel(x, y);

    final color = Color.fromARGB(
      pixel.a.toInt(),
      pixel.r.toInt(),
      pixel.g.toInt(),
      pixel.b.toInt(),
    );

    setState(() {
      imageState = imageState!.copyWith(selectedColor: color);
    });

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

  Widget _buildPage() {
    switch (_selectedIndex) {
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
      child: AnimatedSwitcher(
        duration: MetroMotion.pageDuration,
        transitionBuilder: (child, animation) {
          final offset = Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: animation, curve: MetroMotion.pageCurve),
          );
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offset, child: child),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_selectedIndex),
          child: _buildPage(),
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
  final GestureTapUpCallback onImageTap;
  final VoidCallback onSelectImage;
  final VoidCallback onRefreshPalette;
  final List<Color> palette;
  final bool isPaletteLoading;
  final VoidCallback onOpenPalette;
  final VoidCallback onOpenSavedColors;
  final ValueChanged<int> onNavigate;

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
      ],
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
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  final ImageState? imageState;
  final bool isLoading;
  final GlobalKey imageKey;
  final TransformationController transformationController;
  final GestureTapUpCallback onImageTap;
  final VoidCallback onSelectImage;
  final List<Color> palette;
  final bool isPaletteLoading;
  final VoidCallback onOpenPalette;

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
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final margin = MetroLayout.pageMargin(constraints.maxWidth);
        final wide = constraints.maxWidth >= 900;

        final imageColumn = ImageSection(
          isLoading: isLoading,
          imageState: imageState,
          imageKey: imageKey,
          transformationController: transformationController,
          onImageTap: onImageTap,
          onSelectImage: onSelectImage,
          maxHeight: wide ? 440 : 340,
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
            children: palette
                .map(
                  (color) => MetroColorTile(
                    color: color,
                    label: SettingsService.instance.formatColor(color),
                    onTap: () => _copyColor(context, color),
                  ),
                )
                .toList(),
          ),
      ],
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
