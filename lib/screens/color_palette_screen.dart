import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/companion_tile_grid.dart';
import '../widgets/metro_tile.dart';

class ColorPaletteScreen extends StatefulWidget {
  final ImageState? imageState;
  final List<Color> palette;
  final bool isPaletteLoading;
  final bool isLoadingImage;
  final VoidCallback onSelectImage;
  final VoidCallback onRefreshPalette;
  final VoidCallback onGoHome;

  const ColorPaletteScreen({
    super.key,
    required this.imageState,
    required this.palette,
    required this.isPaletteLoading,
    required this.isLoadingImage,
    required this.onSelectImage,
    required this.onRefreshPalette,
    required this.onGoHome,
  });

  @override
  State<ColorPaletteScreen> createState() =>
      _ColorPaletteScreenState();
}

class _ColorPaletteScreenState
    extends State<ColorPaletteScreen> {
  Set<int> _savedColors = {};
  bool _isSavingAll = false;
  int _savedLoadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedColors();
  }

  @override
  void didUpdateWidget(
    covariant ColorPaletteScreen oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.palette != widget.palette ||
        oldWidget.imageState?.path !=
            widget.imageState?.path) {
      _loadSavedColors();
    }
  }

  Future<void> _loadSavedColors() async {
    final generation = ++_savedLoadGeneration;

    final colors =
        await ColorHistoryService.getSavedColors();

    if (!mounted ||
        generation != _savedLoadGeneration) {
      return;
    }

    setState(() {
      _savedColors = colors
          .map((color) => color.toARGB32())
          .toSet();
    });
  }

  Future<void> _toggleSavedColor(Color color) async {
    final l10n = AppLocalizations.of(context);
    _savedLoadGeneration++;

    final argb = color.toARGB32();
    final isSaved = _savedColors.contains(argb);

    if (isSaved) {
      await ColorHistoryService.removeColor(color);
    } else {
      await ColorHistoryService.saveColor(color);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      if (isSaved) {
        _savedColors.remove(argb);
      } else {
        _savedColors.add(argb);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isSaved
              ? l10n.commonColorRemovedFromSaved
              : l10n.commonColorSaved,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveAllColors() async {
    if (widget.palette.isEmpty || _isSavingAll) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    setState(() {
      _isSavingAll = true;
    });

    _savedLoadGeneration++;

    final added = await ColorHistoryService.saveColors(
      widget.palette,
    );

    await _loadSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _isSavingAll = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added == 0
              ? l10n.paletteAllSaved
              : added == 1
                  ? l10n.paletteSavedCountOne
                  : l10n.paletteSavedCountMany(added),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyColor(Color color) async {
    final l10n = AppLocalizations.of(context);
    final value =
        SettingsService.instance.formatColor(color);

    await Clipboard.setData(
      ClipboardData(text: value),
    );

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

  Widget _buildPaletteTile(Color color) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final value =
        SettingsService.instance.formatColor(color);
    final isSaved =
        _savedColors.contains(color.toARGB32());
    final inkOnColor = MetroColors.inkOn(color);

    return MetroTile(
      color: color,
      hoverBorderColor: inkOnColor,
      onTap: () => _copyColor(color),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 8,
            right: 34,
            bottom: 8,
            child: Tooltip(
              message: value,
              child: Text(
                value,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: inkOnColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton(
              tooltip: isSaved
                  ? l10n.commonRemoveSavedColor
                  : l10n.commonSaveColor,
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
              onPressed: () =>
                  _toggleSavedColor(color),
              icon: Icon(
                isSaved
                    ? Icons.bookmark
                    : Icons.bookmark_border,
                size: 18,
                color: inkOnColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeading(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            l10n.navColorPalette,
            style: theme.textTheme.displaySmall?.copyWith(
              fontSize: 44,
              fontWeight: FontWeight.w200,
              letterSpacing: -0.5,
              height: 1.05,
              color: metro.heading,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            'f.Tintia',
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.2,
              color: metro.heading,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required List<Widget> actions,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                color: metro.tile,
                child: Icon(
                  icon,
                  size: 44,
                  color: metro.onTile,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w300,
                  color: metro.ink,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: metro.inkSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(
    BuildContext context, {
    required String message,
  }) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            color: metro.tile,
            child: Center(
              child: SizedBox(
                width: 42,
                height: 42,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: metro.onTile,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            message,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w400,
              color: metro.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaletteContent(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildHeading(context, l10n),
                  ),
                  IconButton(
                    tooltip: l10n.commonRebuildPalette,
                    onPressed: widget.onRefreshPalette,
                    icon: Icon(
                      Icons.refresh,
                      color: metro.inkSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                widget.palette.length == 1
                    ? l10n.paletteSummaryOne
                    : l10n.paletteSummaryMany(
                        widget.palette.length,
                      ),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  color: metro.inkSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _isSavingAll
                        ? null
                        : _saveAllColors,
                    icon: const Icon(
                      Icons.bookmark_add_outlined,
                      size: 18,
                    ),
                    label: Text(
                      l10n.commonSaveAllColors,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.onGoHome,
                    icon: const Icon(
                      Icons.arrow_back,
                      size: 18,
                    ),
                    label: Text(l10n.commonGoToHome),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              CompanionTileGrid(
                children: widget.palette
                    .map(_buildPaletteTile)
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    Widget content;

    if (widget.isLoadingImage) {
      content = _buildLoadingState(
        context,
        message: l10n.loadingImage,
      );
    } else if (widget.imageState == null) {
      content = _buildMessageState(
        context,
        icon: Icons.palette_outlined,
        title: l10n.paletteNoImageTitle,
        message: l10n.paletteNoImageMessage(
          'f.Tintia',
        ),
        actions: [
          FilledButton.icon(
            onPressed: widget.onSelectImage,
            icon: const Icon(Icons.image),
            label: Text(l10n.commonSelectImage),
          ),
          TextButton(
            onPressed: widget.onGoHome,
            child: Text(l10n.commonGoToHome),
          ),
        ],
      );
    } else if (widget.isPaletteLoading) {
      content = _buildLoadingState(
        context,
        message: l10n.paletteBuilding,
      );
    } else if (widget.palette.isEmpty) {
      content = _buildMessageState(
        context,
        icon: Icons.colorize_outlined,
        title: l10n.paletteNoColorsTitle,
        message: l10n.paletteNoColorsMessage,
        actions: [
          FilledButton.icon(
            onPressed: widget.onRefreshPalette,
            icon: const Icon(Icons.refresh),
            label: Text(
              l10n.commonRebuildPalette,
            ),
          ),
          TextButton.icon(
            onPressed: widget.onSelectImage,
            icon: const Icon(Icons.image),
            label: Text(
              l10n.commonPickAnotherImage,
            ),
          ),
        ],
      );
    } else {
      content = _buildPaletteContent(context, l10n);
    }

    return ColoredBox(
      color: metro.companionCanvas,
      child: content,
    );
  }
}
