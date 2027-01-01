import 'dart:async';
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
const List<List<Color>> _gradientPresets = [
  [Color(0xFFFF512F), Color(0xFFDD2476)],
  [Color(0xFF1BA1E2), Color(0xFF0050EF)],
  [Color(0xFF228B22), Color(0xFF003300)],
  [Color(0xFF704214), Color(0xFFF3E5AB)],
  [Color(0xFF00FFFF), Color(0xFFFF00FF)],
  [Color(0xFF000000), Color(0xFFFFFFFF)],
];

class GradientLabScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final Color? pickedColor;
  final List<Color> palette;
  final VoidCallback onSelectImage;
  final List<(Color, double)>? initialStops;
  final double? initialAngle;

  const GradientLabScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    required this.pickedColor,
    required this.palette,
    required this.onSelectImage,
    this.initialStops,
    this.initialAngle,
  });

  @override
  State<GradientLabScreen> createState() => _GradientLabScreenState();
}

class _GradientLabScreenState extends State<GradientLabScreen> {
  List<(Color, double)>? _stops;
  int _selected = 0;
  double _angle = 90;
  bool _angleInitDone = false;
  int _visionMode = 0;

  static const List<List<double>> _visionMatrices = [
    [0.567, 0.433, 0, 0.558, 0.442, 0, 0, 0.242, 0.758],
    [0.625, 0.375, 0, 0.700, 0.300, 0, 0, 0.300, 0.700],
    [0.950, 0.050, 0, 0.000, 0.433, 0.567, 0, 0.475, 0.525],
  ];

  Color _simColor(Color color, int mode) {
    if (mode == 0) {
      return color;
    }
    final m = _visionMatrices[mode - 1];
    final r = color.r * 255;
    final g = color.g * 255;
    final b = color.b * 255;
    int channel(double value) => value.round().clamp(0, 255);
    return Color.fromARGB(
      (color.a * 255).round(),
      channel(m[0] * r + m[1] * g + m[2] * b),
      channel(m[3] * r + m[4] * g + m[5] * b),
      channel(m[6] * r + m[7] * g + m[8] * b),
    );
  }

  String _visionLabel(int mode) {
    switch (mode) {
      case 1:
        return 'protan';
      case 2:
        return 'deutan';
      case 3:
        return 'tritan';
      default:
        return 'off';
    }
  }

  List<Color> get _displayColors =>
      _sortedStops.map((stop) => _simColor(stop.$1, _visionMode)).toList();

  bool get _hasDeutanClash {
    final simulated =
        _sortedStops.map((stop) => _simColor(stop.$1, 2)).toList();
    for (var i = 0; i < simulated.length - 1; i++) {
      final a = simulated[i];
      final b = simulated[i + 1];
      final dr = (a.r - b.r) * 255;
      final dg = (a.g - b.g) * 255;
      final db = (a.b - b.b) * 255;
      if (math.sqrt(dr * dr + dg * dg + db * db) < 24) {
        return true;
      }
    }
    return false;
  }

  void _persistGradientRecipes(List<String> entries) {
    unawaited(SettingsService.instance.setGradientRecipes(entries));
  }

