import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Metro-style design tokens used across the app.
///
/// Metro is flat and typography-led: no shadows, no rounded corners, a single
/// accent color and strong contrast between ink and canvas.
class MetroColors {
  const MetroColors({
    required this.canvas,
    required this.subtle,
    required this.ink,
    required this.inkSecondary,
    required this.divider,
    required this.accent,
    required this.onAccent,
    required this.hover,
  });

  /// Page background.
  final Color canvas;

  /// Raised (but flat) surfaces such as panels and rows.
  final Color subtle;

  /// Primary text color.
  final Color ink;

  /// Secondary text color.
  final Color inkSecondary;

  /// Hairline borders and separators.
  final Color divider;

  /// The single Metro accent color.
  final Color accent;

  /// Text/icon color on top of [accent].
  final Color onAccent;

  /// Hover / pressed wash.
  final Color hover;

  /// Dark chrome used for overlays and tooltips.
  static const Color chrome = Color(0xFF1F1F1F);
  static const Color chromeInk = Color(0xFFFFFFFF);
  static const Color chromeInkSecondary = Color(0xFFB3B3B3);

  static const Color defaultLightAccent = Color(0xFF0078D4);
  static const Color defaultDarkAccent = Color(0xFF4CC2FF);

  static MetroColors of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return MetroColors(
      canvas: isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
      subtle: isDark ? const Color(0xFF171717) : const Color(0xFFF2F2F2),
      ink: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
      inkSecondary: isDark ? const Color(0xFFB3B3B3) : const Color(0xFF5D5D5D),
      divider: isDark ? const Color(0xFF333333) : const Color(0xFFD9D9D9),
      accent: theme.colorScheme.primary,
      onAccent: theme.colorScheme.onPrimary,
      hover: isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000),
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

  /// Applies Poppins to a single text style.
  ///
  /// material_ui's TextTheme is a distinct type from Flutter's TextTheme, so
  /// GoogleFonts.poppinsTextTheme cannot be used directly on it. Applying
  /// Poppins style-by-style keeps the weight-matched variants.
  static TextStyle? _poppins(TextStyle? style) {
    return style == null ? null : GoogleFonts.poppins(textStyle: style);
  }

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

    final resolvedAccent = accent ??
        (isDark
            ? MetroColors.defaultDarkAccent
            : MetroColors.defaultLightAccent);
    final onAccent = MetroColors.inkOn(resolvedAccent);

    final canvas = isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final subtle = isDark ? const Color(0xFF171717) : const Color(0xFFF2F2F2);
    final subtleStrong =
        isDark ? const Color(0xFF1F1F1F) : const Color(0xFFE6E6E6);
    final ink = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final inkSecondary =
        isDark ? const Color(0xFFB3B3B3) : const Color(0xFF5D5D5D);
    final divider = isDark ? const Color(0xFF333333) : const Color(0xFFD9D9D9);
    final hover = isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000);

    final scheme = ColorScheme.fromSeed(
      seedColor: resolvedAccent,
      brightness: brightness,
    ).copyWith(
      primary: resolvedAccent,
      onPrimary: onAccent,
      primaryContainer: resolvedAccent,
      onPrimaryContainer: onAccent,
      secondary: inkSecondary,
      onSecondary: canvas,
      secondaryContainer: subtle,
      onSecondaryContainer: ink,
      tertiary: resolvedAccent,
      onTertiary: onAccent,
      tertiaryContainer: subtle,
      onTertiaryContainer: ink,
      surface: canvas,
      onSurface: ink,
      onSurfaceVariant: inkSecondary,
      surfaceDim: isDark ? const Color(0xFF000000) : const Color(0xFFE6E6E6),
      surfaceBright: isDark ? const Color(0xFF1F1F1F) : const Color(0xFFFFFFFF),
      surfaceContainerLowest: isDark
          ? const Color(0xFF000000)
          : const Color(0xFFFFFFFF),
      surfaceContainerLow: isDark
          ? const Color(0xFF111111)
          : const Color(0xFFF7F7F7),
      surfaceContainer: isDark
          ? const Color(0xFF1A1A1A)
          : const Color(0xFFF2F2F2),
      surfaceContainerHigh: isDark
          ? const Color(0xFF222222)
          : const Color(0xFFEDEDED),
      surfaceContainerHighest: subtleStrong,
      outline: isDark ? const Color(0xFF7A7A7A) : const Color(0xFF8A8A8A),
      outlineVariant: divider,
      surfaceTint: canvas,
    );

    final base = ThemeData(
      brightness: brightness,
      colorScheme: scheme,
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

    final styledTextTheme = baseText.copyWith(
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
        letterSpacing: 0.6,
        color: ink,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: ink,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.2,
        color: inkSecondary,
      ),
    );

    // Apply Poppins last so each style picks and loads the Poppins variant
    // matching its final font weight.
    final textTheme = styledTextTheme.copyWith(
      displayLarge: _poppins(styledTextTheme.displayLarge),
      displayMedium: _poppins(styledTextTheme.displayMedium),
      displaySmall: _poppins(styledTextTheme.displaySmall),
      headlineLarge: _poppins(styledTextTheme.headlineLarge),
      headlineMedium: _poppins(styledTextTheme.headlineMedium),
      headlineSmall: _poppins(styledTextTheme.headlineSmall),
      titleLarge: _poppins(styledTextTheme.titleLarge),
      titleMedium: _poppins(styledTextTheme.titleMedium),
      titleSmall: _poppins(styledTextTheme.titleSmall),
      bodyLarge: _poppins(styledTextTheme.bodyLarge),
      bodyMedium: _poppins(styledTextTheme.bodyMedium),
      bodySmall: _poppins(styledTextTheme.bodySmall),
      labelLarge: _poppins(styledTextTheme.labelLarge),
      labelMedium: _poppins(styledTextTheme.labelMedium),
      labelSmall: _poppins(styledTextTheme.labelSmall),
    );

    const square = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    final buttonText = textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.8,
    );

    final appBarTitle = textTheme.titleLarge?.copyWith(
      fontSize: 24,
      fontWeight: FontWeight.w300,
      letterSpacing: 0.1,
      color: onAccent,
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
        backgroundColor: resolvedAccent,
        foregroundColor: onAccent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 60,
        titleSpacing: 16,
        titleTextStyle: appBarTitle,
        iconTheme: IconThemeData(color: onAccent, size: 24),
        actionsIconTheme: IconThemeData(color: onAccent, size: 24),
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
        backgroundColor: isDark ? const Color(0xFF1A1A1A) : canvas,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: divider, width: 1),
        ),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w300,
          color: ink,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: inkSecondary,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: resolvedAccent,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        width: 304,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          minimumSize: const Size(0, 44),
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
          minimumSize: const Size(0, 40),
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
          side: BorderSide(color: divider, width: 1.5),
          shape: square,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          minimumSize: const Size(0, 44),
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
        backgroundColor:
            isDark ? const Color(0xFF2B2B2B) : const Color(0xFF1F1F1F),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontSize: 13,
        ),
        actionTextColor: resolvedAccent,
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
        color: isDark ? const Color(0xFF1F1F1F) : canvas,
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
          color: MetroColors.chrome,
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
