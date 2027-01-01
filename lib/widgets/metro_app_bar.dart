import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/metro_theme.dart';

/// One command shown in a [MetroAppBar].
class MetroCommand {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const MetroCommand({
    required this.icon,
    required this.label,
    this.onPressed,
  });
}

/// The Windows 8 bottom app bar: a flat black bar along the bottom edge
/// holding circled icon buttons with a small label underneath each glyph.
///
/// Every page uses this same bar for its commands, replacing the mix of
/// floating buttons, popup menus and top-bar actions other apps attach to
/// the old hamburger pattern.
class MetroAppBar extends StatelessWidget {
  final List<MetroCommand> commands;

  const MetroAppBar({
    super.key,
    required this.commands,
  });

  @override
  Widget build(BuildContext context) {
    if (commands.isEmpty) {
      return const SizedBox.shrink();
    }

    final metro = MetroColors.of(context);

    return ColoredBox(
      color: metro.appBarBg,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Row(
            children: [
              for (var i = 0; i < commands.length; i++) ...[
                if (i > 0) const SizedBox(width: 20),
                _MetroAppBarButton(command: commands[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The Windows 8 top app bar: a flat dark bar across the top edge with a
/// circled back button on the left, the current page title, and plain
/// text navigation links on the right. Like the bottom bar it is hidden
/// by default and only appears on an edge swipe, edge hover or
/// right-click.
class MetroTopAppBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  const MetroTopAppBar({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    final labels = [
      l10n.navHome,
      l10n.navColorPalette,
      l10n.navMixer,
      l10n.navGradientLab,
      l10n.navSavedColors,
      l10n.navSettings,
    ];

    final foreground = metro.onAppBar;
    final onHome = selectedIndex == 0;

    return ColoredBox(
      color: metro.appBarBg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Semantics(
                button: true,
                enabled: !onHome,
                label: labels.first,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onHome ? null : () => onNavigate(0),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: foreground.withValues(
                          alpha: onHome ? 0.38 : 1,
                        ),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: foreground.withValues(
                        alpha: onHome ? 0.38 : 1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Text(
                labels[selectedIndex],
                style: theme.textTheme.titleLarge?.copyWith(
                  color: foreground,
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < labels.length; i++)
                          InkWell(
                            onTap:
                                i == selectedIndex ? null : () => onNavigate(i),
                            hoverColor: foreground.withValues(alpha: 0.10),
                            highlightColor: foreground.withValues(alpha: 0.16),
                            splashFactory: NoSplash.splashFactory,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 22,
                              ),
                              child: Text(
                                labels[i],
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: i == selectedIndex
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: foreground.withValues(
                                    alpha: i == selectedIndex ? 0.95 : 0.62,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetroAppBarButton extends StatefulWidget {
  final MetroCommand command;

  const _MetroAppBarButton({required this.command});

  @override
  State<_MetroAppBarButton> createState() => _MetroAppBarButtonState();
}

class _MetroAppBarButtonState extends State<_MetroAppBarButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final enabled = widget.command.onPressed != null;
    final foreground =
        enabled ? metro.onAppBar : metro.onAppBar.withValues(alpha: 0.38);
    final filled = enabled && (_hovered || _pressed);

    return Tooltip(
      message: widget.command.label,
      child: MouseRegion(
        onEnter: (_) {
          if (!_hovered && enabled) {
            setState(() => _hovered = true);
          }
        },
        onExit: (_) {
          if (_hovered) {
            setState(() => _hovered = false);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.command.onPressed,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          child: Semantics(
            button: true,
            enabled: enabled,
            label: widget.command.label,
            child: SizedBox(
              width: 72,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? foreground : Colors.transparent,
                      border: Border.all(color: foreground, width: 2),
                    ),
                    child: Icon(
                      widget.command.icon,
                      size: 22,
                      color: filled ? metro.appBarBg : foreground,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.command.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
