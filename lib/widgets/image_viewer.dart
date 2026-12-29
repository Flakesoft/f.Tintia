import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// The picked image, shown large enough to tap colors from.
///
/// Rebuilt from scratch around an explicit stage: the image is painted
/// at exactly the stage size (fitted from its true aspect ratio), zoom
/// and pan apply a plain scale/translate transform around it, and taps
/// are converted into image coordinates through the image's own render
/// box. Nothing in the tree relies on implicit sizing.
class ImageViewer extends StatefulWidget {
  final ImageState imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;

  /// Called with the tapped point in image-local coordinates.
  final ValueChanged<Offset> onTap;

  /// Maximum height of the stage. Defaults to 55% of screen height.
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

    final renderBox =
        widget.imageKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      return;
    }

    // Through every ancestor transform (zoom/pan included) into the
    // image's own coordinate space.
    final local = renderBox.globalToLocal(details.globalPosition);

    setState(() {
      _markerPosition = local;
    });

    widget.onTap(local);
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
    var newTranslation =
        details.localFocalPoint - (_startFocalPoint - _startTranslation) * ratio;

    const margin = 50.0;
    final scaledWidth = stageWidth * newScale;
    final scaledHeight = stageHeight * newScale;
    newTranslation = Offset(
      newTranslation.dx.clamp(margin - scaledWidth, stageWidth - margin),
      newTranslation.dy.clamp(margin - scaledHeight, stageHeight - margin),
    );

    setState(() {
      _scale = newScale;
      _translation = newTranslation;
    });
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _isMultiTouch = false;
  }

  Widget _buildImageError(BuildContext context, Object error) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Container(
      color: metro.subtle,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 48,
            color: metro.inkSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.imageState.previewBytes.length} bytes',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
        ],
      ),
    );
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
                            frameBuilder: (
                              context,
                              child,
                              frame,
                              synchronousCall,
                            ) {
                              if (frame != null || synchronousCall) {
                                return child;
                              }
                              return _buildImageError(
                                context,
                                'waiting for first frame',
                              );
                            },
                            errorBuilder: (context, error, stackTrace) =>
                                _buildImageError(context, error),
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
