import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';
import '../widgets/desktop_color_panel.dart';
import '../widgets/image_section.dart';

class DesktopHomeLayout extends StatelessWidget {
  final ImageState? imageState;

  final bool isLoading;

  final GlobalKey imageKey;

  final TransformationController
      transformationController;

  final GestureTapUpCallback onImageTap;

  final VoidCallback onSelectImage;

  final List<Color> palette;

  final bool isPaletteLoading;

  final VoidCallback onOpenPalette;

  const DesktopHomeLayout({
    super.key,
    required this.imageState,
    required this.isLoading,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    required this.palette,
    required this.isPaletteLoading,
    required this.onOpenPalette,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(48, 28, 48, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'f.Tintia',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 44,
                    fontWeight: FontWeight.w200,
                    letterSpacing: -0.5,
                    color: metro.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.settingsTagline,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                    color: metro.inkSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                Center(
                  child: ImageSection(
                    isLoading: isLoading,
                    imageState: imageState,
                    imageKey: imageKey,
                    transformationController:
                        transformationController,
                    onImageTap: onImageTap,
                    onSelectImage: onSelectImage,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          width: 340,
          child: DesktopColorPanel(
            imageState: imageState,
            palette: palette,
            isPaletteLoading: isPaletteLoading,
            onOpenPalette: onOpenPalette,
          ),
        ),
      ],
    );
  }
}
