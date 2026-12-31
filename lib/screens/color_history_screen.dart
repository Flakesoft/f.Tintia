import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/color_format.dart';
import '../services/color_history_service.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import '../widgets/metro_app_bar.dart';
import '../widgets/metro_dialog.dart';
import '../widgets/metro_color_tile.dart';
import '../widgets/metro_empty_state.dart';
import '../widgets/metro_page_scaffold.dart';
import '../widgets/metro_progress.dart';

class ColorHistoryScreen extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  const ColorHistoryScreen({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  @override
  State<ColorHistoryScreen> createState() => _ColorHistoryScreenState();
}

class _ColorHistoryScreenState extends State<ColorHistoryScreen> {
  List<Color> _savedColors = [];
  bool _isLoading = true;
  String _query = '';

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadColors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadColors() async {
    final colors = await ColorHistoryService.getSavedColors();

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
        (savedColor) => savedColor.toARGB32() == color.toARGB32(),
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

    final shouldClear = await showMetroDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.historyClearTitle),
          content: Text(l10n.historyClearMessage),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.commonClear),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    // Snapshot in storage order (oldest first) so undo restores the
    // exact list, order included.
    final snapshot = _savedColors.reversed.toList();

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
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: l10n.commonUndo,
          onPressed: () async {
            await ColorHistoryService.saveColors(snapshot);
            await _loadColors();
          },
        ),
      ),
    );
  }

  Future<void> _copyHex(Color color) async {
    final l10n = AppLocalizations.of(context);
    final value = ColorFormat.hex.format(color);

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
                : l10n.historyCountMany(_savedColors.length);

    final Widget content;
    if (_isLoading) {
      content = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MetroDotsProgress(),
            const SizedBox(height: 20),
            Text(
              l10n.historyLoading,
              style: theme.textTheme.headlineSmall,
            ),
          ],
        ),
      );
    } else if (_savedColors.isEmpty) {
      content = MetroEmptyState(
        icon: Icons.history_outlined,
        title: l10n.historyEmptyTitle,
        message: l10n.historyEmptyMessage,
        actions: [
          FilledButton(
            onPressed: () => widget.onNavigate(0),
            child: Text(l10n.commonGoToHome),
          ),
        ],
      );
    } else {
      final normalizedQuery = _query.trim().toLowerCase();
      final visibleColors = normalizedQuery.isEmpty
          ? _savedColors
          : _savedColors
              .where(
                (color) => SettingsService.instance
                    .formatColor(color)
                    .toLowerCase()
                    .contains(normalizedQuery),
              )
              .toList();

      content = LayoutBuilder(
        builder: (context, constraints) {
          final margin = MetroLayout.pageMargin(constraints.maxWidth);

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(margin, 8, margin, 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      statusText,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: metro.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _query = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: l10n.historySearchHint,
                        prefixIcon: const Icon(
                          Icons.search,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (visibleColors.isEmpty)
                      Text(
                        l10n.historyNoColors,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: metro.inkSecondary,
                        ),
                      )
                    else
                      MetroTileGrid(
                        children: visibleColors.map((color) {
                          return MetroColorTile(
                            color: color,
                            label: SettingsService.instance.formatColor(color),
                            onTap: () => _copyColor(color),
                            onLongPress: () => _copyHex(color),
                            actionIcon: Icons.close,
                            actionTooltip: l10n.commonRemoveColor,
                            onAction: () => _removeColor(color),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }

    return MetroPageScaffold(
      selectedIndex: widget.selectedIndex,
      onNavigate: widget.onNavigate,
      commands: [
        MetroCommand(
          icon: Icons.delete_sweep_outlined,
          label: l10n.commonClear,
          onPressed: _isLoading || _savedColors.isEmpty ? null : _clearHistory,
        ),
        MetroCommand(
          icon: Icons.home_outlined,
          label: l10n.commonGoToHome,
          onPressed: () => widget.onNavigate(0),
        ),
      ],
      child: content,
    );
  }
}
