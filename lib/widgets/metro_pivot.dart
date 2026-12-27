import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

class MetroPivotItem {
  final String label;

  const MetroPivotItem({
    required this.label,
  });
}

/// A Windows 8 style Pivot header: a solid accent band with large light
/// typography and a horizontal row of page titles.
class MetroPivot extends StatelessWidget {
  final List<MetroPivotItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const MetroPivot({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);

    return ColoredBox(
      color: metro.accent,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 16, 32, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'f.Tintia',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.6,
                  color: metro.onAccent,
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(
                    items.length,
                    (index) {
                      final item = items[index];
                      final selected = index == selectedIndex;
                      final foreground = selected
                          ? metro.onAccent
                          : metro.onAccent.withValues(alpha: 0.62);

                      return Padding(
                        padding: const EdgeInsets.only(right: 36),
                        child: InkWell(
                          onTap: () => onSelected(index),
                          hoverColor:
                              metro.onAccent.withValues(alpha: 0.10),
                          highlightColor:
                              metro.onAccent.withValues(alpha: 0.16),
                          splashFactory: NoSplash.splashFactory,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              top: 4,
                              bottom: 14,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.label,
                                  style: theme.textTheme.headlineLarge
                                      ?.copyWith(
                                    fontSize: selected ? 36 : 28,
                                    fontWeight: selected
                                        ? FontWeight.w400
                                        : FontWeight.w200,
                                    letterSpacing: 0,
                                    color: foreground,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                AnimatedContainer(
                                  duration:
                                      const Duration(milliseconds: 180),
                                  curve: Curves.easeOut,
                                  height: 5,
                                  width: selected ? 72 : 0,
                                  color: metro.onAccent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
