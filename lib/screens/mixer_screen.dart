import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_tile.dart';

/// Color mixer: blend any two source colors with a slider.
///
/// The two wells cycle through the available source colors (picked
/// color, palette, accent, black, white). The result can be copied in
/// the chosen format or saved like any other color.
class MixerScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final List<Color> palette;
  final Color? pickedColor;
  final VoidCallback onSelectImage;

  const MixerScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    required this.palette,
    required this.pickedColor,
    required this.onSelectImage,
  });

  @override
  State<MixerScreen> createState() => _MixerScreenState();
}

class _MixerScreenState extends State<MixerScreen> {
  int _indexA = 0;
  int _indexB = 1;
  double _amount = 0.5;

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

  Color _blended(List<Color> sources) {
    final a = sources[_indexA % sources.length];
    final b = sources[_indexB % sources.length];
    return Color.lerp(a, b, _amount) ?? a;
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

  Widget _buildWell(
    BuildContext context, {
    required String label,
    required Color color,
    required VoidCallback onTap,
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlider(BuildContext context) {
    final metro = MetroColors.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        void update(Offset local) {
          setState(() {
            _amount = (local.dx / width).clamp(0.0, 1.0);
          });
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => update(details.localPosition),
          onHorizontalDragUpdate: (details) => update(details.localPosition),
          child: SizedBox(
            height: 44,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    height: 4,
                    color: metro.divider,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: _amount,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 4,
                      color: metro.accent,
                    ),
                  ),
                ),
                Positioned(
                  left: (_amount * width - 10).clamp(0.0, width - 20),
                  top: 12,
                  child: Container(
                    width: 20,
                    height: 20,
                    color: metro.accent,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final sources = _sourceColors(context);
    final colorA = sources[_indexA % sources.length];
    final colorB = sources[_indexB % sources.length];
    final blended = _blended(sources);
    final blendedValue = SettingsService.instance.formatColor(blended);
    final blendedInk = MetroColors.inkOn(blended);

    return MetroPageScaffold(
      selectedIndex: widget.selectedIndex,
      onNavigate: widget.onNavigate,
      commands: [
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
                        _buildWell(
                          context,
                          label: l10n.mixerColorA.toUpperCase(),
                          color: colorA,
                          onTap: () {
                            setState(() {
                              _indexA = (_indexA + 1) % sources.length;
                            });
                          },
                        ),
                        const SizedBox(width: MetroLayout.tileGap),
                        _buildWell(
                          context,
                          label: l10n.mixerColorB.toUpperCase(),
                          color: colorB,
                          onTap: () {
                            setState(() {
                              _indexB = (_indexB + 1) % sources.length;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildSlider(context),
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
