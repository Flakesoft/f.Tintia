import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// Displays the picked image large enough to tap colors from.
///
/// The stage is sized explicitly from the image's aspect ratio and the
/// image is painted at exactly that size. Zoom and pan are handled
/// directly with a scale/translation transform around the image stack,
/// and taps are converted back into image coordinates with the same
/// transform, so display and picking always agree.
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
  Offset? _markerPosition;

  bool _isMultiTouch = false;

  double _scale = 1;
  Offset _translation = Offset.zero;

  double _startScale = 1;
  Offset _startTranslation = Offset.zero;
  Offset _startFocalPoint = Offset.zero;

  @override
  void didUpdateWidget(covariant ImageViewer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.imageState.path != widget.imageState.path) {
      _scale = 1;
      _translation = Offset.zero;
      _markerPosition = null;
      _isMultiTouch = false;
    }
  }

  void _handleTap(TapUpDetails details) {
    if (_isMultiTouch) {
      return;
    }

    final imageLocal = Offset(
      (details.localPosition.dx - _translation.dx) / _scale,
      (details.localPosition.dy - _translation.dy) / _scale,
    );

    setState(() {
      _markerPosition = imageLocal;
    });

    widget.onTap(imageLocal);
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _startTranslation = _translation;
    _startFocalPoint = details.localFocalPoint;
    _isMultiTouch = details.pointerCount > 1;

    if (_isMultiTouch) {
      setState(() {
        _markerPosition = null;
      });
    }
  }

  void _handleScaleUpdate(
    ScaleUpdateDetails details,
    double stageWidth,
    double stageHeight,
  ) {
    if (details.pointerCount > 1) {
      _isMultiTouch = true;
    }

    final newScale = (_startScale * details.scale).clamp(0.8, 5.0);
    final ratio = newScale / _startScale;
    var newTranslation = details.localFocalPoint -
        (_startFocalPoint - _startTranslation) * ratio;

    // Keep at least part of the image reachable inside the stage.
    const margin = 50.0;
    final scaledWidth = stageWidth * newScale;
    final scaledHeight = stageHeight * newScale;
    newTranslation = Offset(
      newTranslation.dx.clamp(
        margin - scaledWidth,
        stageWidth - margin,
      ),
      newTranslation.dy.clamp(
        margin - scaledHeight,
        stageHeight - margin,
      ),
    );

    setState(() {
      _scale = newScale;
      _translation = newTranslation;
    });
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _isMultiTouch = false;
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
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _handleTap,
                  onScaleStart: _handleScaleStart,
                  onScaleUpdate: (details) => _handleScaleUpdate(
                    details,
                    stageWidth,
                    stageHeight,
                  ),
                  onScaleEnd: _handleScaleEnd,
                  child: Transform.translate(
                    offset: _translation,
                    child: Transform.scale(
                      scale: _scale,
                      origin: Offset.zero,
                      child: Stack(
                        children: [
                          Image.memory(
                            key: widget.imageKey,
                            widget.imageState.previewBytes,
                            width: stageWidth,
                            height: stageHeight,
                            fit: BoxFit.fill,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: metro.subtle,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  size: 48,
                                  color: metro.inkSecondary,
                                ),
                              );
                            },
                          ),
                          if (_markerPosition != null &&
                              widget.imageState.selectedColor != null)
                            Positioned(
                              left: _markerPosition!.dx - 17,
                              top: _markerPosition!.dy - 17,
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
