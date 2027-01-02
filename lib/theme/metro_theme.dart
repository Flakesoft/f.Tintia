import 'package:material_ui/material_ui.dart';

/// Windows 8 (Metro / Microsoft design language) design tokens.
///
/// One system everywhere: a pure white (light) or pure black (dark) canvas,
/// flat ink text, hairline dividers, square corners, no shadows, no
/// gradients, and a single flat user accent color. This mirrors how real
/// Windows 8 apps behave in both color schemes.
class MetroColors {
  const MetroColors({
    required this.canvas,
    required this.subtle,
    required this.rowAlt,
    required this.ink,
    required this.inkSecondary,
    required this.divider,
    required this.accent,
    required this.onAccent,
    required this.hover,
    required this.appBarBg,
    required this.onAppBar,
  });

  /// Page background: pure white in light mode, pure black in dark mode.
  final Color canvas;

  /// Flat grey surface for tiles, placeholders and inputs.
  final Color subtle;

  /// Alternating row background for lists.
  final Color rowAlt;

  /// Primary text color.
  final Color ink;

  /// Secondary text color.
  final Color inkSecondary;

  /// Hairline borders and separators.
  final Color divider;

  /// The single Metro accent color chosen by the user.
  final Color accent;

  /// Text/icon color on top of [accent].
  final Color onAccent;

  /// Hover / pressed wash.
  final Color hover;

  /// Bottom app bar background: black on a light page, near-black on a
  /// dark page so the bar stays visible against a black canvas.
  final Color appBarBg;

  /// Text/icon color on top of [appBarBg].
  final Color onAppBar;

  static const Color defaultAccent = Color(0xFF1BA1E2);

  static MetroColors of(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Derived from the color scheme so theme variants (e.g. high
    // contrast) flow through automatically.
    return MetroColors(
      canvas: scheme.surface,
      subtle: scheme.surfaceContainerHigh,
      rowAlt: scheme.surfaceContainerLow,
      ink: scheme.onSurface,
      inkSecondary: scheme.onSurfaceVariant,
      divider: scheme.outlineVariant,
      accent: scheme.primary,
      onAccent: scheme.onPrimary,
      hover: isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000),
      appBarBg: isDark ? const Color(0xFF1F1F1F) : const Color(0xFF000000),
      onAppBar: const Color(0xFFFFFFFF),
    );
  }

  /// Picks black or white ink for an arbitrary background color (tiles).
  static Color inkOn(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : Colors.black;
  }
}

/// The twenty accent colors offered by Windows 8 in Personalize settings.
class MetroAccents {
  const MetroAccents._();

  static const List<Color> all = [
    Color(0xFFA4C400), // lime
    Color(0xFF60A917), // green
    Color(0xFF008A00), // emerald
    Color(0xFF00A300), // teal
    Color(0xFF1BA1E2), // cyan
    Color(0xFF0050EF), // blue
    Color(0xFF6A00FF), // cobalt
    Color(0xFFAA00FF), // purple
    Color(0xFFF472D0), // violet
    Color(0xFFD80073), // pink
    Color(0xFFFF0097), // magenta
    Color(0xFFA200FF), // crimson
    Color(0xFFE51400), // red
    Color(0xFFFA6800), // orange
    Color(0xFFF0A30A), // amber
    Color(0xFFE3C800), // yellow
    Color(0xFF825A2C), // brown
    Color(0xFF6D8764), // olive
    Color(0xFF647687), // steel
    Color(0xFF76608A), // mauve
  ];
}

/// Layout constants shared by every Metro page.
class MetroLayout {
  const MetroLayout._();

  /// Gap between Start-style square tiles.
  static const double tileGap = 4;

  /// Standard page margin: wider on large screens, like Windows 8 apps.
  static double pageMargin(double width) => width >= 700 ? 48 : 24;
}

/// Windows Phone / Windows 8 motion constants.
///
/// Page navigation uses the phone turnstile: the outgoing page rotates
/// away over 128 ms, then the incoming page rotates in over 300 ms,
/// about a hinge 40 px left of the screen with a 600 px perspective.
/// The curves are the WinJS cubic-beziers used on Windows Phone 8.1.
class MetroMotion {
  const MetroMotion._();

  static const Duration pageDuration = Duration(milliseconds: 250);
  static const Curve pageCurve = Cubic(0.1, 0.9, 0.2, 1.0);

  /// Turnstile exit: forward ends at -50 degrees, backward at +80.
  static const Duration turnstileOutDuration = Duration(milliseconds: 128);
  static const Curve turnstileOutCurve = Cubic(0.4925, 0.01, 0.7675, -0.01);

  /// Turnstile entrance: forward starts at +80 degrees, backward at -50.
  static const Duration turnstileInDuration = Duration(milliseconds: 300);
  static const Curve turnstileInCurve = Cubic(0.01, 0.975, 0.4775, 0.9775);

  /// Perspective distance (logical px) for turnstile and tilt transforms.
  static const double perspective = 600;

