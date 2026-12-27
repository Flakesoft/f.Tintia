import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/image_state.dart';
import '../theme/metro_theme.dart';
import '../widgets/color_info_card.dart';
import '../widgets/image_section.dart';
import '../widgets/metro_circle_button.dart';
import '../widgets/palette_track_list.dart';

class DesktopHomeLayout extends StatelessWidget {
  final ImageState? imageState;

  final bool isLoading;

  final GlobalKey imageKey;

  final TransformationController
      transformationController;

  final GestureTapUpCallback onImageTap;

  final VoidCallback onSelectImage;

  final VoidCallback onRefreshPalette;

  final List<Color> palette;

  final bool isPaletteLoading;

  final VoidCallback onOpenPalette;

  final VoidCallback onOpenSavedColors;

  const DesktopHomeLayout({
    super.key,
    required this.imageState,
    required this.isLoading,
    required this.imageKey,
    required this.transformationController,
    required this.onImageTap,
    required this.onSelectImage,
    required this.onRefreshPalette,
    required this.palette,
    required this.isPaletteLoading,
    required this.onOpenPalette,
    required this.onOpenSavedColors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return ColoredBox(
      color: metro.canvas,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 400,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MetroCircleButton(
                            icon: Icons.image_outlined,
                            tooltip: imageState == null
                                ? l10n.commonSelectImage
                                : l10n.commonPickAnotherImage,
                            onTap: isLoading ? null : onSelectImage,
                          ),
                          const SizedBox(height: 16),
                          ImageSection(
                            isLoading: isLoading,
                            imageState: imageState,
                            imageKey: imageKey,
                            transformationController:
                                transformationController,
                            onImageTap: onImageTap,
                            onSelectImage: onSelectImage,
                            showSelectButton: false,
                            maxHeight: 400,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 40),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'f.Tintia',
                              style: theme.textTheme.headlineLarge
                                  ?.copyWith(
                                fontSize: 36,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.5,
                                height: 1.1,
                                color: metro.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.settingsTagline,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w300,
                                color: metro.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                MetroCircleButton(
                                  icon: Icons.refresh,
                                  tooltip: l10n.commonRebuildPalette,
                                  onTap: imageState == null
                                      ? null
                                      : onRefreshPalette,
                                ),
                                const SizedBox(width: 12),
                                MetroCircleButton(
                                  icon: Icons.palette_outlined,
                                  tooltip: l10n.navColorPalette,
                                  onTap: imageState == null
                                      ? null
                                      : onOpenPalette,
                                ),
                                const SizedBox(width: 12),
                                MetroCircleButton(
                                  icon: Icons.bookmark_border,
                                  tooltip: l10n.navSavedColors,
                                  onTap: onOpenSavedColors,
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            if (imageState == null) ...[
                              FilledButton.icon(
                                onPressed: isLoading ? null : onSelectImage,
                                icon: const Icon(Icons.image_outlined),
                                label: Text(l10n.commonSelectImage),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.paletteSelectImageHint,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: metro.inkSecondary,
                                ),
                              ),
                            ] else if (imageState!.selectedColor == null)
                              _buildPickHint(context)
                            else
                              ColorInfoCard(
                                color: imageState!.selectedColor!,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (imageState != null) ...[
                  const SizedBox(height: 28),
                  PaletteTrackList(
                    palette: palette,
                    isLoading: isPaletteLoading,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPickHint(BuildContext context) {
    final theme = Theme.of(context);
    final metro = MetroColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.all(20),
      color: metro.tile,
      child: Row(
        children: [
          Icon(
            Icons.colorize_outlined,
            size: 32,
            color: metro.onTile,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              l10n.paletteClickToPick,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: metro.onTile,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
