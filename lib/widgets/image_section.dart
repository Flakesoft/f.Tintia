import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';
import 'image_viewer.dart';
import 'metro_progress.dart';
import 'metro_tile.dart';

/// The image area of the home page. Before an image is picked it is a
/// single flat tile; while loading it shows the Metro dots progress;
/// afterwards it is the zoomable, tappable image itself.
class ImageSection extends StatelessWidget {
  final bool isLoading;
  final ImageState? imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;
  final ValueChanged<Offset> onImageTap;
  final VoidCallback onSelectImage;
  final double? maxHeight;
  final Offset? externalMarkerNormalized;
  final bool cropMode;
  final ValueChanged<Rect>? onCropApplied;
  final VoidCallback? onCropCancelled;
  final bool showAdjustments;
  final ValueChanged<(double, double, double)>? onApplyAdjustments;
  final Uint8List? comparePreviewBytes;
  final GlobalKey? compareImageKey;
  final Size? compareImageSize;
  final ValueChanged<Offset>? onTapCompare;
  final ValueChanged<Offset>? onTapExact;
  final bool dragPickMode;
  final bool zoomTo100OnOpen;

  const ImageSection({
    super.key,
    required this.isLoading,
    required this.imageState,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    this.maxHeight,
    this.externalMarkerNormalized,
    this.cropMode = false,
    this.onCropApplied,
    this.onCropCancelled,
    this.showAdjustments = false,
    this.onApplyAdjustments,
    this.comparePreviewBytes,
    this.compareImageKey,
    this.compareImageSize,
    this.onTapCompare,
    this.onTapExact,
    this.dragPickMode = false,
    this.zoomTo100OnOpen = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildLoading(context);
    }

    if (imageState != null) {
      return ImageViewer(
        imageState: imageState!,
        imageKey: imageKey,
        transformationController: transformationController,
        onTap: onImageTap,
        maxHeight: maxHeight,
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
    }

    return _buildEmpty(context);
  }

  Widget _buildLoading(BuildContext context) {
    final metro = MetroColors.of(context);
    final height = maxHeight ?? 320;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: metro.subtle,
        border: Border.all(color: metro.divider, width: 1),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MetroDotsProgress(),
            const SizedBox(height: 20),
            Text(
              AppLocalizations.of(context).loadingImage,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final height = maxHeight ?? 320;

    return SizedBox(
      height: height,
      child: MetroTile(
        color: metro.subtle,
        hoverBorderColor: metro.ink,
        onTap: onSelectImage,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: metro.divider, width: 1),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: Icon(
                  Icons.colorize_outlined,
                  size: 72,
                  color: metro.inkSecondary,
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Text(
                  AppLocalizations.of(context).paletteEmptyPickImage,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: metro.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
