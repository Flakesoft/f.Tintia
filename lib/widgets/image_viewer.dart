import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';
import 'metro_feather.dart';

/// Displays the picked image large enough to tap colors from.
///
/// The image is fitted into an explicit stage sized from its true
/// aspect ratio. Taps are handled by a detector outside the zoom
/// viewer and converted into the image's own coordinate space through
/// its render box, so picking stays pixel-accurate at any zoom or pan.
class ImageViewer extends StatefulWidget {
  final ImageState imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;

  /// Called with the tapped point in image-local coordinates.
  final ValueChanged<Offset> onTap;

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

    // Convert the tap through the image's own transform (zoom/pan
    // included) into image-local coordinates.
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
        final viewportWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width * 0.9;
        final viewportHeight = widget.maxHeight ??
            MediaQuery.of(context).size.height * 0.55;

        final aspect =
            widget.imageState.image.width / widget.imageState.image.height;
        var stageWidth = viewportWidth;
        var stageHeight = stageWidth / aspect;
        if (stageHeight > viewportHeight) {
          stageHeight = viewportHeight;
          stageWidth = stageHeight * aspect;
        }

        return Column(
          children: [
            Container(
              width: viewportWidth,
              height: viewportHeight,
              color: const Color(0xFF000000),
              clipBehavior: Clip.hardEdge,
              alignment: Alignment.center,
              child: MetroFeather(
                index: 0,
                child: SizedBox(
                  width: stageWidth,
                  height: stageHeight,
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
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _handleTap,
                      child: InteractiveViewer(
                        transformationController:
                            widget.transformationController,
                        minScale: 0.8,
                        maxScale: 5.0,
                        panEnabled: true,
                        scaleEnabled: true,
                        boundaryMargin: const EdgeInsets.all(50),
                        clipBehavior: Clip.hardEdge,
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
