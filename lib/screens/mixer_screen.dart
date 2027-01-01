import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_dialog.dart';
import '../widgets/metro_color_picker.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_slider.dart';
import '../widgets/metro_tile.dart';

/// Color mixer: blend two or more source colors with a slider.
///
/// Tapping a well opens a color picker (HSV sliders plus quick
/// swatches from the picked color, palette, accent, black and white);
/// long-pressing cycles its source color. Wells can be added (up to
/// four) and removed, blended in RGB or HSV space, copied as a CSS
/// gradient, and saved as reusable recipes. The result can be copied
/// in the chosen format or saved like any other color.
class MixerScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final List<Color> palette;
  final Color? pickedColor;
  final VoidCallback onSelectImage;
  final List<Color>? initialWells;
  final double? initialAmount;

  const MixerScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    required this.palette,
    required this.pickedColor,
    required this.onSelectImage,
    this.initialWells,
    this.initialAmount,
  });

  @override
  State<MixerScreen> createState() => _MixerScreenState();
}

class _MixerScreenState extends State<MixerScreen> {
  List<Color> _wells = [];
  double _amount = 0.5;
  bool _hsvBlend = false;
  List<(List<Color>, double)> _recipes = [];

  @override
  void initState() {
    super.initState();

    final parsed = <(List<Color>, double)>[];
    for (final entry in SettingsService.instance.mixerRecipes) {
      final halves = entry.split(';');
      if (halves.length != 2) {
        continue;
      }
      final colors = <Color>[];
      for (final part in halves[0].split(',')) {
        final argb = int.tryParse(part);
        if (argb != null) {
          colors.add(Color(argb));
        }
      }
      final amount = double.tryParse(halves[1]);
      if (colors.length >= 2 && amount != null) {
        parsed.add((colors, amount.clamp(0.0, 1.0)));
      }
    }
    _recipes = parsed;
  }

