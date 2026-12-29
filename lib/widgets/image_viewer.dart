import 'package:material_ui/material_ui.dart';

import '../models/image_state.dart';
import '../theme/metro_theme.dart';

/// The picked image, shown large enough to tap colors from.
///
/// Deliberately minimal: an explicit-size stage, a tap detector, and
/// the image painted into it. No zoom transforms in this build — see
/// git history for the pan/zoom implementation that will be restored
/// on top of this once painting is verified.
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

  void _handleTap(TapUpDetails details) {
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

  @override
  Widget build(BuildContext context) {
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

        return SizedBox(
          width: stageWidth,
          height: stageHeight,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _handleTap,
            child: Stack(
              children: [
                Image.memory(
                  key: widget.imageKey,
                  widget.imageState.previewBytes,
                  width: stageWidth,
                  height: stageHeight,
                  fit: BoxFit.fill,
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
                              color: widget.imageState.selectedColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
