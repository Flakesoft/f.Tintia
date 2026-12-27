import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../layout/desktop_home_layout.dart';
import '../layout/layout_breakpoints.dart';
import '../layout/mobile_home_layout.dart';
import '../layout/tablet_home_layout.dart';
import '../models/image_state.dart';
import '../services/color_history_service.dart';
import '../services/image_picker_service.dart';
import '../services/image_processing_service.dart';
import '../services/palette_service.dart';
import '../services/settings_service.dart';
import '../widgets/app_sidebar.dart';
import '../widgets/metro_pivot.dart';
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
  final GlobalKey<ScaffoldState> _scaffoldKey =
      GlobalKey<ScaffoldState>();

  final TransformationController
      _transformationController =
      TransformationController();

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  Future<void> _selectImage() async {
    final imageFile =
        await ImagePickerService.pickImage();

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
        await ImageProcessingService.processImage(
      imageFile.path,
    );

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

    _transformationController.value =
        Matrix4.identity();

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

  Future<void> _extractPalette(
    ImageState source,
  ) async {
    final generation = ++_paletteGeneration;

    if (mounted) {
      setState(() {
        isPaletteLoading = true;
      });
    }

    try {
      final colors =
          await PaletteService.extractPalette(
        source.previewBytes,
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

      if (!mounted ||
          generation != _paletteGeneration) {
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

  void _onImageTap(
    TapUpDetails details,
  ) {
    if (imageState == null) {
      return;
    }

    final renderBox = _imageKey.currentContext
        ?.findRenderObject() as RenderBox?;

    if (renderBox == null) {
      return;
    }

    final displayedSize = renderBox.size;
    final localPosition = details.localPosition;

    final x = (localPosition.dx *
            imageState!.image.width /
            displayedSize.width)
        .clamp(
          0,
          imageState!.image.width - 1,
        )
        .round();

    final y = (localPosition.dy *
            imageState!.image.height /
            displayedSize.height)
        .clamp(
          0,
          imageState!.image.height - 1,
        )
        .round();

    final pixel = imageState!.image.getPixel(x, y);

    final color = Color.fromARGB(
      pixel.a.toInt(),
      pixel.r.toInt(),
      pixel.g.toInt(),
      pixel.b.toInt(),
    );

    setState(() {
      imageState = imageState!.copyWith(
        selectedColor: color,
      );
    });

    if (SettingsService.instance.autoSaveColors) {
      unawaited(
        ColorHistoryService.saveColor(color),
      );
    }
  }

  void _selectPage(int index) {
    _scaffoldKey.currentState?.closeDrawer();

    if (_selectedIndex == index) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  String _pageTitle(AppLocalizations l10n) {
    switch (_selectedIndex) {
      case 1:
        return l10n.navSavedColors;
      case 2:
        return l10n.navColorPalette;
      case 3:
        return l10n.navSettings;
      default:
        return 'f.Tintia';
    }
  }

  Widget _buildHomePage(double width) {
    if (LayoutBreakpoints.isDesktop(width)) {
      return DesktopHomeLayout(
        imageState: imageState,
        isLoading: isLoading,
        imageKey: _imageKey,
        transformationController:
            _transformationController,
        onImageTap: _onImageTap,
        onSelectImage: _selectImage,
        palette: palette,
        isPaletteLoading: isPaletteLoading,
        onOpenPalette: () => _selectPage(2),
      );
    }

    if (LayoutBreakpoints.isTablet(width)) {
      return TabletHomeLayout(
        imageState: imageState,
        isLoading: isLoading,
        imageKey: _imageKey,
        transformationController:
            _transformationController,
        onImageTap: _onImageTap,
        onSelectImage: _selectImage,
        palette: palette,
        isPaletteLoading: isPaletteLoading,
        onOpenPalette: () => _selectPage(2),
      );
    }

    return MobileHomeLayout(
      imageState: imageState,
      isLoading: isLoading,
      imageKey: _imageKey,
      transformationController:
          _transformationController,
      onImageTap: _onImageTap,
      onSelectImage: _selectImage,
      palette: palette,
      isPaletteLoading: isPaletteLoading,
      onOpenPalette: () => _selectPage(2),
    );
  }

  Widget _buildPage(double width) {
    switch (_selectedIndex) {
      case 1:
        return const ColorHistoryScreen();
      case 2:
        return ColorPaletteScreen(
          imageState: imageState,
          palette: palette,
          isPaletteLoading: isPaletteLoading,
          isLoadingImage: isLoading,
          onSelectImage: _selectImage,
          onRefreshPalette: _refreshPalette,
          onGoHome: () => _selectPage(0),
        );
      case 3:
        return const SettingsScreen();
      default:
        return _buildHomePage(width);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final width = constraints.maxWidth;
        final isMobile =
            LayoutBreakpoints.isMobile(width);

        return PopScope(
          canPop: _selectedIndex == 0,
          onPopInvokedWithResult: (
            didPop,
            result,
          ) {
            if (!didPop && _selectedIndex != 0) {
              setState(() {
                _selectedIndex = 0;
              });
            }
          },
          child: isMobile
              ? _buildMobileScaffold(
                  l10n: l10n,
                  width: width,
                )
              : _buildDesktopScaffold(
                  l10n: l10n,
                  width: width,
                ),
        );
      },
    );
  }

  Widget _buildMobileScaffold({
    required AppLocalizations l10n,
    required double width,
  }) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(_pageTitle(l10n)),
        centerTitle: false,
        leading: Builder(
          builder: (context) {
            final onAccent = Theme.of(context).colorScheme.onPrimary;

            return IconButton(
              icon: Icon(
                Icons.menu,
                color: onAccent,
              ),
              tooltip: l10n.commonOpenMenu,
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            );
          },
        ),
      ),
      drawer: Drawer(
        child: AppSidebar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectPage,
        ),
      ),
      body: _buildPage(width),
    );
  }

  Widget _buildDesktopScaffold({
    required AppLocalizations l10n,
    required double width,
  }) {
    final pivotItems = [
      MetroPivotItem(label: l10n.navHome),
      MetroPivotItem(label: l10n.navSavedColors),
      MetroPivotItem(label: l10n.navColorPalette),
      MetroPivotItem(label: l10n.navSettings),
    ];

    return Scaffold(
      key: _scaffoldKey,
      body: Column(
        children: [
          MetroPivot(
            items: pivotItems,
            selectedIndex: _selectedIndex,
            onSelected: _selectPage,
          ),
          Expanded(
            child: _buildPage(width),
          ),
        ],
      ),
    );
  }
}
