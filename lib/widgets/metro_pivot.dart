import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

class MetroPivotItem {
  final String label;

  const MetroPivotItem({
    required this.label,
  });
}

/// A horizontal Metro-style Pivot header used as the desktop/tablet
/// navigation.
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

    return Container(
      decoration: BoxDecoration(
        color: metro.canvas,
        border: Border(
          bottom: BorderSide(color: metro.divider),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(48, 24, 48, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(
            items.length,
            (index) {
              final item = items[index];
              final selected = index == selectedIndex;

              return Padding(
                padding: const EdgeInsets.only(right: 40),
                child: InkWell(
                  onTap: () => onSelected(index),
                  hoverColor: metro.hover,
                  highlightColor: metro.hover,
                  splashFactory: NoSplash.splashFactory,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 8,
                      bottom: 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label.toUpperCase(),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: selected ? 30 : 26,
                            fontWeight:
                                selected ? FontWeight.w300 : FontWeight.w200,
                            letterSpacing: 0.6,
                            color: selected
                                ? metro.ink
                                : metro.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          height: 3,
                          width: selected ? 64 : 0,
                          color: metro.accent,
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
    );
  }
}
