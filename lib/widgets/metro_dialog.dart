import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/settings_service.dart';
import '../theme/metro_theme.dart';

/// Asks before a destructive action ("delete this?" / "this cannot be
/// undone."). Returns true only when the user confirms.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
}) async {
  if (!SettingsService.instance.askBeforeDelete) {
    return true;
  }

  final l10n = AppLocalizations.of(context);
  final confirmed = await showMetroDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(l10n.deleteConfirmMessage),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.commonDelete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Shows a dialog with the Windows Phone swivel entrance: the dialog
/// turns in about its horizontal center axis (-45 degrees to flat,
/// 350 ms, ease-out) over a dimmed backdrop, like WP dialogs/pickers.
Future<T?> showMetroDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: MetroMotion.turnstileInCurve,
      );
      final angle = -45 * (1 - curved.value) * math.pi / 180;
      final matrix = Matrix4.identity()
        ..setEntry(3, 2, 1 / MetroMotion.perspective)
        ..rotateX(angle);

      return Opacity(
        opacity: (animation.value * 2).clamp(0.0, 1.0),
        child: Transform(
          transform: matrix,
          alignment: Alignment.center,
          child: child,
        ),
      );
    },
  );
}
