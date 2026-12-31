import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_color_picker.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_slider.dart';

/// Gradient Lab: build multi-stop gradients visually.
///
/// Drag stop thumbs along the bar, tap the bar to add a stop,
/// long-press a thumb to remove it, tap a stop then the color button
/// to recolor it. Exports as CSS `linear-gradient()` or a PNG image.
class GradientLabScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final Color? pickedColor;
  final List<Color> palette;
  final VoidCallback onSelectImage;

  const GradientLabScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    required this.pickedColor,
    required this.palette,
    required this.onSelectImage,
  });

  @override
  State<GradientLabScreen> createState() => _GradientLabScreenState();
}

class _GradientLabScreenState extends State<GradientLabScreen> {
  List<(Color, double)>? _stops;
  int _selected = 0;
  double _angle = 90;

  final GlobalKey _barKey = GlobalKey();

  List<(Color, double)> get _sortedStops {
    final stops = List.of(_stops!);
    stops.sort((a, b) => a.$2.compareTo(b.$2));
    return stops;
  }

  List<Color> get _sortedColors => _sortedStops.map((stop) => stop.$1).toList();

  List<double> get _sortedPositions =>
      _sortedStops.map((stop) => stop.$2).toList();

  Color _sampleAt(double position) {
    final stops = _sortedStops;
    if (position <= stops.first.$2) {
      return stops.first.$1;
    }
    if (position >= stops.last.$2) {
      return stops.last.$1;
    }
    for (var i = 0; i < stops.length - 1; i++) {
      final a = stops[i];
      final b = stops[i + 1];
      if (position >= a.$2 && position <= b.$2) {
        final span = (b.$2 - a.$2).abs();
        final t = span == 0 ? 0.0 : (position - a.$2) / span;
        return Color.lerp(a.$1, b.$1, t) ?? a.$1;
      }
    }
    return stops.last.$1;
  }

  void _randomize() {
    final random = math.Random();
    final baseHue = random.nextDouble() * 360;
    final secondHue = (baseHue + 30 + random.nextDouble() * 60) % 360;
    final thirdHue = (baseHue + 150 + random.nextDouble() * 60) % 360;

    Color at(double hue) => HSVColor.fromAHSV(
          1,
          hue,
          0.55 + random.nextDouble() * 0.45,
          0.55 + random.nextDouble() * 0.45,
        ).toColor();

    setState(() {
      _stops = [
        (at(baseHue), 0.0),
        (at(secondHue), 0.5),
        (at(thirdHue), 1.0),
      ];
      _selected = 0;
    });
  }

  Future<void> _copyText(String text, String label) async {
    final l10n = AppLocalizations.of(context);

    await Clipboard.setData(ClipboardData(text: text));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonFormatCopied(label)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _cssText() {
    final parts = _sortedStops
        .map(
          (stop) =>
              '${ColorFormat.hex.format(stop.$1)} ${(stop.$2 * 100).round()}%',
        )
        .join(', ');
    return 'linear-gradient(${_angle.round()}deg, $parts)';
  }

  Future<void> _exportPng() async {
    final l10n = AppLocalizations.of(context);

    try {
      const width = 1200;
      const height = 300;
      final radians = _angle * math.pi / 180;
      final dirX = math.sin(radians);
      final dirY = -math.cos(radians);
      final length = math.sqrt(width * width + height * height);
      final halfX = dirX * length / 2;
      final halfY = dirY * length / 2;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(width / 2 - halfX, height / 2 - halfY),
            Offset(width / 2 + halfX, height / 2 + halfY),
            _sortedColors,
            _sortedPositions,
          ),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(width, height);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      picture.dispose();
      image.dispose();

      if (byteData == null || !mounted) {
        return;
      }

      final location = await getSaveLocation(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'PNG image', extensions: ['png']),
        ],
        suggestedName: 'f-tintia-gradient.png',
      );

      if (location == null || !mounted) {
        return;
      }

      await File(location.path).writeAsBytes(
        byteData.buffer.asUint8List(),
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.commonFormatCopied('PNG')),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _editStopColor(List<Color> quickColors) async {
    final stop = _stops![_selected];
    final picked = await MetroColorPickerDialog.show(
      context,
      title: ColorFormat.hex.format(stop.$1),
      initialColor: stop.$1,
      quickColors: quickColors,
    );

    if (picked != null && mounted) {
      setState(() {
        _stops![_selected] = (picked, stop.$2);
      });
    }
  }

