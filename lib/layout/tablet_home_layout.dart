import 'package:material_ui/material_ui.dart';

import '../models/image_state.dart';
import '../widgets/home_content.dart';

class TabletHomeLayout extends StatelessWidget {
  final ImageState? imageState;

  final bool isLoading;

  final GlobalKey imageKey;

  final TransformationController
      transformationController;

  final GestureTapUpCallback onImageTap;

  final VoidCallback onSelectImage;

  final List<Color> palette;

  final bool isPaletteLoading;

  final VoidCallback onOpenPalette;

  const TabletHomeLayout({
    super.key,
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
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),

        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 760,
          ),

          child: HomeContent(
            isLoading: isLoading,

            imageState: imageState,

            imageKey: imageKey,

            transformationController:
                transformationController,

            onImageTap: onImageTap,

            onSelectImage:
                onSelectImage,

            palette: palette,

            isPaletteLoading:
                isPaletteLoading,

            onOpenPalette:
                onOpenPalette,
          ),
        ),
      ),
    );
  }
}