  void _saveRecipe() {
    final entry =
        '${_angle.round()};${_sortedStops.map((s) => '${s.$1.toARGB32()}@${s.$2}').join(',')}';
    _persistGradientRecipes([
      ...SettingsService.instance.gradientRecipes,
      entry,
    ]);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).recipeSaved),
        duration: const Duration(seconds: 2),
      ),
    );
  }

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

    if (!_angleInitDone) {
      _angleInitDone = true;
      if (widget.initialAngle != null) {
        _angle = widget.initialAngle!;
      }
    }

    _stops ??= widget.initialStops != null
        ? List.of(widget.initialStops!)
        : () {
            final accent = metro.accent;
            final first = widget.pickedColor ??
                (widget.palette.isNotEmpty ? widget.palette.first : accent);
            final second = widget.palette.length > 1
                ? widget.palette[1]
                : HSVColor.fromColor(
                    first,
                  )
                    .withHue((HSVColor.fromColor(first).hue + 180) % 360)
                    .toColor();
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
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: _displayColors,
                          stops: _sortedPositions,
                          transform: GradientRotation(
                            (_angle - 90) * math.pi / 180,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                                colors: _displayColors,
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
                                      onSecondaryTapDown: (_) {
                                        MetroSecondaryTapSuppressor
                                            .suppressNext = true;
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
                    Wrap(
                      spacing: MetroLayout.tileGap,
                      runSpacing: MetroLayout.tileGap,
                      children: [
                        for (final preset in _gradientPresets)
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _stops = [
                                  (preset.first, 0.0),
                                  (preset.last, 1.0),
                                ];
                                _selected = 0;
                              });
                            },
                            child: Container(
                              width: 120,
                              height: 36,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: preset),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var mode = 0; mode < 4; mode++)
                          if (mode == _visionMode)
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _visionMode = mode;
                                });
                              },
                              child: Text(_visionLabel(mode)),
                            )
                          else
                            OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _visionMode = mode;
                                });
                              },
                              child: Text(_visionLabel(mode)),
                            ),
                      ],
                    ),
                    if (_hasDeutanClash) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: metro.subtle,
                          border: Border.all(color: metro.divider, width: 1),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_outlined,
                              size: 18,
                              color: metro.inkSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.gradientClashWarning,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: metro.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Container(
                            width: 48, height: 48, color: selectedStop.$1),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${SettingsService.instance.formatColor(selectedStop.$1)} · ${(selectedStop.$2 * 100).round()}%',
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
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final chipAngle in [0, 45, 90, 135, 180])
                          if (_angle == chipAngle)
                            FilledButton(
                              onPressed: () {
                                setState(() {
                                  _angle = chipAngle.toDouble();
                                });
                              },
                              child: Text('$chipAngle°'),
                            )
                          else
                            OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _angle = chipAngle.toDouble();
                                });
                              },
                              child: Text('$chipAngle°'),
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
                        OutlinedButton.icon(
                          onPressed: widget.palette.isEmpty
                              ? null
                              : () {
                                  setState(() {
                                    final colors =
                                        widget.palette.take(8).toList();
                                    _stops = [
                                      for (var i = 0; i < colors.length; i++)
                                        (
                                          colors[i],
                                          colors.length == 1
                                              ? 0.0
                                              : i / (colors.length - 1),
                                        ),
                                    ];
                                    _selected = 0;
                                  });
                                },
                          icon: const Icon(Icons.palette_outlined, size: 18),
                          label: Text(l10n.navColorPalette),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            final base = _stops![_selected].$1;
                            setState(() {
                              _stops = [
                                for (var k = -4; k <= 4; k++)
                                  (
                                    k < 0
                                        ? Color.lerp(
                                            base,
                                            Colors.black,
                                            -k / 4,
                                          )!
                                        : Color.lerp(
                                            base,
                                            Colors.white,
                                            k / 4,
                                          )!,
                                    (k + 4) / 8,
                                  ),
                              ];
                              _selected = 4;
                            });
                          },
                          icon: const Icon(Icons.gradient, size: 18),
                          label: Text(l10n.gradientTintShade),
                        ),
                        IconButton(
                          tooltip: l10n.mixerSwap,
                          onPressed: () {
                            setState(() {
                              _stops = [
                                for (final stop in _stops!)
                                  (stop.$1, 1 - stop.$2),
                              ];
                            });
                          },
                          icon: const Icon(Icons.swap_horiz),
                        ),
                        OutlinedButton.icon(
                          onPressed: _saveRecipe,
                          icon: const Icon(
                            Icons.bookmark_add_outlined,
                            size: 18,
                          ),
                          label: Text(l10n.mixerSaveRecipe),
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
