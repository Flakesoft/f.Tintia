import 'package:material_ui/material_ui.dart';

import '../theme/metro_theme.dart';
import 'metro_app_bar.dart';
import 'metro_pivot.dart';

/// Page chrome shared by every top-level page of the app: the Windows 8
/// pivot header on top and the bottom app bar below. Pages only supply
/// their [child] content and their app bar [commands].
class MetroPageScaffold extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final metro = MetroColors.of(context);

    return Scaffold(
      backgroundColor: metro.canvas,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MetroPivotHeader(
            selectedIndex: selectedIndex,
            onNavigate: onNavigate,
          ),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: MetroAppBar(commands: commands),
    );
  }
}
