import 'package:material_ui/material_ui.dart';

/// Windows 8 / Xbox Music design tokens used across the app.
///
/// The interface is built from a dark charcoal sidebar, a light content canvas,
/// flat square tiles and a small set of strong accent colors.
class MetroColors {
  const MetroColors({
    required this.canvas,
    required this.companionCanvas,
    required this.subtle,
    required this.rowAlt,
    required this.ink,
    required this.inkSecondary,
    required this.divider,
    required this.accent,
    required this.onAccent,
    required this.tile,
    required this.onTile,
    required this.hover,
    required this.heading,
  });

  /// Main page background (#EBEBEB in light mode).
  final Color canvas;

  /// Slightly lighter canvas used by Xbox Companion style pages.
  final Color companionCanvas;

  /// Slightly darker flat surface used for rows, inputs and placeholders.
  final Color subtle;

  /// Alternating row background for playlist style lists.
  final Color rowAlt;

  /// Primary text color.
  final Color ink;

  /// Secondary text color.
  final Color inkSecondary;

  /// Hairline borders and separators.
  final Color divider;

  /// The single Metro accent color (used for selections and buttons).
  final Color accent;

  /// Text/icon color on top of [accent].
  final Color onAccent;

  /// The full-color tile green used by Start style tiles.
  final Color tile;

  /// Text/icon color on top of [tile].
  final Color onTile;

  /// Hover / pressed wash.
  final Color hover;

  /// Very light heading color used by Companion style pages.
  final Color heading;

  /// Fixed dark sidebar colors.
  static const Color sidebar = Color(0xFF222222);
  static const Color sidebarAlt = Color(0xFF333333);
  static const Color sidebarInk = Color(0xFFFFFFFF);
  static const Color sidebarInkSecondary = Color(0xFFD6D6D6);
  static const Color sidebarDivider = Color(0xFF3C3C3C);
  static const Color sidebarBottom = Color(0xFF101010);

  /// Default Xbox greens.
  static const Color brandGreen = Color(0xFF107C10);
  static const Color tileGreen = Color(0xFF65A41F);
  static const Color darkBrandGreen = Color(0xFF3FB950);
  static const Color darkTileGreen = Color(0xFF7CC12B);

  static const Color defaultLightAccent = brandGreen;
  static const Color defaultDarkAccent = darkBrandGreen;

  static MetroColors of(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return MetroColors(
      canvas: isDark ? const Color(0xFF141414) : const Color(0xFFEBEBEB),
      companionCanvas:
          isDark ? const Color(0xFF141414) : const Color(0xFFF6F6F6),
      subtle: isDark ? const Color(0xFF1F1F1F) : const Color(0xFFE2E2E2),
      rowAlt: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFE2E2E2),
      ink: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
      inkSecondary:
          isDark ? const Color(0xFFB3B3B3) : const Color(0xFF6E6E6E),
      divider: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFD6D6D6),
      accent: scheme.primary,
      onAccent: scheme.onPrimary,
      tile: scheme.tertiary,
      onTile: scheme.onTertiary,
      hover: isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000),
      heading: isDark ? const Color(0xFF6E6E6E) : const Color(0xFFB1B1B1),
    );
  }

  /// Picks black or white ink for an arbitrary background color (tiles).
  static Color inkOn(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;
  }
}

class MetroTheme {
  const MetroTheme._();

  static ThemeData light({Color? accent}) {
    return _build(
      brightness: Brightness.light,
      accent: accent,
    );
  }

  static ThemeData dark({Color? accent}) {
    return _build(
      brightness: Brightness.dark,
      accent: accent,
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    Color? accent,
  }) {
    final isDark = brightness == Brightness.dark;

    final resolvedAccent =
        accent ??
        (isDark
            ? MetroColors.defaultDarkAccent
            : MetroColors.defaultLightAccent);
    final onAccent = MetroColors.inkOn(resolvedAccent);

    final resolvedTile =
        accent ??
        (isDark ? MetroColors.darkTileGreen : MetroColors.tileGreen);
    final onTile = MetroColors.inkOn(resolvedTile);

    final canvas = isDark ? const Color(0xFF141414) : const Color(0xFFEBEBEB);
    final subtle = isDark ? const Color(0xFF1F1F1F) : const Color(0xFFE2E2E2);
    final subtleStrong =
        isDark ? const Color(0xFF272727) : const Color(0xFFD9D9D9);
    final ink = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final inkSecondary =
        isDark ? const Color(0xFFB3B3B3) : const Color(0xFF6E6E6E);
    final divider = isDark ? const Color(0xFF2E2E2E) : const Color(0xFFD6D6D6);
    final hover = isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000);

    final scheme = ColorScheme.fromSeed(
      seedColor: resolvedAccent,
      brightness: brightness,
    ).copyWith(
      primary: resolvedAccent,
      onPrimary: onAccent,
      primaryContainer: resolvedAccent,
      onPrimaryContainer: onAccent,
      secondary: resolvedTile,
      onSecondary: onTile,
      secondaryContainer: subtle,
      onSecondaryContainer: ink,
      tertiary: resolvedTile,
      onTertiary: onTile,
      tertiaryContainer: subtle,
      onTertiaryContainer: ink,
      surface: canvas,
      onSurface: ink,
      onSurfaceVariant: inkSecondary,
      surfaceDim: isDark ? const Color(0xFF0E0E0E) : const Color(0xFFD9D9D9),
      surfaceBright: isDark ? const Color(0xFF272727) : const Color(0xFFF6F6F6),
      surfaceContainerLowest: isDark
          ? const Color(0xFF0F0F0F)
          : const Color(0xFFF6F6F6),
      surfaceContainerLow: isDark
          ? const Color(0xFF171717)
          : const Color(0xFFF0F0F0),
      surfaceContainer: isDark
          ? const Color(0xFF1A1A1A)
          : const Color(0xFFEBEBEB),
      surfaceContainerHigh: isDark
          ? const Color(0xFF222222)
          : const Color(0xFFE2E2E2),
      surfaceContainerHighest: subtleStrong,
      outline: isDark ? const Color(0xFF7A7A7A) : const Color(0xFF8A8A8A),
      outlineVariant: divider,
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Poppins',
      fontFamilyFallback: const ['sans-serif'],
      splashFactory: NoSplash.splashFactory,
      hoverColor: hover,
      highlightColor: hover,
      splashColor: Colors.transparent,
      visualDensity: VisualDensity.standard,
    );

