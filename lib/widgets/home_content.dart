import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import 'color_info_card.dart';
import 'home_palette_section.dart';
import 'image_section.dart';

class HomeContent extends StatelessWidget {
  final bool isLoading;

  final ImageState? imageState;

  final GlobalKey imageKey;

  final TransformationController
      transformationController;

  final GestureTapUpCallback onImageTap;

  final VoidCallback onSelectImage;

  final List<Color> palette;

  final bool isPaletteLoading;

  final VoidCallback onOpenPalette;

  const HomeContent({
    super.key,
    required this.isLoading,
    required this.imageState,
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
    return Column(
      mainAxisAlignment:
          MainAxisAlignment.center,

      children: [
        ImageSection(
          isLoading: isLoading,

          imageState: imageState,

          imageKey: imageKey,

          transformationController:
              transformationController,

          onImageTap: onImageTap,

          onSelectImage:
              onSelectImage,
        ),

        if (imageState != null) ...[
          const SizedBox(
            height: 24,
          ),

          HomePaletteSection(
            palette: palette,
            isPaletteLoading: isPaletteLoading,
            onOpenPalette: onOpenPalette,
          ),
        ],

        const SizedBox(
          height: 24,
        ),

        if (imageState?.selectedColor !=
            null)

          ColorInfoCard(
            color:
                imageState!
                    .selectedColor!,
          )

        else if (imageState != null)

          Text(
            AppLocalizations.of(context)
                .homeTapColorHint,

            style:
                Theme.of(context)
                    .textTheme
                    .bodyMedium,
          ),
      ],
    );
  }
}