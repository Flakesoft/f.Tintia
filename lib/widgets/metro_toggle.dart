import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';

/// The Windows 8 settings toggle: a pill-shaped track that fills with the
/// accent color when on, with a round thumb sliding inside it.
class MetroToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;

  const MetroToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);
    final enabled = onChanged != null;

    return Semantics(
      toggled: value,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 56,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: value && enabled ? metro.accent : Colors.transparent,
            border: Border.all(
              color: value && enabled ? metro.accent : metro.inkSecondary,
              width: 2,
            ),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                top: 2,
                bottom: 2,
                left: value ? 28 : 2,
                child: Container(
                  width: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value && enabled
                        ? metro.onAccent
                        : metro.inkSecondary,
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
