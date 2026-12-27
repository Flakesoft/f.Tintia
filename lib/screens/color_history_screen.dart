import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_tile.dart';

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
    final l10n = AppLocalizations.of(context);
    final value =
        SettingsService.instance.formatColor(color);
    final inkOnColor = MetroColors.inkOn(color);

    // A full-color Start tile: the value and remove control sit directly on
    // top of the color in a contrasting ink.
    return MetroTile(
      color: color,
      hoverBorderColor: inkOnColor,
      onTap: () => _copyColor(color),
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
            top: 4,
            right: 4,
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
                overlayColor: inkOnColor.withValues(alpha: 0.18),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                Icons.close,
                size: 18,
                color: inkOnColor,
              ),
            ),
          ),
        ],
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
            Container(
              width: 112,
              height: 112,
              color: metro.accent,
              child: Icon(
                Icons.history_outlined,
                size: 52,
                color: metro.onAccent,
              ),
            ),
            const SizedBox(height: 24),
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
            32,
            28,
            24,
            12,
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
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w200,
                    color: metro.ink,
                  ),
                  maxLines: 2,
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
                  child: Container(
                    width: 72,
                    height: 72,
                    color: metro.accent,
                    child: Center(
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: metro.onAccent,
                        ),
                      ),
                    ),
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
                            32,
                            12,
                            32,
                            32,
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