  /// Turnstile hinge distance left of the page's left edge.
  static const double hingeOffset = 40;

  /// Feather stagger: each element starts 40 ms after the previous one,
  /// then turns in over 350 ms (Windows Phone Toolkit values).
  static const Duration featherStagger = Duration(milliseconds: 40);
  static const Duration featherDuration = Duration(milliseconds: 350);
}

class MetroTheme {
  const MetroTheme._();

  static ThemeData light({required Color accent, bool highContrast = false}) {
    return _build(
      brightness: Brightness.light,
      accent: accent,
      highContrast: highContrast,
    );
  }

  static ThemeData dark({required Color accent, bool highContrast = false}) {
    return _build(
      brightness: Brightness.dark,
      accent: accent,
      highContrast: highContrast,
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required Color accent,
    required bool highContrast,
  }) {
    final isDark = brightness == Brightness.dark;
    final onAccent = MetroColors.inkOn(accent);

    final canvas = isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    final subtle = isDark ? const Color(0xFF1F1F1F) : const Color(0xFFF2F2F2);
    final subtleStrong =
        isDark ? const Color(0xFF2B2B2B) : const Color(0xFFE5E5E5);
    final ink = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final inkSecondary = highContrast
        ? (isDark ? const Color(0xFFD9D9D9) : const Color(0xFF262626))
        : (isDark ? const Color(0xFFA6A6A6) : const Color(0xFF595959));
    final divider = highContrast
        ? (isDark ? const Color(0xFF6E6E6E) : const Color(0xFF8A8A8A))
        : (isDark ? const Color(0xFF333333) : const Color(0xFFE6E6E6));
    final hover = isDark ? const Color(0x14FFFFFF) : const Color(0x0D000000);
    final dialogBg = isDark ? const Color(0xFF1F1F1F) : const Color(0xFFFFFFFF);
    // Toast / tooltip colors invert against the canvas.
    final inverseBg = ink;
    final inverseInk = canvas;

    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: accent,
      onPrimaryContainer: onAccent,
      secondary: accent,
      onSecondary: onAccent,
      secondaryContainer: subtle,
      onSecondaryContainer: ink,
      tertiary: accent,
      onTertiary: onAccent,
      tertiaryContainer: subtle,
      onTertiaryContainer: ink,
      surface: canvas,
      onSurface: ink,
      onSurfaceVariant: inkSecondary,
      surfaceDim: isDark ? const Color(0xFF0A0A0A) : subtleStrong,
      surfaceBright: subtle,
      surfaceContainerLowest:
          isDark ? const Color(0xFF0A0A0A) : const Color(0xFFFFFFFF),
      surfaceContainerLow:
          isDark ? const Color(0xFF111111) : const Color(0xFFF2F2F2),
      surfaceContainer: canvas,
      surfaceContainerHigh: subtle,
      surfaceContainerHighest: subtleStrong,
      outline: inkSecondary,
      outlineVariant: divider,
      surfaceTint: Colors.transparent,
    );

    // NOTE: the font family stays Poppins everywhere. Only sizes, weights
    // and colors follow the Windows 8 type scale (large light titles,
    // semilight section headers, regular body text).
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
        fontSize: 42,
        fontWeight: FontWeight.w200,
        letterSpacing: -0.5,
        height: 1.1,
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
        color: ink,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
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
        letterSpacing: 0.2,
        color: ink,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: ink,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.2,
        color: inkSecondary,
      ),
    );

    const square = RoundedRectangleBorder(borderRadius: BorderRadius.zero);
    final buttonText = textTheme.labelLarge?.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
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
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 56,
        titleSpacing: 8,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w300,
          color: ink,
        ),
        iconTheme: IconThemeData(color: ink, size: 24),
        actionsIconTheme: IconThemeData(color: ink, size: 24),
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
        backgroundColor: dialogBg,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: divider, width: 1),
        ),
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w300,
          color: ink,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: inkSecondary,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dialogBg,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: dialogBg,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      dividerTheme: DividerThemeData(color: divider, thickness: 1, space: 1),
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
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: subtle,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        labelStyle: textTheme.bodyMedium?.copyWith(color: inkSecondary),
        hintStyle: textTheme.bodyMedium?.copyWith(color: inkSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: divider, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: divider, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: accent, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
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
          foregroundColor: accent,
          disabledForegroundColor: inkSecondary.withValues(alpha: 0.5),
          overlayColor: accent.withValues(alpha: 0.12),
          shape: square,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
          minimumSize: const WidgetStatePropertyAll<Size>(Size(36, 36)),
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
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: square,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: inverseBg,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: inverseInk,
          fontSize: 13,
        ),
        actionTextColor: inverseInk,
        elevation: 0,
        behavior: SnackBarBehavior.fixed,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: divider,
        circularTrackColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dialogBg,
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
        decoration: BoxDecoration(
          color: inverseBg,
          borderRadius: BorderRadius.zero,
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: inverseInk,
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
