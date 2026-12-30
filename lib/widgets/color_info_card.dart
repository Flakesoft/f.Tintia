import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/color_picker_service.dart';
import '../theme/metro_theme.dart';
import 'metro_feather.dart';

/// Details of the picked color: a large square swatch tile next to a
/// flat list of its HEX, RGB, HSV and HSL values. Tapping a row copies
/// that value.
class ColorInfoCard extends StatefulWidget {
  final Color color;

  const ColorInfoCard({
    super.key,
    required this.color,
  });

  @override
  State<ColorInfoCard> createState() => _ColorInfoCardState();
}

class _ColorInfoCardState extends State<ColorInfoCard> {
  bool _isSaved = false;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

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
