import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// Displays the picked image large enough to tap colors from.
///
/// The structure is deliberately the simple proven one: a fixed-size
/// stage fitted to the image's true aspect ratio, an [InteractiveViewer]
/// for zoom/pan, and a tap detector around the image stack. Taps are
/// converted through the image's own render box (`globalToLocal`, zoom
/// and pan included) into image-local coordinates before being reported.
class ImageViewer extends StatefulWidget {
  final ImageState imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;

  /// Called with the tapped point in image-local coordinates.
  final ValueChanged<Offset> onTap;

  /// Maximum height of the image stage. Defaults to 55% of screen height.
  final double? maxHeight;

  const ImageViewer({
    super.key,
    required this.imageState,
    required this.imageKey,
    required this.transformationController,
    required this.onTap,
    this.maxHeight,
  });

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  Offset? _pickerPosition;

  bool _isMultiTouch = false;

  int _pointerCount = 0;

  void _handleTap(TapUpDetails details) {
    if (_isMultiTouch) {
      return;
    }

    final renderBox =
        widget.imageKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return;
    }

    final local = renderBox.globalToLocal(details.globalPosition);

    setState(() {
      _pickerPosition = local;
    });

    widget.onTap(local);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width * 0.9;
        final maxStageHeight = widget.maxHeight ??
            MediaQuery.of(context).size.height * 0.55;

        // Fit the stage to the image aspect within the available box.
        final aspect =
            widget.imageState.image.width / widget.imageState.image.height;
        var stageWidth = availableWidth;
        var stageHeight = stageWidth / aspect;
        if (stageHeight > maxStageHeight) {
          stageHeight = maxStageHeight;
          stageWidth = stageHeight * aspect;
        }

        return Column(
          children: [
            SizedBox(
              width: stageWidth,
              height: stageHeight,
              child: Container(
                color: const Color(0xFF000000),
                clipBehavior: Clip.hardEdge,
                child: InteractiveViewer(
                  transformationController:
                      widget.transformationController,
                  minScale: 0.8,
                  maxScale: 5.0,
                  panEnabled: true,
                  scaleEnabled: true,
                  boundaryMargin: const EdgeInsets.all(50),
                  clipBehavior: Clip.hardEdge,
                  child: Listener(
                    onPointerDown: (_) {
                      _pointerCount++;

                      if (_pointerCount > 1) {
                        setState(() {
                          _isMultiTouch = true;
                          _pickerPosition = null;
                        });
                      }
                    },
                    onPointerUp: (_) {
                      _pointerCount--;

                      if (_pointerCount <= 1) {
                        _isMultiTouch = false;
                      }
                    },
                    child: GestureDetector(
                      onTapUp: _handleTap,
                      child: Stack(
                        children: [
                          Image.memory(
                            key: widget.imageKey,
                            widget.imageState.previewBytes,
                            width: stageWidth,
                            height: stageHeight,
                            fit: BoxFit.fill,
                          ),
                          if (_pickerPosition != null &&
                              widget.imageState.selectedColor != null)
                            Positioned(
                              left: _pickerPosition!.dx - 17,
                              top: _pickerPosition!.dy - 17,
                              child: IgnorePointer(
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  padding: const EdgeInsets.all(3),
                                  color: Colors.black,
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    padding: const EdgeInsets.all(2),
                                    color: Colors.white,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: widget
                                            .imageState.selectedColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              AppLocalizations.of(context).paletteZoomHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: metro.inkSecondary,
              ),
            ),
          ],
        );
      },
    );
  }
}
