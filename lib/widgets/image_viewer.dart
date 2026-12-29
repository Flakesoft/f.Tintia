import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// The zoomable image used for color picking.
///
/// This is the original shipped implementation: a capped-size black
/// viewport, an [InteractiveViewer], and a tap detector around the
/// image stack. Keeping this exact sizing behavior matters — the image
/// is laid out by the viewer itself rather than by explicit stage
/// dimensions.
class ImageViewer extends StatefulWidget {
  final ImageState imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;
  final Function(TapUpDetails) onTap;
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

    setState(() {
      _pickerPosition = details.localPosition;
    });

    widget.onTap(details);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.of(context).size.width;

        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : screenWidth * 0.9;

        final preferredWidth =
            screenWidth > 700 ? 600.0 : availableWidth * 0.9;

        final maxImageWidth =
            preferredWidth < availableWidth ? preferredWidth : availableWidth;

        final maxImageHeight = widget.maxHeight ??
            MediaQuery.of(context).size.height * 0.55;

        return Column(
          children: [
            SizedBox(
              width: maxImageWidth,
              height: maxImageHeight,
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
                            fit: BoxFit.contain,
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
