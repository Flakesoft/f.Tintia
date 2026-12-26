import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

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
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final value =
        SettingsService.instance.formatColor(color);
    final isSaved =
        _savedColors.contains(color.toARGB32());
    final inkOnColor = MetroColors.inkOn(color);

    return Container(
      decoration: BoxDecoration(
        color: metro.canvas,
        border: Border.all(color: metro.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1.35,
            child: Material(
              color: color,
              child: InkWell(
                onTap: () => _copyColor(color),
                hoverColor: inkOnColor.withValues(alpha: 0.10),
                highlightColor: inkOnColor.withValues(alpha: 0.16),
                splashFactory: NoSplash.splashFactory,
                child: const SizedBox.expand(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              10,
              4,
              2,
              4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: value,
                    child: Text(
                      value,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: metro.ink,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: isSaved
                      ? l10n.commonRemoveSavedColor
                      : l10n.commonSaveColor,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  style: IconButton.styleFrom(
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
                    color: isSaved
                        ? metro.accent
                        : metro.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
              Icon(
                icon,
                size: 56,
                color: metro.inkSecondary,
              ),
              const SizedBox(height: 20),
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
          CircularProgressIndicator(
            color: metro.accent,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    if (widget.isLoadingImage) {
      return _buildLoadingState(
        context,
        message: l10n.loadingImage,
      );
    }

    if (widget.imageState == null) {
      return _buildMessageState(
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
    }

    if (widget.isPaletteLoading) {
      return _buildLoadingState(
        context,
        message: l10n.paletteBuilding,
      );
    }

    if (widget.palette.isEmpty) {
      return _buildMessageState(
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
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      children: [
        Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.paletteTitle,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w300,
                              color: metro.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.palette.length == 1
                                ? l10n.paletteSummaryOne
                                : l10n.paletteSummaryMany(
                                    widget.palette.length,
                                  ),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: metro.inkSecondary,
                            ),
                          ),
                        ],
                      ),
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
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;

                    int columns;

                    if (width >= 1000) {
                      columns = 6;
                    } else if (width >= 760) {
                      columns = 5;
                    } else if (width >= 560) {
                      columns = 4;
                    } else if (width >= 420) {
                      columns = 3;
                    } else {
                      columns = 2;
                    }

                    const spacing = 8.0;
                    final itemWidth =
                        (width - spacing * (columns - 1)) /
                            columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: widget.palette
                          .map(
                            (color) => SizedBox(
                              width: itemWidth,
                              child: _buildPaletteTile(
                                color,
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _isSavingAll
                        ? null
                        : _saveAllColors,
                    icon: const Icon(
                      Icons.bookmark_add_outlined,
                    ),
                    label: Text(
                      l10n.commonSaveAllColors,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
