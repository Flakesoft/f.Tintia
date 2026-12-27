import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/companion_tile_grid.dart';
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
              tooltip: l10n.commonRemoveColor,
              onPressed: () => _removeColor(color),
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
              icon: Icon(
                Icons.close,
                size: 16,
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
            l10n.navSavedColors,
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
              color: metro.tile,
              child: Icon(
                Icons.history_outlined,
                size: 52,
                color: metro.onTile,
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

    final statusText = _isLoading
        ? l10n.historyLoading
        : _savedColors.isEmpty
            ? l10n.historyNoColors
            : _savedColors.length == 1
                ? l10n.historyCountOne
                : l10n.historyCountMany(
                    _savedColors.length,
                  );

    return ColoredBox(
      color: metro.companionCanvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildHeading(context, l10n),
                ),
                if (!_isLoading && _savedColors.isNotEmpty)
                  TextButton.icon(
                    onPressed: _clearHistory,
                    icon: const Icon(
                      Icons.delete_sweep_outlined,
                      size: 20,
                    ),
                    label: Text(l10n.commonClear),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 0, 24, 16),
            child: Text(
              statusText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w400,
                color: metro.inkSecondary,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      color: metro.tile,
                      child: Center(
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: metro.onTile,
                          ),
                        ),
                      ),
                    ),
                  )
                : _savedColors.isEmpty
                    ? _buildEmptyState(context)
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          24,
                          0,
                          24,
                          32,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints:
                                const BoxConstraints(maxWidth: 1400),
                            child: CompanionTileGrid(
                              children: _savedColors
                                  .map(_buildColorTile)
                                  .toList(),
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
