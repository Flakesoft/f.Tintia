import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import 'empty_state.dart';
import 'image_viewer.dart';
import 'loading_state.dart';

class ImageSection extends StatelessWidget {
  final bool isLoading;

  final ImageState? imageState;

  final GlobalKey imageKey;

  final TransformationController
      transformationController;

  final GestureTapUpCallback onImageTap;

  final VoidCallback onSelectImage;

  final bool showSelectButton;

  final double? maxHeight;

  const ImageSection({
    super.key,
    required this.isLoading,
    required this.imageState,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    this.showSelectButton = true,
    this.maxHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(
            milliseconds: 250,
          ),
          child: isLoading
              ? const LoadingState()
              : imageState != null
                  ? ImageViewer(
                      key: const ValueKey(
                        'image',
                      ),
                      imageState: imageState!,
                      imageKey: imageKey,
                      transformationController:
                          transformationController,
                      onTap: onImageTap,
                      maxHeight: maxHeight,
                    )
                  : const EmptyState(),
        ),
        if (showSelectButton) ...[
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: isLoading ? null : onSelectImage,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 12,
              ),
            ),
            icon: const Icon(
              Icons.image,
            ),
            label: Text(
              imageState == null
                  ? AppLocalizations.of(context).commonSelectImage
                  : AppLocalizations.of(context)
                      .commonPickAnotherImage,
            ),
          ),
        ],
      ],
    );
  }
}
