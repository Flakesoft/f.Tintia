import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// The picked image, shown large enough to tap colors from.
///
/// Zoom and pan are done with plain layout only: pinch scales a
/// `Positioned` image inside a clipped viewport stack. There are no
/// transform widgets, no containers and no InteractiveViewer around
/// the image — those layers made the preview paint blank gray on
/// Windows, while the bare explicit-size image paints correctly.
class ImageViewer extends StatefulWidget {
  final ImageState imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;

  /// Called with the tapped point in image-local coordinates.
  final ValueChanged<Offset> onTap;

  /// Maximum height of the stage. Defaults to 55% of screen height.
  final double? maxHeight;

  /// Normalized (0..1) marker position imposed from outside, used to
  /// restore the marker after an undo or a relaunch. A fresh tap in
  /// the viewer takes over until this value changes again.
  final Offset? externalMarkerNormalized;

  const ImageViewer({
    super.key,
    required this.imageState,
    required this.imageKey,
    required this.transformationController,
    required this.onTap,
    this.maxHeight,
    this.externalMarkerNormalized,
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

    // The parent imposed a new marker (undo/restore): drop the local
    // one so the build derives the marker from the external position.
    if (widget.externalMarkerNormalized != oldWidget.externalMarkerNormalized) {
      _markerPosition = null;
    }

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

    // Detector coordinates are viewport coordinates; subtracting the
    // pan offset lands in the scaled image's coordinate space, which
    // is what the caller's render-box mapping expects.
    final local = details.localPosition - _translation;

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
    double viewportWidth,
    double viewportHeight,
    double baseWidth,
    double baseHeight,
  ) {
    if (details.pointerCount > 1) {
      _isMultiTouch = true;
      _markerPosition = null;
    }

    final newScale = (_startScale * details.scale).clamp(0.8, 5.0);
    final ratio = newScale / _startScale;
    var newTranslation = details.localFocalPoint -
        (_startFocalPoint - _startTranslation) * ratio;

    // The pivot for zoom is the stage origin: keep the scaled image
    // reachable inside the viewport with a 50px margin.
    const margin = 50.0;
    final scaledWidth = baseWidth * newScale;
    final scaledHeight = baseHeight * newScale;
    newTranslation = Offset(
      newTranslation.dx.clamp(margin - scaledWidth, viewportWidth - margin),
      newTranslation.dy.clamp(margin - scaledHeight, viewportHeight - margin),
    );

    setState(() {
      _scale = newScale;
      _translation = newTranslation;
    });
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _isMultiTouch = false;
  }

  /// Mouse wheel zoom, anchored at the cursor like in photo viewers.
  void _handlePointerSignal(
    PointerSignalEvent event,
    double viewportWidth,
    double viewportHeight,
  ) {
    if (event is! PointerScrollEvent) {
      return;
    }

    final deltaY = event.scrollDelta.dy;
    if (deltaY == 0) {
      return;
    }

    final oldScale = _scale;
    final newScale = (oldScale * math.exp(-deltaY * 0.0015)).clamp(0.8, 5.0);
    if (newScale == oldScale) {
      return;
    }

    final ratio = newScale / oldScale;
    final cursor = event.localPosition;
    var newTranslation = cursor - (cursor - _translation) * ratio;

    const margin = 50.0;
    final scaledWidth = viewportWidth * newScale;
    final scaledHeight = viewportHeight * newScale;
    newTranslation = Offset(
      newTranslation.dx.clamp(margin - scaledWidth, viewportWidth - margin),
      newTranslation.dy.clamp(margin - scaledHeight, viewportHeight - margin),
    );

    setState(() {
      _scale = newScale;
      _translation = newTranslation;
      _markerPosition = null;
    });
  }

  Widget _buildImageError(BuildContext context, Object error) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Container(
      color: metro.subtle,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Text(
        '$error\n${widget.imageState.previewBytes.length} bytes',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: metro.inkSecondary,
        ),
      ),
    );
  }

  Widget _buildMarker(Offset position, double scale) {
    final markerSize = 34 * scale;
    final half = markerSize / 2;

    return Positioned(
      left: position.dx - half,
      top: position.dy - half,
      child: IgnorePointer(
        child: _PulsingMarker(
          color: widget.imageState.selectedColor!,
          scale: scale,
        ),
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
        final maxStageHeight =
            widget.maxHeight ?? MediaQuery.of(context).size.height * 0.55;

        final aspect =
            widget.imageState.image.width / widget.imageState.image.height;
        var baseWidth = availableWidth;
        var baseHeight = baseWidth / aspect;
        if (baseHeight > maxStageHeight) {
          baseHeight = maxStageHeight;
          baseWidth = baseHeight * aspect;
        }

        final scaledWidth = baseWidth * _scale;
        final scaledHeight = baseHeight * _scale;

        final effectiveMarker = _markerPosition ??
            (widget.externalMarkerNormalized == null
                ? null
                : Offset(
                    widget.externalMarkerNormalized!.dx * scaledWidth,
                    widget.externalMarkerNormalized!.dy * scaledHeight,
                  ));

        return Column(
          children: [
            SizedBox(
              width: baseWidth,
              height: baseHeight,
              child: Listener(
                onPointerSignal: (event) => _handlePointerSignal(
                  event,
                  baseWidth,
                  baseHeight,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _handleTap,
                  onDoubleTap: () {
                    setState(() {
                      _scale = 1;
                      _translation = Offset.zero;
                      _markerPosition = null;
                    });
                  },
                  onScaleStart: _handleScaleStart,
                  onScaleUpdate: (details) => _handleScaleUpdate(
                    details,
                    baseWidth,
                    baseHeight,
                    baseWidth,
                    baseHeight,
                  ),
                  onScaleEnd: _handleScaleEnd,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        left: _translation.dx,
                        top: _translation.dy,
                        child: SizedBox(
                          width: scaledWidth,
                          height: scaledHeight,
                          child: Stack(
                            children: [
                              Image.memory(
                                key: widget.imageKey,
                                widget.imageState.previewBytes,
                                width: scaledWidth,
                                height: scaledHeight,
                                fit: BoxFit.fill,
                                errorBuilder: (context, error, stackTrace) =>
                                    _buildImageError(context, error),
                              ),
                              if (effectiveMarker != null &&
                                  widget.imageState.selectedColor != null)
                                _buildMarker(effectiveMarker, _scale),
                            ],
                          ),
                        ),
                      ),
                    ],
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
            Text(
              '${widget.imageState.image.width} × ${widget.imageState.image.height}',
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

/// The square picker marker, gently pulsing so the picked point stays
/// visible while zoomed in.
class _PulsingMarker extends StatefulWidget {
  final Color color;
  final double scale;

  const _PulsingMarker({required this.color, required this.scale});

  @override
  State<_PulsingMarker> createState() => _PulsingMarkerState();
}

class _PulsingMarkerState extends State<_PulsingMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    final markerSize = 34 * scale;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final factor = 0.94 + 0.12 * _controller.value;
        return Transform.scale(
          scale: factor,
          alignment: Alignment.center,
          child: child,
        );
      },
      child: Container(
        width: markerSize,
        height: markerSize,
        padding: EdgeInsets.all(3 * scale),
        color: Colors.black,
        child: Container(
          width: 28 * scale,
          height: 28 * scale,
          padding: EdgeInsets.all(2 * scale),
          color: Colors.white,
          child: DecoratedBox(
            decoration: BoxDecoration(color: widget.color),
          ),
        ),
      ),
    );
  }
}