    final baseText = base.textTheme.apply(
      bodyColor: ink,
      displayColor: ink,
    );

    final textTheme = baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(
        fontSize: 64,
        fontWeight: FontWeight.w200,
        letterSpacing: -1,
        height: 1.05,
        color: ink,
      ),
      displayMedium: baseText.displayMedium?.copyWith(
        fontSize: 52,
        fontWeight: FontWeight.w200,
        letterSpacing: -0.5,
        height: 1.08,
        color: ink,
      ),
      displaySmall: baseText.displaySmall?.copyWith(
        fontSize: 40,
        fontWeight: FontWeight.w200,
        letterSpacing: -0.25,
        height: 1.15,
        color: ink,
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w200,
        height: 1.2,
        color: ink,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w300,
        height: 1.25,
        color: ink,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w300,
        height: 1.3,
        color: ink,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w300,
        color: ink,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: ink,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: ink,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: ink,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: ink,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: inkSecondary,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: ink,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: ink,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.8,
        color: inkSecondary,
      ),
    );

    const square = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    final buttonText = textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.4,
    );

    final appBarTitle = textTheme.titleLarge?.copyWith(
      fontSize: 20,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.1,
      color: MetroColors.sidebarInk,
    );

    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: subtle,
      dividerColor: divider,
      hintColor: inkSecondary,
      disabledColor: inkSecondary.withValues(alpha: 0.5),
      shadowColor: Colors.transparent,
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(
        bodyColor: onAccent,
        displayColor: onAccent,
      ),
      iconTheme: IconThemeData(color: ink, size: 24),
      primaryIconTheme: IconThemeData(color: onAccent, size: 24),
      appBarTheme: AppBarThemeData(
        backgroundColor: MetroColors.sidebar,
        foregroundColor: MetroColors.sidebarInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 56,
        titleSpacing: 8,
        titleTextStyle: appBarTitle,
        iconTheme: const IconThemeData(
          color: MetroColors.sidebarInk,
          size: 24,
        ),
        actionsIconTheme: const IconThemeData(
          color: MetroColors.sidebarInk,
          size: 24,
        ),
      ),
      cardTheme: CardThemeData(
        color: subtle,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: divider, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF6F6F6),
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: divider, width: 1),
        ),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w300,
          color: ink,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: inkSecondary,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: MetroColors.sidebar,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        width: 300,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: inkSecondary,
        textColor: ink,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: inkSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: resolvedAccent,
          foregroundColor: onAccent,
          disabledBackgroundColor: divider,
          disabledForegroundColor: inkSecondary,
          overlayColor: onAccent.withValues(alpha: 0.16),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: square,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          minimumSize: const Size(0, 40),
          iconSize: 18,
          textStyle: buttonText,
          splashFactory: NoSplash.splashFactory,
          animationDuration: const Duration(milliseconds: 80),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: resolvedAccent,
          disabledForegroundColor: inkSecondary.withValues(alpha: 0.5),
          overlayColor: resolvedAccent.withValues(alpha: 0.12),
          shape: square,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          minimumSize: const Size(0, 36),
          iconSize: 18,
          textStyle: buttonText,
          splashFactory: NoSplash.splashFactory,
          animationDuration: const Duration(milliseconds: 80),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          disabledForegroundColor: inkSecondary.withValues(alpha: 0.5),
          overlayColor: ink.withValues(alpha: 0.08),
          side: BorderSide(color: ink, width: 1.5),
          shape: square,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          minimumSize: const Size(0, 40),
          iconSize: 18,
          textStyle: buttonText,
          splashFactory: NoSplash.splashFactory,
          animationDuration: const Duration(milliseconds: 80),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll<OutlinedBorder>(square),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.all(8),
          ),
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(36, 36),
          ),
          iconSize: const WidgetStatePropertyAll<double>(20),
          overlayColor: WidgetStateProperty.resolveWith<Color?>(
            (states) {
              if (states.contains(WidgetState.pressed)) {
                return ink.withValues(alpha: 0.16);
              }
              if (states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused)) {
                return ink.withValues(alpha: 0.08);
              }
              return null;
            },
          ),
          splashFactory: NoSplash.splashFactory,
          animationDuration: const Duration(milliseconds: 80),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF161616),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontSize: 13,
        ),
        actionTextColor: resolvedTile,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.all(16),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: resolvedAccent,
        linearTrackColor: divider,
        circularTrackColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF6F6F6),
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: divider, width: 1),
        ),
        textStyle: textTheme.bodyMedium?.copyWith(color: ink),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: MetroColors.sidebar,
          borderRadius: BorderRadius.zero,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: Colors.white,
          fontSize: 12,
        ),
        waitDuration: const Duration(milliseconds: 400),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll<double>(8),
        radius: Radius.zero,
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (states) {
            if (states.contains(WidgetState.dragged) ||
                states.contains(WidgetState.hovered)) {
              return inkSecondary;
            }
            return inkSecondary.withValues(alpha: 0.55);
          },
        ),
      ),
    );
  }
}