  Future<void> _confirmDeleteRecipe(int index) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDelete(
      context,
      title: l10n.mixerSaveRecipe,
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      _recipes.removeAt(index);
    });
    _persistRecipes();

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.deletedMessage)),
    );
  }

  void _persistRecipes() {
    unawaited(
      SettingsService.instance.setMixerRecipes(
        _recipes
            .map(
              (recipe) =>
                  '${recipe.$1.map((c) => c.toARGB32()).join(',')};${recipe.$2}',
            )
            .toList(),
      ),
    );
  }

  List<Color> _sourceColors(BuildContext context) {
    final seen = <int>{};
    final result = <Color>[];

    void add(Color? color) {
      if (color != null && seen.add(color.toARGB32())) {
        result.add(color);
      }
    }

    add(widget.pickedColor);
    for (final color in widget.palette) {
      add(color);
    }
    add(MetroColors.of(context).accent);
    add(Colors.black);
    add(Colors.white);

    return result;
  }

  Color _blended() {
    var result = _wells.first;
    for (var i = 1; i < _wells.length; i++) {
      final next = _wells[i];
      if (_hsvBlend) {
        final current = HSVColor.fromColor(result);
        final target = HSVColor.fromColor(next);
        var delta = (target.hue - current.hue + 540) % 360 - 180;
        final hue = (current.hue + delta * _amount) % 360;
        result = HSVColor.fromAHSV(
          1,
          hue < 0 ? hue + 360 : hue,
          current.saturation +
              (target.saturation - current.saturation) * _amount,
          current.value + (target.value - current.value) * _amount,
        ).toColor();
      } else {
        result = Color.lerp(result, next, _amount) ?? result;
      }
    }
    return result;
  }

  void _copyCssGradient() {
    final parts = <String>[];
    for (var i = 0; i < _wells.length; i++) {
      final position =
          _wells.length == 1 ? 0 : (i * 100 / (_wells.length - 1)).round();
      parts.add('${ColorFormat.hex.format(_wells[i])} $position%');
    }
    _copyText('linear-gradient(90deg, ${parts.join(', ')})', 'CSS');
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

  Future<void> _pickColor({
    required String title,
    required Color current,
    required List<Color> sources,
    required ValueChanged<Color> onChosen,
  }) async {
    final picked = await MetroColorPickerDialog.show(
      context,
      title: title,
      initialColor: current,
      quickColors: sources,
    );

    if (picked != null && mounted) {
      onChosen(picked);
    }
  }

  Future<void> _copyColor(Color color) async {
    final l10n = AppLocalizations.of(context);
    final value = SettingsService.instance.formatColor(color);

    await Clipboard.setData(ClipboardData(text: value));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonValueCopied(value)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveColor(Color color) async {
    final l10n = AppLocalizations.of(context);

    await ColorHistoryService.saveColor(color);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.commonColorSaved),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _cycleWell(int wellIndex, List<Color> sources) {
    final current = _wells[wellIndex];
    final index = sources.indexWhere(
      (color) => color.toARGB32() == current.toARGB32(),
    );
    final next = sources[(index + 1) % sources.length];

    setState(() {
      _wells[wellIndex] = next;
    });
  }

  Widget _buildWell(
    BuildContext context, {
    required String label,
    required Color color,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    VoidCallback? onRemove,
  }) {
    final theme = Theme.of(context);
    final inkOnColor = MetroColors.inkOn(color);
    final value = SettingsService.instance.formatColor(color);

    return Expanded(
      child: AspectRatio(
        aspectRatio: 1,
        child: MetroTile(
          color: color,
          hoverBorderColor: inkOnColor,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 10,
                right: 10,
                bottom: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: inkOnColor.withValues(alpha: 0.75),
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: inkOnColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRemove != null)
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    tooltip: AppLocalizations.of(context).commonRemoveColor,
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    style: IconButton.styleFrom(
                      foregroundColor: inkOnColor,
                      overlayColor: inkOnColor.withValues(alpha: 0.18),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onRemove,
                    icon: Icon(Icons.close, size: 16, color: inkOnColor),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final sources = _sourceColors(context);
    if (_wells.isEmpty) {
      _wells = widget.initialWells != null && widget.initialWells!.length >= 2
          ? List.of(widget.initialWells!)
          : [
              sources.first,
              sources.length > 1 ? sources[1] : sources.first,
            ];
      if (widget.initialAmount != null) {
        _amount = widget.initialAmount!.clamp(0.0, 1.0);
      }
    }
    final blended = _blended();
    final blendedValue = SettingsService.instance.formatColor(blended);
    final blendedInk = MetroColors.inkOn(blended);

    return MetroPageScaffold(
      selectedIndex: widget.selectedIndex,
      onNavigate: widget.onNavigate,
      commands: [
        MetroCommand(
          icon: Icons.swap_horiz,
          label: l10n.mixerSwap,
          onPressed: () {
            if (_wells.length < 2) {
              return;
            }
            setState(() {
              final previous = _wells[0];
              _wells[0] = _wells[1];
              _wells[1] = previous;
            });
          },
        ),
        MetroCommand(
          icon: Icons.code,
          label: l10n.gradientCopyCss,
          onPressed: _copyCssGradient,
        ),
        MetroCommand(
          icon: Icons.bookmark_add_outlined,
          label: l10n.commonSaveColor,
          onPressed: () => _saveColor(blended),
        ),
        MetroCommand(
          icon: Icons.content_copy_outlined,
          label: blendedValue,
          onPressed: () => _copyColor(blended),
        ),
        MetroCommand(
          icon: Icons.image_outlined,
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
                    Text(
                      l10n.mixerHint,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: metro.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _wells.length; i++) ...[
                          if (i > 0) const SizedBox(width: MetroLayout.tileGap),
                          _buildWell(
                            context,
                            label: i == 0
                                ? l10n.mixerColorA.toUpperCase()
                                : i == 1
                                    ? l10n.mixerColorB.toUpperCase()
                                    : '',
                            color: _wells[i],
                            onTap: () => _pickColor(
                              title: i == 0
                                  ? l10n.mixerColorA
                                  : i == 1
                                      ? l10n.mixerColorB
                                      : SettingsService.instance
                                          .formatColor(_wells[i]),
                              current: _wells[i],
                              sources: sources,
                              onChosen: (picked) {
                                setState(() {
                                  _wells[i] = picked;
                                });
                              },
                            ),
                            onLongPress: () => _cycleWell(i, sources),
                            onRemove: _wells.length > 2
                                ? () {
                                    setState(() {
                                      _wells.removeAt(i);
                                    });
                                  }
                                : null,
                          ),
                        ],
                        if (_wells.length < 4) ...[
                          const SizedBox(width: MetroLayout.tileGap),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _wells.add(_blended());
                              });
                            },
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                border: Border.all(color: metro.divider),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.add,
                                color: metro.inkSecondary,
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: _wells),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (!_hsvBlend)
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                _hsvBlend = false;
                              });
                            },
                            child: const Text('RGB'),
                          )
                        else
                          OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _hsvBlend = false;
                              });
                            },
                            child: const Text('RGB'),
                          ),
                        const SizedBox(width: 8),
                        if (_hsvBlend)
                          FilledButton(
                            onPressed: () {
                              setState(() {
                                _hsvBlend = true;
                              });
                            },
                            child: const Text('HSV'),
                          )
                        else
                          OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _hsvBlend = true;
                              });
                            },
                            child: const Text('HSV'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    MetroSlider(
                      value: _amount,
                      onChanged: (value) {
                        setState(() {
                          _amount = value;
                        });
                      },
                    ),
                    const SizedBox(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 152,
                          height: 152,
                          padding: const EdgeInsets.all(10),
                          alignment: Alignment.bottomLeft,
                          color: blended,
                          child: Text(
                            blendedValue,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: blendedInk,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => _saveColor(blended),
                                icon: const Icon(
                                  Icons.bookmark_add_outlined,
                                  size: 18,
                                ),
                                label: Text(l10n.commonSaveColor),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _copyColor(blended),
                                icon: const Icon(
                                  Icons.content_copy_outlined,
                                  size: 18,
                                ),
                                label: Text(blendedValue),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Text(
                          l10n.mixerSaveRecipe,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: l10n.mixerSaveRecipe,
                          onPressed: () {
                            setState(() {
                              _recipes.add((List.of(_wells), _amount));
                            });
                            _persistRecipes();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.recipeSaved),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          icon: const Icon(Icons.bookmark_add_outlined),
                        ),
                      ],
                    ),
                    if (_recipes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: MetroLayout.tileGap,
                        runSpacing: MetroLayout.tileGap,
                        children: [
                          for (var i = 0; i < _recipes.length; i++)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _wells = List.of(_recipes[i].$1);
                                      _amount = _recipes[i].$2;
                                    });
                                  },
                                  onLongPress: () =>
                                      unawaited(_confirmDeleteRecipe(i)),
                                  onSecondaryTapDown: (_) {
                                    MetroSecondaryTapSuppressor.suppressNext =
                                        true;
                                    unawaited(_confirmDeleteRecipe(i));
                                  },
                                  child: Container(
                                    width: 96,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: _recipes[i].$1,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: l10n.commonRemoveColor,
                                  onPressed: () =>
                                      unawaited(_confirmDeleteRecipe(i)),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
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
