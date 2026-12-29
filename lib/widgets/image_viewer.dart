import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// The picked image, shown large enough to tap colors from.
///
/// The preview bytes are decoded with the `image` package in an
/// isolate and uploaded as raw pixels (`decodeImageFromPixels`), then
/// painted with [RawImage] at an explicitly fitted stage size. This
/// deliberately bypasses the engine's PNG codec and the `Image` widget
/// stream, neither of which can be trusted to paint in this layout.
/// Zoom/pan apply a plain scale/translate transform, and taps convert
/// through the image's own render box.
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

  ui.Image? _decodedImage;
  Object? _decodeError;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadPixels();
  }

  @override
  void didUpdateWidget(covariant ImageViewer oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.imageState.path != widget.imageState.path) {
      _scale = 1;
      _translation = Offset.zero;
      _markerPosition = null;
      _isMultiTouch = false;
      _loadPixels();
    }
  }

  Future<void> _loadPixels() async {
    final generation = ++_loadGeneration;
    final bytes = widget.imageState.previewBytes;

    // No setState here: initState/didUpdateWidget already schedule a
    // build for this frame.
    _decodeError = null;

    try {
      // Extract RGBA pixels off the UI isolate. This is the same decode
      // the palette extraction already relies on successfully.
      final (pixels, width, height) = await Isolate.run(() {
        final decoded = img.decodeImage(bytes);
        if (decoded == null) {
          throw const FormatException('could not decode image bytes');
        }

        final rgba = Uint8List(decoded.width * decoded.height * 4);
        for (var y = 0; y < decoded.height; y++) {
          for (var x = 0; x < decoded.width; x++) {
            final pixel = decoded.getPixel(x, y);
            final offset = (y * decoded.width + x) * 4;
            rgba[offset] = pixel.r.toInt();
            rgba[offset + 1] = pixel.g.toInt();
            rgba[offset + 2] = pixel.b.toInt();
            rgba[offset + 3] = pixel.a.toInt();
          }
        }

        return (rgba, decoded.width, decoded.height);
      });

      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        pixels,
        width,
        height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      final image = await completer.future;

      if (!mounted || generation != _loadGeneration) {
        image.dispose();
        return;
      }

      final previous = _decodedImage;
      setState(() {
        _decodedImage = image;
        _decodeError = null;
      });
      previous?.dispose();
    } catch (error) {
      if (!mounted || generation != _loadGeneration) {
        return;
      }

      setState(() {
        _decodeError = error;
      });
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

  Widget _buildPlaceholder(String message) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Container(
      color: metro.subtle,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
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
  void dispose() {
    _decodedImage?.dispose();
    super.dispose();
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

        final Widget stageContent;
        if (_decodedImage != null) {
          stageContent = RawImage(
            key: widget.imageKey,
            image: _decodedImage,
            width: stageWidth,
            height: stageHeight,
            fit: BoxFit.fill,
          );
        } else if (_decodeError != null) {
          stageContent = _buildPlaceholder('$_decodeError');
        } else {
          stageContent = _buildPlaceholder(
            AppLocalizations.of(context).loadingImage,
          );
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
                          stageContent,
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