  double _positionFromGlobal(Offset global, double width) {
    final box = _barKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return 0;
    }
    final local = box.globalToLocal(global);
    return (local.dx / width).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    _stops ??= () {
      final accent = metro.accent;
      final first = widget.pickedColor ??
          (widget.palette.isNotEmpty ? widget.palette.first : accent);
      final second = widget.palette.length > 1
          ? widget.palette[1]
          : HSVColor.fromColor(
              first,
            ).withHue((HSVColor.fromColor(first).hue + 180) % 360).toColor();
      return <(Color, double)>[
        (first, 0.0),
        (second, 1.0),
      ];
    }();

    final selectedStop = _stops![_selected];
    final quickColors = [
      if (widget.pickedColor != null) widget.pickedColor!,
      ...widget.palette,
      metro.accent,
      Colors.black,
      Colors.white,
    ];

    return MetroPageScaffold(
      selectedIndex: widget.selectedIndex,
      onNavigate: widget.onNavigate,
      commands: [
        MetroCommand(
          icon: Icons.code,
          label: l10n.gradientCopyCss,
          onPressed: () => _copyText(_cssText(), 'CSS'),
        ),
        MetroCommand(
          icon: Icons.image_outlined,
          label: l10n.paletteExportImage,
          onPressed: _exportPng,
        ),
        MetroCommand(
          icon: Icons.casino_outlined,
          label: l10n.gradientRandom,
          onPressed: _randomize,
        ),
        MetroCommand(
          icon: Icons.add_photo_alternate_outlined,
          label: l10n.commonSelectImage,
          onPressed: widget.onSelectImage,
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final margin = MetroLayout.pageMargin(constraints.maxWidth);

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(margin, 8, margin, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, barConstraints) {
                        final width = barConstraints.maxWidth;

                        return GestureDetector(
                          onTapDown: (details) {
                            if (_stops!.length >= 8) {
                              return;
                            }
                            setState(() {
                              final position =
                                  (details.localPosition.dx / width)
                                      .clamp(0.0, 1.0);
                              _stops!.add((_sampleAt(position), position));
                              _selected = _stops!.length - 1;
                            });
                          },
                          child: Container(
                            key: _barKey,
                            height: 96,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: _sortedColors,
                                stops: _sortedPositions,
                                transform: GradientRotation(
                                  (_angle - 90) * math.pi / 180,
                                ),
                              ),
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                for (var i = 0; i < _stops!.length; i++)
                                  Positioned(
                                    left: _stops![i].$2 * width - 14,
                                    top: 34,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selected = i;
                                        });
                                      },
                                      onHorizontalDragUpdate: (details) {
                                        setState(() {
                                          final position = _positionFromGlobal(
                                            details.globalPosition,
                                            width,
                                          );
                                          _stops![i] = (
                                            _stops![i].$1,
                                            position,
                                          );
                                        });
                                      },
                                      onLongPress: () {
                                        if (_stops!.length <= 2) {
                                          return;
                                        }
                                        setState(() {
                                          _stops!.removeAt(i);
                                          if (_selected >= _stops!.length) {
                                            _selected = _stops!.length - 1;
                                          }
                                        });
                                      },
                                      child: Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: _stops![i].$1,
                                          border: Border.all(
                                            color: i == _selected
                                                ? metro.accent
                                                : Colors.black.withValues(
                                                    alpha: 0.35,
                                                  ),
                                            width: i == _selected ? 3 : 2,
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
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Container(
                            width: 48, height: 48, color: selectedStop.$1),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            SettingsService.instance.formatColor(
                              selectedStop.$1,
                            ),
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _editStopColor(quickColors),
                          icon: const Icon(Icons.palette_outlined, size: 18),
                          label: Text(
                            SettingsService.instance.formatColor(
                              selectedStop.$1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          tooltip: l10n.commonRemoveColor,
                          onPressed: _stops!.length <= 2
                              ? null
                              : () {
                                  setState(() {
                                    _stops!.removeAt(_selected);
                                    if (_selected >= _stops!.length) {
                                      _selected = _stops!.length - 1;
                                    }
                                  });
                                },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Text(
                          '${_angle.round()}°',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: metro.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: MetroSlider(
                            value: _angle / 360,
                            onChanged: (value) {
                              setState(() {
                                _angle = value * 360;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _copyText(_cssText(), 'CSS'),
                          icon: const Icon(Icons.code, size: 18),
                          label: Text(l10n.gradientCopyCss),
                        ),
                        OutlinedButton.icon(
                          onPressed: _randomize,
                          icon: const Icon(Icons.casino_outlined, size: 18),
                          label: Text(l10n.gradientRandom),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
