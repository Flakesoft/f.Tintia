import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/color_picker_service.dart';
import '../theme/metro_theme.dart';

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
  final PageController _pageController = PageController();

  int _currentPage = 0;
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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
          _isSaved
              ? l10n.commonColorSaved
              : l10n.commonColorRemoved,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyText(
    BuildContext context,
    String text,
    String label,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: text),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)
              .commonFormatCopied(label),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildFormatPage(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: metro.inkSecondary,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: () => _copyText(
            context,
            value,
            label,
          ),
          hoverColor: metro.hover,
          highlightColor: metro.hover,
          splashFactory: NoSplash.splashFactory,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: metro.canvas,
              border: Border.all(color: metro.divider),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: metro.ink,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.copy,
                  size: 16,
                  color: metro.inkSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    final hex = ColorPickerService.getHex(widget.color);
    final rgb = ColorPickerService.getRgb(widget.color);
    final hsv = ColorPickerService.getHsv(widget.color);
    final hsl = ColorPickerService.getHsl(widget.color);

    final pages = [
      _buildFormatPage(
        context,
        label: 'HEX',
        value: hex,
      ),
      _buildFormatPage(
        context,
        label: 'RGB',
        value: rgb,
      ),
      _buildFormatPage(
        context,
        label: 'HSV',
        value: hsv,
      ),
      _buildFormatPage(
        context,
        label: 'HSL',
        value: hsl,
      ),
    ];

    return Column(
      children: [
        // Metro-style live tile: flat color block with its value inside it.
        Container(
          width: 132,
          height: 132,
          padding: const EdgeInsets.all(10),
          alignment: Alignment.bottomLeft,
          decoration: BoxDecoration(
            color: widget.color,
            border: Border.all(color: metro.divider),
          ),
          child: Text(
            hex.toUpperCase(),
            style: TextStyle(
              color: MetroColors.inkOn(widget.color),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),

        const SizedBox(height: 16),

        FilledButton.icon(
          onPressed: _isSaving ? null : _toggleSavedColor,
          icon: Icon(
            _isSaved ? Icons.bookmark : Icons.bookmark_border,
          ),
          label: Text(
            _isSaved
                ? l10n.commonSavedColor
                : l10n.commonSaveColor,
          ),
        ),

        const SizedBox(height: 4),

        if (_isSaved)
          TextButton(
            onPressed: _isSaving ? null : _toggleSavedColor,
            child: Text(
              l10n.commonRemoveSavedColor,
            ),
          ),

        const SizedBox(height: 8),

        SizedBox(
          height: 104,
          child: PageView.builder(
            controller: _pageController,
            itemCount: pages.length,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemBuilder: (context, index) {
              return pages[index];
            },
          ),
        ),

        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            pages.length,
            (index) {
              final selected = _currentPage == index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: selected ? 20 : 6,
                height: 3,
                color: selected ? metro.accent : metro.divider,
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        Text(
          l10n.paletteSwipeHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: metro.inkSecondary,
          ),
        ),
      ],
    );
  }
}
