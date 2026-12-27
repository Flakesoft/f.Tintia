import 'package:material_ui/material_ui.dart';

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

class _MetroAppBarButton extends StatefulWidget {
  final MetroCommand command;

  const _MetroAppBarButton({required this.command});

  @override
  State<_MetroAppBarButton> createState() =>
      _MetroAppBarButtonState();
}

class _MetroAppBarButtonState extends State<_MetroAppBarButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final enabled = widget.command.onPressed != null;
    final foreground = enabled
        ? metro.onAppBar
        : metro.onAppBar.withValues(alpha: 0.38);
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
          onTapDown: enabled
              ? (_) => setState(() => _pressed = true)
              : null,
          onTapUp: enabled
              ? (_) => setState(() => _pressed = false)
              : null,
          onTapCancel: enabled
              ? () => setState(() => _pressed = false)
              : null,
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
