import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../models/image_state.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'metro_slider.dart';

/// The picked image, shown large enough to tap colors from.
///
/// All pointer interaction runs through ONE explicit state machine fed
/// by raw `Listener` pointer events (down/move/up/cancel by pointer
/// id). Tap, pan, pinch, press-and-hold eyedropper, and double-tap
/// reset are states of that machine — no competing gesture recognizers
/// can disagree about position or timing, which is what made previous
/// eyedropper attempts imprecise.
///
/// Zoom/pan are plain layout (a `Positioned` image at scaled size in a
/// clipped viewport stack): no transform widgets, no containers and no
/// InteractiveViewer around the image — those layers made the preview
/// paint blank gray on Windows, while the bare explicit-size image
/// paints correctly.
class ImageViewer extends StatefulWidget {
  final ImageState imageState;
  final GlobalKey imageKey;
  final TransformationController transformationController;

  /// Called with the tapped point in scaled-image coordinates.
  final ValueChanged<Offset> onTap;

  /// Called for eyedropper/keyboard commits, which must pick the exact
  /// pixel (no area averaging). Falls back to [onTap] when null.
  final ValueChanged<Offset>? onTapExact;

  /// Called with a point in the compare image's coordinates.
  final ValueChanged<Offset>? onTapCompare;

  /// Maximum height of the stage. Defaults to 55% of screen height.
  final double? maxHeight;

  /// Normalized (0..1) marker position imposed from outside, used to
  /// restore the marker after an undo or a relaunch. A fresh tap in
  /// the viewer takes over until this value changes again.
  final Offset? externalMarkerNormalized;

  /// Crop mode: dragging draws a crop rectangle instead of panning.
  final bool cropMode;
  final ValueChanged<Rect>? onCropApplied;
  final VoidCallback? onCropCancelled;

  /// Show the brightness/contrast/saturation panel.
  final bool showAdjustments;
  final ValueChanged<(double, double, double)>? onApplyAdjustments;

  /// Second image for compare mode (split view, zoom disabled).
  final Uint8List? comparePreviewBytes;
  final GlobalKey? compareImageKey;
  final Size? compareImageSize;

  /// When true, a one-finger drag immediately drags the eyedropper
  /// instead of panning (no press-and-hold needed).
  final bool dragPickMode;

  /// Open each new image at actual pixel size instead of fitted.
  final bool zoomTo100OnOpen;

