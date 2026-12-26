import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

class ColorHistoryScreen extends StatefulWidget {
  const ColorHistoryScreen({
    super.key,
  });

  @override
  State<ColorHistoryScreen> createState() =>
      _ColorHistoryScreenState();
}

class _ColorHistoryScreenState
    extends State<ColorHistoryScreen> {
  List<Color> _savedColors = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadColors();
  }

  Future<void> _loadColors() async {
    final colors =
        await ColorHistoryService.getSavedColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColors = colors.reversed.toList();
      _isLoading = false;
    });
  }

  Future<void> _removeColor(Color color) async {
    final l10n = AppLocalizations.of(context);

    await ColorHistoryService.removeColor(color);

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColors.removeWhere(
        (savedColor) =>
            savedColor.toARGB32() ==
            color.toARGB32(),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.historyRemoved),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _clearHistory() async {
    if (_savedColors.isEmpty) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.historyClearTitle),
          content: Text(l10n.historyClearMessage),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(true),
              child: Text(l10n.commonClear),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    await ColorHistoryService.clearColors();

    if (!mounted) {
      return;
    }

    setState(() {
      _savedColors = [];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.historyCleared),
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

  Widget _buildColorTile(Color color) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);
    final outline = metro.divider;
    final value =
        SettingsService.instance.formatColor(color);
    final inkOnColor = MetroColors.inkOn(color);

    // A Metro live tile: the whole tile is the color, the label and
    // controls sit on top of it in a contrasting ink.
    return Material(
      color: color,
      child: InkWell(
        onTap: () => _copyColor(color),
        hoverColor: inkOnColor.withValues(alpha: 0.08),
        highlightColor: inkOnColor.withValues(alpha: 0.14),
        splashFactory: NoSplash.splashFactory,
        child: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: 12,
                right: 46,
                bottom: 12,
                child: Tooltip(
                  message: value,
                  child: Text(
                    value,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: inkOnColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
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
                  tooltip: l10n.commonRemoveColor,
                  onPressed: () => _removeColor(color),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  style: IconButton.styleFrom(
                    foregroundColor: inkOnColor,
                    overlayColor: inkOnColor.withValues(alpha: 0.16),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: inkOnColor,
                  ),
                ),
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: outline.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history_outlined,
              size: 60,
              color: metro.inkSecondary,
            ),
            const SizedBox(height: 20),
            Text(
              l10n.historyEmptyTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w300,
                color: metro.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.historyEmptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: metro.inkSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            24,
            20,
            16,
            10,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _isLoading
                      ? l10n.historyLoading
                      : _savedColors.isEmpty
                          ? l10n.historyNoColors
                          : _savedColors.length == 1
                              ? l10n.historyCountOne
                              : l10n.historyCountMany(
                                  _savedColors.length,
                                ),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w300,
                    color: metro.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_isLoading &&
                  _savedColors.isNotEmpty)
                TextButton.icon(
                  onPressed: _clearHistory,
                  icon: const Icon(
                    Icons.delete_sweep_outlined,
                  ),
                  label: Text(l10n.commonClear),
                ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: metro.accent,
                  ),
                )
              : _savedColors.isEmpty
                  ? _buildEmptyState(context)
                  : LayoutBuilder(
                      builder: (
                        context,
                        constraints,
                      ) {
                        final width =
                            constraints.maxWidth;

                        int crossAxisCount;

                        if (width >= 1000) {
                          crossAxisCount = 6;
                        } else if (width >= 700) {
                          crossAxisCount = 4;
                        } else if (width >= 450) {
                          crossAxisCount = 3;
                        } else {
                          crossAxisCount = 2;
                        }

                        return GridView.builder(
                          padding:
                              const EdgeInsets.fromLTRB(
                            24,
                            8,
                            24,
                            24,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount:
                                crossAxisCount,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1,
                          ),
                          itemCount:
                              _savedColors.length,
                          itemBuilder:
                              (context, index) {
                            return _buildColorTile(
                              _savedColors[index],
                            );
                          },
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
