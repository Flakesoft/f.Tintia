import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/color_picker_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'metro_feather.dart';

/// Details of the picked color: a large square swatch tile next to a
/// flat list of its HEX, RGB, HSV and HSL values. Tapping a row copies
/// that value.
class ColorInfoCard extends StatefulWidget {
  final Color color;

  /// Pixel coordinates (x, y as doubles) of the pick inside its image,
  /// shown in the expanded details.
  final Offset? pixelPosition;

  const ColorInfoCard({
    super.key,
    required this.color,
    this.pixelPosition,
  });

  @override
  State<ColorInfoCard> createState() => _ColorInfoCardState();
}

class _ColorInfoCardState extends State<ColorInfoCard> {
  bool _isSaved = false;
  bool _showMore = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
  }

  @override
  void didUpdateWidget(
    covariant ColorInfoCard oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.color.toARGB32() != widget.color.toARGB32()) {
      _checkIfSaved();
    }
  }

  Future<void> _checkIfSaved() async {
    final savedColors = await ColorHistoryService.getSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaved = ColorHistoryService.containsColor(
        savedColors,
        widget.color,
      );
    });
  }

  Future<void> _toggleSavedColor() async {
    if (_isSaving) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    setState(() {
      _isSaving = true;
    });

    if (_isSaved) {
      await ColorHistoryService.removeColor(widget.color);
    } else {
      await ColorHistoryService.saveColor(widget.color);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaved = !_isSaved;
      _isSaving = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isSaved ? l10n.commonColorSaved : l10n.commonColorRemoved,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyAllFormats() async {
    final text = [
      'HEX: ${ColorPickerService.getHex(widget.color)}',
      'RGB: ${ColorPickerService.getRgb(widget.color)}',
      'HSV: ${ColorPickerService.getHsv(widget.color)}',
      'HSL: ${ColorPickerService.getHsl(widget.color)}',
    ].join('\n');

    await Clipboard.setData(ClipboardData(text: text));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).commonFormatCopied('HEX, RGB, HSV, HSL'),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).commonFormatCopied(label),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildFormatRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: metro.divider, width: 1),
        ),
      ),
      child: InkWell(
        onTap: () => _copyText(value, label),
        hoverColor: metro.hover,
        highlightColor: metro.hover,
        splashFactory: NoSplash.splashFactory,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: metro.inkSecondary,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                Icons.content_copy_outlined,
                size: 16,
                color: metro.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwatch(BuildContext context) {
    final theme = Theme.of(context);
    final hex = ColorPickerService.getHex(widget.color);

    return MetroFeather(
      index: 0,
      child: Container(
        width: 152,
        height: 152,
        padding: const EdgeInsets.all(10),
        alignment: Alignment.bottomLeft,
        color: widget.color,
        child: Text(
          hex.toUpperCase(),
          style: theme.textTheme.labelMedium?.copyWith(
            color: MetroColors.inkOn(widget.color),
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  Widget _buildContrastLine(String label, Color background) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final ratio = ColorPickerService.contrastRatio(widget.color, background);
    final grade = ColorPickerService.contrastGrade(ratio);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: metro.inkSecondary,
              ),
            ),
          ),
          Container(
            width: 14,
            height: 14,
            color: background,
            child: Container(
              margin: const EdgeInsets.all(1),
              color: widget.color,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${ratio.toStringAsFixed(1)}:1 · $grade',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHarmonyRow(String label, List<double> hueOffsets) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final base = HSVColor.fromColor(widget.color);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: metro.inkSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: MetroLayout.tileGap,
            runSpacing: MetroLayout.tileGap,
            children: [
              for (final offset in hueOffsets)
                GestureDetector(
                  onTap: () {
                    final harmonyColor =
                        base.withHue((base.hue + offset) % 360).toColor();
                    _copyValue(
                      SettingsService.instance.formatColor(harmonyColor),
                    );
                  },
                  child: Container(
                    width: 44,
                    height: 44,
                    color: base.withHue((base.hue + offset) % 360).toColor(),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _copyValue(String value) async {
    await Clipboard.setData(ClipboardData(text: value));

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).commonValueCopied(value),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final simpleMode = SettingsService.instance.simpleMode;

    final formats = [
      ('HEX', ColorPickerService.getHex(widget.color)),
      ('RGB', ColorPickerService.getRgb(widget.color)),
      ('HSV', ColorPickerService.getHsv(widget.color)),
      ('HSL', ColorPickerService.getHsl(widget.color)),
    ];

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.paletteSelectedColorTitle,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 2),
        if (SettingsService.instance.colorNames)
          Text(
            ColorPickerService.colorName(widget.color),
            style: theme.textTheme.titleMedium?.copyWith(
              color: metro.inkSecondary,
            ),
          ),
        const SizedBox(height: 8),
        for (var i = 0; i < formats.length; i++)
          MetroFeather(
            index: i + 1,
            child: _buildFormatRow(
              context,
              label: formats[i].$1,
              value: formats[i].$2,
            ),
          ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _isSaving ? null : _toggleSavedColor,
          icon: Icon(
            _isSaved ? Icons.bookmark : Icons.bookmark_border,
            size: 18,
          ),
          label: Text(
            _isSaved ? l10n.commonSavedColor : l10n.commonSaveColor,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _copyAllFormats,
          icon: const Icon(Icons.copy_all_outlined, size: 18),
          label: Text(l10n.commonCopyAllFormats),
        ),
        if (!simpleMode) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _showMore = !_showMore;
              });
            },
            icon: Icon(
              _showMore ? Icons.expand_less : Icons.expand_more,
              size: 18,
            ),
            label: Text(l10n.commonMore),
          ),
        ],
        if (_showMore && !simpleMode) ...[
          if (widget.pixelPosition != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'X ${widget.pixelPosition!.dx.toInt()} · Y ${widget.pixelPosition!.dy.toInt()}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: metro.inkSecondary,
                ),
              ),
            ),
          _buildContrastLine(l10n.contrastOnWhite, Colors.white),
          _buildContrastLine(l10n.contrastOnBlack, Colors.black),
          const SizedBox(height: 20),
          Text(
            l10n.harmoniesTitle,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          _buildHarmonyRow(l10n.harmonyComplementary, [0, 180]),
          _buildHarmonyRow(l10n.harmonyAnalogous, [0, 30, 330]),
          _buildHarmonyRow(l10n.harmonyTriadic, [0, 120, 240]),
          _buildHarmonyRow(l10n.harmonySplitComplementary, [0, 150, 210]),
          _buildHarmonyRow(l10n.harmonyTetradic, [0, 90, 180, 270]),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 460) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSwatch(context),
              const SizedBox(width: 28),
              Expanded(child: details),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSwatch(context),
            const SizedBox(height: 20),
            details,
          ],
        );
      },
    );
  }
}
