import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';
import 'metro_app_bar.dart';
import 'metro_pivot.dart';

/// Set by widgets that handle a right-click themselves (tiles with a
/// long-press action, chips, ...) so the scaffold's right-click app-bar
/// toggle doesn't also fire for the same click.
class MetroSecondaryTapSuppressor {
  static bool suppressNext = false;
}

/// Page chrome shared by every top-level page of the app: the Windows 8
/// pivot header, plus the top and bottom app bars.
///
/// Like a real Windows 8 app, the app bars are not permanently visible.
/// They slide in over the content when the pointer reaches the top or
/// bottom edge (mouse hover), when the user swipes in from an edge
/// (touch), or when the user right-clicks (desktop). They slide away
/// again when the pointer leaves, or after a few seconds on touch.
class MetroPageScaffold extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final List<MetroCommand> commands;
  final Widget child;

  const MetroPageScaffold({
    super.key,
    required this.selectedIndex,
    required this.onNavigate,
    this.commands = const [],
    required this.child,
  });

  @override
  State<MetroPageScaffold> createState() => _MetroPageScaffoldState();
}

class _MetroPageScaffoldState extends State<MetroPageScaffold> {
  bool _topVisible = false;
  bool _bottomVisible = false;

  Timer? _topTimer;
  Timer? _bottomTimer;

  static const Duration _hoverHideDelay = Duration(milliseconds: 500);
  static const Duration _touchHideDelay = Duration(seconds: 3);

  @override
  void dispose() {
    _topTimer?.cancel();
    _bottomTimer?.cancel();
    super.dispose();
  }

  void _showTop({bool timed = false}) {
    _topTimer?.cancel();
    if (!_topVisible) {
      setState(() => _topVisible = true);
    }
    if (timed) {
      _topTimer = Timer(_touchHideDelay, () {
        if (mounted) {
          setState(() => _topVisible = false);
        }
      });
    }
  }

  void _scheduleHideTop() {
    _topTimer?.cancel();
    _topTimer = Timer(_hoverHideDelay, () {
      if (mounted) {
        setState(() => _topVisible = false);
      }
    });
  }

  void _showBottom({bool timed = false}) {
    _bottomTimer?.cancel();
    if (!_bottomVisible) {
      setState(() => _bottomVisible = true);
    }
    if (timed) {
      _bottomTimer = Timer(_touchHideDelay, () {
        if (mounted) {
          setState(() => _bottomVisible = false);
        }
      });
    }
  }

  void _scheduleHideBottom() {
    _bottomTimer?.cancel();
    _bottomTimer = Timer(_hoverHideDelay, () {
      if (mounted) {
        setState(() => _bottomVisible = false);
      }
    });
  }

  void _toggleBoth() {
    if (MetroSecondaryTapSuppressor.suppressNext) {
      MetroSecondaryTapSuppressor.suppressNext = false;
      return;
    }

    if (_topVisible || _bottomVisible) {
      _topTimer?.cancel();
      _bottomTimer?.cancel();
      setState(() {
        _topVisible = false;
        _bottomVisible = false;
      });
    } else {
      _showTop(timed: true);
      _showBottom(timed: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);

    return Scaffold(
      backgroundColor: metro.canvas,
      body: GestureDetector(
        onSecondaryTapDown: (_) => _toggleBoth(),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MetroPivotHeader(
                  selectedIndex: widget.selectedIndex,
                  onNavigate: widget.onNavigate,
                ),
                Expanded(child: widget.child),
              ],
            ),
            // Top edge zone: hover or swipe down reveals the top bar.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: MouseRegion(
                onEnter: (_) => _showTop(),
                onExit: (_) => _scheduleHideTop(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    if ((details.primaryDelta ?? 0) > 4) {
                      _showTop(timed: true);
                    }
                  },
                  child: SizedBox(
                    height: 28,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ColoredBox(
                        color: metro.ink.withValues(
                          alpha: _topVisible ? 0 : 0.18,
                        ),
                        child: const SizedBox(
                          height: 6,
                          width: double.infinity,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Bottom edge zone: hover or swipe up reveals the bottom bar.
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: MouseRegion(
                onEnter: (_) => _showBottom(),
                onExit: (_) => _scheduleHideBottom(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    if ((details.primaryDelta ?? 0) < -4) {
                      _showBottom(timed: true);
                    }
                  },
                  child: SizedBox(
                    height: 28,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ColoredBox(
                        color: metro.ink.withValues(
                          alpha: _bottomVisible ? 0 : 0.18,
                        ),
                        child: const SizedBox(
                          height: 6,
                          width: double.infinity,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Windows Phone style ellipsis button: while the bottom
            // app bar is hidden, "..." stays at the bottom-right corner
            // and tapping it opens the bar.
            if (widget.commands.isNotEmpty)
              Positioned(
                right: 16,
                bottom: 16,
                child: Visibility(
                  visible: !_bottomVisible,
                  child: Tooltip(
                    message: AppLocalizations.of(context).commonOpenMenu,
                    child: Semantics(
                      button: true,
                      label: AppLocalizations.of(context).commonOpenMenu,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _showBottom(timed: true),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: metro.appBarBg,
                          ),
                          child: Icon(
                            Icons.more_horiz,
                            size: 20,
                            color: metro.onAppBar,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            // Top app bar, sliding over the pivot header area.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_topVisible,
                child: MouseRegion(
                  onEnter: (_) => _showTop(),
                  onExit: (_) => _scheduleHideTop(),
                  child: AnimatedSlide(
                    offset: _topVisible ? Offset.zero : const Offset(0, -1),
                    duration: SettingsService.instance.reduceMotion
                        ? Duration.zero
                        : MetroMotion.pageDuration,
                    curve: MetroMotion.pageCurve,
                    child: MetroTopAppBar(
                      selectedIndex: widget.selectedIndex,
                      onNavigate: widget.onNavigate,
                    ),
                  ),
                ),
              ),
            ),
            // Bottom app bar, sliding over the bottom of the content.
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_bottomVisible,
                child: MouseRegion(
                  onEnter: (_) => _showBottom(),
                  onExit: (_) => _scheduleHideBottom(),
                  child: AnimatedSlide(
                    offset: _bottomVisible ? Offset.zero : const Offset(0, 1),
                    duration: SettingsService.instance.reduceMotion
                        ? Duration.zero
                        : MetroMotion.pageDuration,
                    curve: MetroMotion.pageCurve,
                    child: MetroAppBar(commands: widget.commands),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