  const ImageViewer({
    super.key,
    required this.imageState,
    required this.imageKey,
    required this.transformationController,
    required this.onTap,
    this.onTapExact,
    this.onTapCompare,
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
    this.dragPickMode = false,
    this.zoomTo100OnOpen = false,
  });

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends State<ImageViewer> {
  // ----- unified pointer state machine -----
  final Map<int, Offset> _pointers = {};
  bool _maybeTap = false;
  bool _panning = false;
  bool _pinching = false;
  bool _eyedropperActive = false;
  bool _eyedropperCandidate = false;
  bool _uiHandledGesture = false;
  Offset _downPos = Offset.zero;
  DateTime _downAt = DateTime.now();
  Offset _lastPanPos = Offset.zero;
  double _pinchStartDist = 0;
  double _pinchStartScale = 1;
  Offset _pinchStartMid = Offset.zero;
  Offset _pinchStartTranslation = Offset.zero;
  Offset? _lastTapPos;
  DateTime? _lastTapAt;
  Timer? _eyedropperTimer;

  // ----- image / marker state -----
  Offset? _markerPosition;
  bool _markerFromCompare = false;
  Offset? _hoverLocal;
  Offset _pointerStagePos = Offset.zero;
  Offset? _livePick;

  double _scale = 1;
  Offset _translation = Offset.zero;

  // Keyboard crosshair.
  final FocusNode _focusNode = FocusNode();
  bool _keyboardActive = false;
  Offset _kbdNorm = const Offset(0.5, 0.5);

  // Crop draft (viewport coordinates).
  Offset? _cropStart;
  Offset? _cropCurrent;

  // Compare split (0..1 of stage width).
  double _compareSplit = 0.5;
  Rect? _mainFitRect;
  Rect? _compareFitRect;
  final GlobalKey _viewportKey = GlobalKey();

  // Last computed stage sizes, for handlers without layout context.
  Size _lastBaseSize = Size.zero;
  Size _lastScaledSize = Size.zero;
  bool _zoomInitDone = false;

  // Pending adjustment deltas (-1..1) while the panel is open.
  double _pendBrightness = 0;
  double _pendContrast = 0;
  double _pendSaturation = 0;

  bool get _compareOn => widget.comparePreviewBytes != null;

  @override
  void didUpdateWidget(covariant ImageViewer oldWidget) {
    super.didUpdateWidget(oldWidget);

    // The parent imposed a new marker (undo/restore): drop the local
    // one so the build derives the marker from the external position.
    if (widget.externalMarkerNormalized != oldWidget.externalMarkerNormalized) {
      _markerPosition = null;
      _markerFromCompare = false;
    }

    final imageChanged = oldWidget.imageState.path != widget.imageState.path ||
        !identical(
          oldWidget.imageState.previewBytes,
          widget.imageState.previewBytes,
        );
    if (imageChanged) {
      _scale = 1;
      _translation = Offset.zero;
      _markerPosition = null;
      _markerFromCompare = false;
      _keyboardActive = false;
      _eyedropperActive = false;
      _livePick = null;
      _zoomInitDone = false;
    }

    if (!oldWidget.cropMode && widget.cropMode) {
      _cropStart = null;
      _cropCurrent = null;
    }
    if (oldWidget.cropMode && !widget.cropMode) {
      _cropStart = null;
      _cropCurrent = null;
    }

    if (!oldWidget.showAdjustments && widget.showAdjustments) {
      _pendBrightness = 0;
      _pendContrast = 0;
      _pendSaturation = 0;
    }

    if (oldWidget.comparePreviewBytes == null &&
        widget.comparePreviewBytes != null) {
      _scale = 1;
      _translation = Offset.zero;
      _markerPosition = null;
      _markerFromCompare = false;
      _keyboardActive = false;
      _eyedropperActive = false;
      _livePick = null;
    }
  }

  @override
  void dispose() {
    _eyedropperTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  // ----- picking -----

  void _commitPick(
    Offset scaledLocal, {
    bool fromCompare = false,
    bool fromKeyboard = false,
    bool exact = false,
  }) {
    _markerFromCompare = fromCompare;
    if (!fromKeyboard) {
      _keyboardActive = false;
    }

    setState(() {
      _markerPosition = scaledLocal;
    });

    if (fromCompare) {
      widget.onTapCompare?.call(scaledLocal);
    } else if (exact) {
      (widget.onTapExact ?? widget.onTap)(scaledLocal);
    } else {
      widget.onTap(scaledLocal);
    }
  }

  void _activateEyedropper(Offset stagePos) {
    setState(() {
      _eyedropperActive = true;
      _maybeTap = false;
      _livePick = stagePos - _translation;
      _markerPosition = _livePick;
    });
  }

  Offset _clampTranslation(Offset translation, double scale) {
    const margin = 50.0;
    final scaledWidth = _lastBaseSize.width * scale;
    final scaledHeight = _lastBaseSize.height * scale;
    return Offset(
      translation.dx.clamp(
        margin - scaledWidth,
        _lastBaseSize.width - margin,
      ),
      translation.dy.clamp(
        margin - scaledHeight,
        _lastBaseSize.height - margin,
      ),
    );
  }

  // ----- pointer events (single source of truth) -----

  void _handlePointerDown(PointerDownEvent event) {
    _focusNode.requestFocus();
    _pointers[event.pointer] = event.localPosition;
    _pointerStagePos = event.localPosition;

    if (widget.cropMode) {
      if (_pointers.length == 1) {
        setState(() {
          _cropStart = event.localPosition;
          _cropCurrent = event.localPosition;
        });
      }
      return;
    }

    if (_compareOn) {
      if (_pointers.length == 1) {
        _downPos = event.localPosition;
        _downAt = DateTime.now();
        _maybeTap = true;
      }
      return;
    }

    if (_pointers.length == 1) {
      _downPos = event.localPosition;
      _downAt = DateTime.now();
      _maybeTap = true;
      _panning = false;
      _pinching = false;
      _eyedropperActive = false;
      _livePick = null;

      if (widget.dragPickMode) {
        _activateEyedropper(event.localPosition);
        return;
      }

      _eyedropperCandidate = true;
      _eyedropperTimer?.cancel();
      _eyedropperTimer = Timer(const Duration(milliseconds: 250), () {
        if (mounted &&
            _pointers.length == 1 &&
            _eyedropperCandidate &&
            (_pointerStagePos - _downPos).distance < 6) {
          _activateEyedropper(_pointerStagePos);
        }
      });
      return;
    }

    if (_pointers.length == 2) {
      _maybeTap = false;
      _eyedropperCandidate = false;
      _eyedropperTimer?.cancel();

      final points = _pointers.values.toList();
      _pinching = true;
      _pinchStartDist = (points[0] - points[1]).distance;
      _pinchStartScale = _scale;
      _pinchStartMid = (points[0] + points[1]) / 2;
      _pinchStartTranslation = _translation;

      setState(() {
        _eyedropperActive = false;
        _livePick = null;
        _markerPosition = null;
        _keyboardActive = false;
      });
    }
  }

  void _handlePointerMove(PointerMoveEvent event) {
    _pointers[event.pointer] = event.localPosition;
    _pointerStagePos = event.localPosition;

    if (_uiHandledGesture) {
      return;
    }

    if (widget.cropMode) {
      if (_pointers.length == 1) {
        setState(() {
          _cropCurrent = event.localPosition;
        });
      }
      return;
    }

    if (_compareOn) {
      if (_maybeTap && (event.localPosition - _downPos).distance > 12) {
        _maybeTap = false;
      }
      return;
    }

    if (_pinching && _pointers.length >= 2) {
      final points = _pointers.values.toList();
      final distance = (points[0] - points[1]).distance;
      final mid = (points[0] + points[1]) / 2;
      if (_pinchStartDist <= 0) {
        return;
      }
      final newScale =
          (_pinchStartScale * distance / _pinchStartDist).clamp(0.8, 5.0);
      final ratio = newScale / _pinchStartScale;
      final newTranslation = _clampTranslation(
        mid - (_pinchStartMid - _pinchStartTranslation) * ratio,
        newScale,
      );
      setState(() {
        _scale = newScale;
        _translation = newTranslation;
      });
      return;
    }

    if (_eyedropperActive) {
      final live = event.localPosition - _translation;
      setState(() {
        _livePick = live;
        _markerPosition = live;
      });
      return;
    }

    if (_panning) {
      final delta = event.localPosition - _lastPanPos;
      _lastPanPos = event.localPosition;
      setState(() {
        _translation = _clampTranslation(_translation + delta, _scale);
      });
      return;
    }

    if (_maybeTap) {
      if ((event.localPosition - _downPos).distance > 12) {
        // Genuine drag: become a pan, cancel tap/eyedropper candidacy.
        _maybeTap = false;
        _eyedropperCandidate = false;
        _eyedropperTimer?.cancel();
        _panning = true;
        _lastPanPos = event.localPosition;
      } else if (DateTime.now().difference(_downAt) >=
          const Duration(milliseconds: 250)) {
        _activateEyedropper(event.localPosition);
      }
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    _pointers.remove(event.pointer);
    _pointerStagePos = event.localPosition;

    final uiHandled = _uiHandledGesture;
    _uiHandledGesture = false;
    if (uiHandled) {
      if (_pointers.isEmpty) {
        _maybeTap = false;
        _panning = false;
        _pinching = false;
        _eyedropperCandidate = false;
        _eyedropperTimer?.cancel();
      }
      return;
    }

    if (widget.cropMode) {
      if (_pointers.isEmpty) {
        _finishCrop();
      }
      return;
    }

    if (_compareOn) {
      if (_pointers.isEmpty &&
          _maybeTap &&
          (event.localPosition - _downPos).distance < 12 &&
          DateTime.now().difference(_downAt) <
              const Duration(milliseconds: 400)) {
        _maybeTap = false;
        _handleCompareTap(event.localPosition);
      } else {
        _maybeTap = false;
      }
      return;
    }

    if (_pinching) {
      if (_pointers.length < 2) {
        _pinching = false;
      }
      return;
    }

    if (_eyedropperActive) {
      _eyedropperActive = false;
      _livePick = null;
      // Commit at the exact release position, pixel-perfect (no area
      // averaging) — the same pixel the loupe center is showing.
      _commitPick(event.localPosition - _translation, exact: true);
      return;
    }

    if (_maybeTap && _pointers.isEmpty) {
      _maybeTap = false;
      final isDoubleTap = _lastTapAt != null &&
          DateTime.now().difference(_lastTapAt!) <
              const Duration(milliseconds: 300) &&
          _lastTapPos != null &&
          (event.localPosition - _lastTapPos!).distance < 24;
      _lastTapAt = DateTime.now();
      _lastTapPos = event.localPosition;

      if (isDoubleTap) {
        setState(() {
          _scale = 1;
          _translation = Offset.zero;
          _markerPosition = null;
          _keyboardActive = false;
        });
        return;
      }

      _commitPick(event.localPosition - _translation);
      return;
    }

    if (_pointers.isEmpty) {
      _panning = false;
    }
  }

  void _handleCompareTap(Offset stageLocal) {
    final splitX = _compareSplit * _lastBaseSize.width;
    if (stageLocal.dx < splitX) {
      final rect = _mainFitRect;
      if (rect == null) {
        return;
      }
      _commitPick(stageLocal - rect.topLeft);
    } else {
      final rect = _compareFitRect;
      if (rect == null) {
        return;
      }
      _commitPick(stageLocal - rect.topLeft, fromCompare: true);
    }
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    _pointers.clear();
    _eyedropperTimer?.cancel();
    _maybeTap = false;
    _panning = false;
    _pinching = false;
    _eyedropperCandidate = false;
    _uiHandledGesture = false;

    if (widget.cropMode) {
      _cropStart = null;
      _cropCurrent = null;
      widget.onCropCancelled?.call();
      return;
    }

    if (_eyedropperActive || _livePick != null) {
      setState(() {
        _eyedropperActive = false;
        _livePick = null;
        _markerPosition = null;
      });
    }
  }

  void _finishCrop() {
    final start = _cropStart;
    final current = _cropCurrent;
    _cropStart = null;
    _cropCurrent = null;

    if (start == null || current == null || _lastBaseSize.width <= 0) {
      widget.onCropCancelled?.call();
      return;
    }

    final stageRect = Rect.fromPoints(start, current);
    if (stageRect.width < 8 || stageRect.height < 8) {
      widget.onCropCancelled?.call();
      return;
    }

    Offset toNorm(Offset point) => Offset(
          ((point.dx - _translation.dx) / _scale) / _lastBaseSize.width,
          ((point.dy - _translation.dy) / _scale) / _lastBaseSize.height,
        );

    final rawNorm = Rect.fromPoints(
      toNorm(stageRect.topLeft),
      toNorm(stageRect.bottomRight),
    );
    final norm = Rect.fromLTRB(
      rawNorm.left.clamp(0.0, 1.0),
      rawNorm.top.clamp(0.0, 1.0),
      rawNorm.right.clamp(0.0, 1.0),
      rawNorm.bottom.clamp(0.0, 1.0),
    );

    widget.onCropApplied?.call(norm);
  }

  void _zoomAtPoint(
    Offset point,
    double factor,
    double viewportWidth,
    double viewportHeight,
  ) {
    final oldScale = _scale;
    final newScale = (oldScale * factor).clamp(0.8, 5.0);
    if (newScale == oldScale) {
      return;
    }

    final ratio = newScale / oldScale;
    var newTranslation = point - (point - _translation) * ratio;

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
      _keyboardActive = false;
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (widget.cropMode || _compareOn) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final step = HardwareKeyboard.instance.isShiftPressed ? 0.1 : 0.01;
    var norm = _kbdNorm;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        norm = Offset((norm.dx - step).clamp(0.0, 1.0), norm.dy);
      case LogicalKeyboardKey.arrowRight:
        norm = Offset((norm.dx + step).clamp(0.0, 1.0), norm.dy);
      case LogicalKeyboardKey.arrowUp:
        norm = Offset(norm.dx, (norm.dy - step).clamp(0.0, 1.0));
      case LogicalKeyboardKey.arrowDown:
        norm = Offset(norm.dx, (norm.dy + step).clamp(0.0, 1.0));
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.numpadEnter:
      case LogicalKeyboardKey.space:
        final size = _lastScaledSize;
        if (size.width > 0) {
          _commitPick(
            Offset(norm.dx * size.width, norm.dy * size.height),
            fromKeyboard: true,
            exact: true,
          );
          setState(() {
            _keyboardActive = true;
          });
        }
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }

    setState(() {
      _kbdNorm = norm;
      _keyboardActive = true;
    });
    return KeyEventResult.handled;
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
    if (widget.cropMode || _compareOn) {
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
      _keyboardActive = false;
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

  Widget _buildMarker(Offset position, double scale, Color color) {
    final markerSize = 34 * scale;
    final half = markerSize / 2;

    return Positioned(
      left: position.dx - half,
      top: position.dy - half,
      child: IgnorePointer(
        child: _PulsingMarker(color: color, scale: scale),
      ),
    );
  }

  Widget _buildZoomButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTapDown: (_) {
        _uiHandledGesture = true;
      },
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        color: Colors.black,
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  Widget _buildCropOverlay(double baseWidth, double baseHeight) {
    final metro = MetroColors.of(context);
    final rect = (_cropStart != null && _cropCurrent != null)
        ? Rect.fromPoints(_cropStart!, _cropCurrent!)
        : Offset.zero & Size(baseWidth, baseHeight);

    Widget dimBox(double left, double top, double width, double height) {
      if (width <= 0 || height <= 0) {
        return const SizedBox.shrink();
      }
      return Positioned(
        left: left,
        top: top,
        width: width,
        height: height,
        child: ColoredBox(color: Colors.black.withValues(alpha: 0.55)),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        dimBox(0, 0, rect.left, baseHeight),
        dimBox(rect.right, 0, baseWidth - rect.right, baseHeight),
        dimBox(rect.left, 0, rect.width, rect.top),
        dimBox(rect.left, rect.bottom, rect.width, baseHeight - rect.bottom),
        Positioned.fromRect(
          rect: rect,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: metro.accent, width: 2),
            ),
            child: Stack(
              children: [
                for (final fraction in [1 / 3, 2 / 3]) ...[
                  Positioned(
                    left: rect.width * fraction - 0.5,
                    top: 0,
                    bottom: 0,
                    width: 1,
                    child: ColoredBox(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                  Positioned(
                    top: rect.height * fraction - 0.5,
                    left: 0,
                    right: 0,
                    height: 1,
                    child: ColoredBox(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 8,
          child: Row(
            children: [
              GestureDetector(
                onTapDown: (_) {
                  _uiHandledGesture = true;
                },
                onTap: _finishCrop,
                child: Container(
                  width: 44,
                  height: 44,
                  color: metro.accent,
                  child: Icon(Icons.check, color: metro.onAccent, size: 24),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTapDown: (_) {
                  _uiHandledGesture = true;
                },
                onTap: () {
                  setState(() {
                    _cropStart = null;
                    _cropCurrent = null;
                  });
                  widget.onCropCancelled?.call();
                },
                child: Container(
                  width: 44,
                  height: 44,
                  color: Colors.black,
                  child: const Icon(Icons.close, color: Colors.white, size: 24),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdjustmentsPanel() {
    final l10n = AppLocalizations.of(context);

    Widget row(String label, double param, ValueChanged<double> onParam) {
      return Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTapDown: (_) {
                _uiHandledGesture = true;
              },
              onHorizontalDragStart: (_) {
                _uiHandledGesture = true;
              },
              child: MetroSlider(
                value: (param + 1) / 2,
                onChanged: (value) => onParam(value * 2 - 1),
              ),
            ),
          ),
        ],
      );
    }

    return Positioned(
      left: 8,
      right: 8,
      bottom: 8,
      child: Container(
        color: Colors.black.withValues(alpha: 0.85),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row(l10n.pickerBrightness, _pendBrightness, (value) {
              setState(() {
                _pendBrightness = value;
              });
            }),
            row(l10n.pickerContrast, _pendContrast, (value) {
              setState(() {
                _pendContrast = value;
              });
            }),
            row(l10n.pickerSaturation, _pendSaturation, (value) {
              setState(() {
                _pendSaturation = value;
              });
            }),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () {
                    setState(() {
                      _pendBrightness = 0;
                      _pendContrast = 0;
                      _pendSaturation = 0;
                    });
                  },
                  child: Text(l10n.settingsResetTitle),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => widget.onApplyAdjustments?.call((
                    _pendBrightness,
                    _pendContrast,
                    _pendSaturation,
                  )),
                  child: Text(l10n.commonApply),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompareStage(
    double baseWidth,
    double baseHeight,
    Offset? effectiveMarker,
    Color? markerColor,
  ) {
    final metro = MetroColors.of(context);
    final splitX = _compareSplit * baseWidth;

    Rect fitRect(double sideX, double sideWidth, double aspect) {
      var width = sideWidth;
      var height = width / aspect;
      if (height > baseHeight) {
        height = baseHeight;
        width = height * aspect;
      }
      return Rect.fromLTWH(
        sideX + (sideWidth - width) / 2,
        (baseHeight - height) / 2,
        width,
        height,
      );
    }

    final mainAspect =
        widget.imageState.image.width / widget.imageState.image.height;
    final compareAspect = widget.compareImageSize == null
        ? mainAspect
        : widget.compareImageSize!.width / widget.compareImageSize!.height;

    final mainRect = fitRect(0, splitX, mainAspect);
    final compareRect = fitRect(splitX, baseWidth - splitX, compareAspect);
    _mainFitRect = mainRect;
    _compareFitRect = compareRect;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fromRect(
          rect: mainRect,
          child: Image.memory(
            key: widget.imageKey,
            widget.imageState.previewBytes,
            width: mainRect.width,
            height: mainRect.height,
            fit: BoxFit.fill,
            errorBuilder: (context, error, stackTrace) =>
                _buildImageError(context, error),
          ),
        ),
        Positioned.fromRect(
          rect: compareRect,
          child: Image.memory(
            key: widget.compareImageKey,
            widget.comparePreviewBytes!,
            width: compareRect.width,
            height: compareRect.height,
            fit: BoxFit.fill,
            errorBuilder: (context, error, stackTrace) =>
                _buildImageError(context, error),
          ),
        ),
        Positioned(
          left: splitX - 1,
          top: 0,
          bottom: 0,
          width: 2,
          child: ColoredBox(color: Colors.white.withValues(alpha: 0.85)),
        ),
        Positioned(
          left: splitX - 14,
          top: 0,
          bottom: 0,
          width: 28,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (details) {
              final box =
                  _viewportKey.currentContext?.findRenderObject() as RenderBox?;
              if (box == null || !box.hasSize) {
                return;
              }
              final local = box.globalToLocal(details.globalPosition);
              setState(() {
                _compareSplit = (local.dx / baseWidth).clamp(0.15, 0.85);
              });
            },
            child: Center(
              child: Container(width: 4, height: 64, color: metro.accent),
            ),
          ),
        ),
        if (effectiveMarker != null && markerColor != null)
          _buildMarker(
            effectiveMarker +
                (_markerFromCompare ? compareRect.topLeft : mainRect.topLeft),
            1,
            markerColor,
          ),
      ],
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
        _lastBaseSize = Size(baseWidth, baseHeight);
        _lastScaledSize = Size(scaledWidth, scaledHeight);

        if (widget.zoomTo100OnOpen &&
            !_zoomInitDone &&
            baseWidth > 0 &&
            !_compareOn &&
            !widget.cropMode) {
          _zoomInitDone = true;
          final target = (widget.imageState.image.width / baseWidth).clamp(
            0.8,
            5.0,
          );
          if (target != 1.0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) {
                return;
              }
              setState(() {
                _scale = target;
                _translation = Offset(
                  (baseWidth - baseWidth * target) / 2,
                  (baseHeight - baseHeight * target) / 2,
                );
              });
            });
          }
        }

        // Marker: keyboard cursor wins (sampled live), then the local
        // tap marker, then the externally imposed (undo/restore) one.
        Offset? effectiveMarker;
        Color? markerColor;
        if (_keyboardActive && !_compareOn && !widget.cropMode) {
          effectiveMarker = Offset(
            _kbdNorm.dx * scaledWidth,
            _kbdNorm.dy * scaledHeight,
          );
          final source = widget.imageState.image;
          final cx = (_kbdNorm.dx * source.width).floor().clamp(
                0,
                source.width - 1,
              );
          final cy = (_kbdNorm.dy * source.height).floor().clamp(
                0,
                source.height - 1,
              );
          final pixel = source.getPixel(cx, cy);
          markerColor = Color.fromARGB(
            pixel.a.toInt(),
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
          );
        } else if (_eyedropperActive && _livePick != null) {
          // During an eyedropper drag the marker follows the finger
          // and shows the live sampled color, not the previous pick.
          effectiveMarker = _livePick;
          final source = widget.imageState.image;
          final liveX = ((_livePick!.dx / _scale) * (source.width / baseWidth))
              .floor()
              .clamp(0, source.width - 1);
          final liveY =
              ((_livePick!.dy / _scale) * (source.height / baseHeight))
                  .floor()
                  .clamp(0, source.height - 1);
          final sampled = source.getPixel(liveX, liveY);
          markerColor = Color.fromARGB(
            sampled.a.toInt(),
            sampled.r.toInt(),
            sampled.g.toInt(),
            sampled.b.toInt(),
          );
        } else {
          effectiveMarker = _markerPosition ??
              (widget.externalMarkerNormalized == null
                  ? null
                  : Offset(
                      widget.externalMarkerNormalized!.dx * scaledWidth,
                      widget.externalMarkerNormalized!.dy * scaledHeight,
                    ));
          markerColor = widget.imageState.selectedColor;
        }

        // Loupe: follows the mouse hover, or the finger while the
        // press-and-hold eyedropper is dragging. Hidden while panning.
        final loupeCursor = (!_compareOn && !widget.cropMode)
            ? (_eyedropperActive
                ? _pointerStagePos
                : (_panning || _pinching ? null : _hoverLocal))
            : null;
        Offset? loupeImagePoint;
        String? loupeLabel;
        if (loupeCursor != null) {
          // Convert stage coordinates to IMAGE pixel coordinates:
          // divide out pan/zoom, then scale stage fractions by the
          // image's true dimensions. (Sampling in stage coordinates
          // was the bug: the loupe showed a different part of the
          // image than the one under the cursor.)
          final imageX = (loupeCursor.dx - _translation.dx) /
              _scale *
              (widget.imageState.image.width / baseWidth);
          final imageY = (loupeCursor.dy - _translation.dy) /
              _scale *
              (widget.imageState.image.height / baseHeight);
          loupeImagePoint = Offset(imageX, imageY);

          final source = widget.imageState.image;
          final cx = imageX.floor().clamp(0, source.width - 1);
          final cy = imageY.floor().clamp(0, source.height - 1);
          final pixel = source.getPixel(cx, cy);
          final centerColor = Color.fromARGB(
            pixel.a.toInt(),
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
          );
          loupeLabel = '${ColorFormat.hex.format(centerColor)} · $cx,$cy';
        }
        final loupeLeft = loupeCursor == null
            ? 0.0
            : (loupeCursor.dx + 16).clamp(
                0.0,
                baseWidth > 132 ? baseWidth - 132 : 0.0,
              );
        final loupeTop = loupeCursor == null
            ? 0.0
            : (loupeCursor.dy - 148).clamp(
                0.0,
                baseHeight > 154 ? baseHeight - 154 : 0.0,
              );

        final stageContent = _compareOn
            ? _buildCompareStage(
                baseWidth,
                baseHeight,
                effectiveMarker,
                markerColor,
              )
            : Stack(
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
                          if (effectiveMarker != null && markerColor != null)
                            _buildMarker(
                              effectiveMarker,
                              _scale,
                              markerColor,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.cropMode) _buildCropOverlay(baseWidth, baseHeight),
                  if (_scale != 1.0 && !_compareOn)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        color: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          '${(_scale * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  if (!widget.cropMode &&
                      !widget.showAdjustments &&
                      !_compareOn)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildZoomButton(
                            Icons.add,
                            () => _zoomAtPoint(
                              Offset(baseWidth / 2, baseHeight / 2),
                              1.3,
                              baseWidth,
                              baseHeight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _buildZoomButton(
                            Icons.remove,
                            () => _zoomAtPoint(
                              Offset(baseWidth / 2, baseHeight / 2),
                              0.77,
                              baseWidth,
                              baseHeight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _buildZoomButton(Icons.fit_screen_outlined, () {
                            setState(() {
                              _scale = 1;
                              _translation = Offset.zero;
                              _markerPosition = null;
                              _keyboardActive = false;
                            });
                          }),
                        ],
                      ),
                    ),
                  if (widget.showAdjustments && !widget.cropMode)
                    _buildAdjustmentsPanel(),
                  if (loupeCursor != null && loupeImagePoint != null)
                    Positioned(
                      left: loupeLeft,
                      top: loupeTop,
                      child: IgnorePointer(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: metro.accent,
                                  width: 2,
                                ),
                              ),
                              child: CustomPaint(
                                size: const Size(132, 132),
                                painter: _LoupePainter(
                                  image: widget.imageState.image,
                                  centerX: loupeImagePoint.dx,
                                  centerY: loupeImagePoint.dy,
                                  accent: metro.accent,
                                ),
                              ),
                            ),
                            Container(
                              color: Colors.black,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Text(
                                loupeLabel ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );

        final stage = SizedBox(
          key: _viewportKey,
          width: baseWidth,
          height: baseHeight,
          child: Focus(
            focusNode: _focusNode,
            onKeyEvent: _handleKeyEvent,
            child: MouseRegion(
              onExit: (_) {
                if (_hoverLocal != null) {
                  setState(() {
                    _hoverLocal = null;
                  });
                }
              },
              child: Listener(
                onPointerDown: _handlePointerDown,
                onPointerMove: _handlePointerMove,
                onPointerUp: _handlePointerUp,
                onPointerCancel: _handlePointerCancel,
                onPointerSignal: (event) => _handlePointerSignal(
                  event,
                  baseWidth,
                  baseHeight,
                ),
                onPointerHover: (event) {
                  setState(() {
                    _hoverLocal = event.localPosition;
                  });
                },
                child: stageContent,
              ),
            ),
          ),
        );

        return Column(
          children: [
            stage,
            const SizedBox(height: 10),
            if (!_compareOn)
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

    final box = Container(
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
    );

    if (SettingsService.instance.reduceMotion) {
      return box;
    }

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
      child: box,
    );
  }
}

/// Paints an 11×11 pixel neighborhood of the source image, each pixel
/// as a filled cell, with the center cell outlined in the accent.
class _LoupePainter extends CustomPainter {
  final img.Image image;
  final double centerX;
  final double centerY;
  final Color accent;

  const _LoupePainter({
    required this.image,
    required this.centerX,
    required this.centerY,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 11;
    final cellSize = size.width / cells;
    final centerPixelX = centerX.floor();
    final centerPixelY = centerY.floor();
    final gridPaint = Paint()..style = PaintingStyle.stroke;
    gridPaint.color = Colors.black.withValues(alpha: 0.15);

    for (var dy = -5; dy <= 5; dy++) {
      for (var dx = -5; dx <= 5; dx++) {
        final sampleX = (centerPixelX + dx).clamp(0, image.width - 1);
        final sampleY = (centerPixelY + dy).clamp(0, image.height - 1);
        final pixel = image.getPixel(sampleX, sampleY);
        final rect = Rect.fromLTWH(
          (dx + 5) * cellSize,
          (dy + 5) * cellSize,
          cellSize,
          cellSize,
        );
        canvas.drawRect(
          rect,
          Paint()
            ..color = Color.fromARGB(
              pixel.a.toInt(),
              pixel.r.toInt(),
              pixel.g.toInt(),
              pixel.b.toInt(),
            ),
        );
        canvas.drawRect(rect, gridPaint);
      }
    }

    canvas.drawRect(
      Rect.fromLTWH(5 * cellSize, 5 * cellSize, cellSize, cellSize),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _LoupePainter oldDelegate) {
    return oldDelegate.centerX != centerX ||
        oldDelegate.centerY != centerY ||
        oldDelegate.accent != accent ||
        !identical(oldDelegate.image, image);
  }
}
