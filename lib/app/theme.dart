import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Gain/loss colours from DESIGN_SYSTEM.md. Always paired with a signed
/// amount and a localized word/percent, never used alone.
const goldGainLight = Color(0xff17623a);
const goldLossLight = Color(0xffa12b28);
const goldGainDark = Color(0xff93dbb1);
const goldLossDark = Color(0xffffb4ab);

Color gainColor(BuildContext context, int amount) =>
    Theme.of(context).brightness == Brightness.dark
    ? (amount < 0 ? goldLossDark : goldGainDark)
    : (amount < 0 ? goldLossLight : goldGainLight);

/// Bundled variable fonts: Manrope for Latin, IBM Plex Sans Arabic as the
/// per-glyph fallback for Arabic script. Both are SIL OFL licensed; see
/// assets/fonts/LICENSES.md.
const goldFontFamily = 'Manrope';
const goldFontFallback = ['IBM Plex Sans Arabic'];

/// Hero gradient for the headline value card (Home summary, detail total).
LinearGradient goldHeroGradient(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: dark
        ? const [Color(0xff6d5310), Color(0xff3a2f08)]
        : const [Color(0xfff6e3ae), Color(0xffeccf8a)],
  );
}

ThemeData buildGoldTheme({bool dark = false}) {
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Color(0xfff2c94c),
          onPrimary: Color(0xff2a1d00),
          primaryContainer: Color(0xff4a3a08),
          onPrimaryContainer: Color(0xfff6e3ae),
          secondary: Color(0xffb7c2a8),
          onSecondary: Color(0xff1e2617),
          secondaryContainer: Color(0xff333d2a),
          onSecondaryContainer: Color(0xffdde8cf),
          tertiary: Color(0xffe0a458),
          onTertiary: Color(0xff2f1c00),
          tertiaryContainer: Color(0xff573a10),
          onTertiaryContainer: Color(0xfff6ddba),
          surface: Color(0xff1a1d18),
          onSurface: Color(0xfff6f4ed),
          onSurfaceVariant: Color(0xffc8c4b8),
          outline: Color(0xff8a877c),
          outlineVariant: Color(0xff33362e),
          error: goldLossDark,
          onError: Color(0xff2a0d0b),
          errorContainer: Color(0xff5c1d1a),
          onErrorContainer: Color(0xffffdad6),
          surfaceContainerHighest: Color(0xff2b2e28),
          surfaceContainer: Color(0xff22251f),
          surfaceContainerLow: Color(0xff1e211c),
        )
      : const ColorScheme.light(
          primary: Color(0xff8a6100),
          onPrimary: Colors.white,
          primaryContainer: Color(0xfff7e7bc),
          onPrimaryContainer: Color(0xff3d2c00),
          secondary: Color(0xff5f6b54),
          onSecondary: Colors.white,
          secondaryContainer: Color(0xffe5ead9),
          onSecondaryContainer: Color(0xff2c331f),
          tertiary: Color(0xff9a6a2f),
          onTertiary: Colors.white,
          tertiaryContainer: Color(0xfff3e3cb),
          onTertiaryContainer: Color(0xff3d2703),
          surface: Colors.white,
          onSurface: Color(0xff1c1e1a),
          onSurfaceVariant: Color(0xff5a5c52),
          outline: Color(0xff8b8d80),
          outlineVariant: Color(0xffe6e0cf),
          error: goldLossLight,
          onError: Colors.white,
          errorContainer: Color(0xfff9dedc),
          onErrorContainer: Color(0xff410e0b),
          surfaceContainerHighest: Color(0xfff0eee3),
          surfaceContainer: Color(0xfff5f2e9),
          surfaceContainerLow: Color(0xfffaf7f0),
        );
  final background = dark ? const Color(0xff0f110e) : const Color(0xfffaf7f0);
  const pill = StadiumBorder();
  final inputShape = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    fontFamily: goldFontFamily,
    fontFamilyFallback: goldFontFallback,
    splashFactory: InkRipple.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: ZoomPageTransitionsBuilder(),
        TargetPlatform.windows: ZoomPageTransitionsBuilder(),
        TargetPlatform.linux: ZoomPageTransitionsBuilder(),
      },
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 34,
        height: 40 / 34,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 30 / 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 24 / 16),
      bodyMedium: TextStyle(fontSize: 14, height: 20 / 14),
      bodySmall: TextStyle(fontSize: 13, height: 18 / 13),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      shadowColor: scheme.primary.withValues(alpha: 0.12),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
        color: scheme.onSurface,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: pill,
        minimumSize: const Size(48, 56),
        elevation: 1,
        shadowColor: scheme.primary.withValues(alpha: 0.35),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: BorderSide(color: scheme.outline),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: pill,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        iconSize: 22,
        foregroundColor: scheme.onSurfaceVariant,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      showCheckmark: true,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: pill,
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: scheme.onPrimaryContainer,
        minimumSize: const Size(48, 48),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      border: inputShape,
      enabledBorder: inputShape,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      iconTheme: WidgetStatePropertyAll(
        IconThemeData(size: 24, color: scheme.onSurfaceVariant),
      ),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 60,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      iconColor: scheme.onSurfaceVariant,
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: scheme.surface,
      titleTextStyle: TextStyle(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onInverseSurface,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return scheme.surfaceContainerHighest;
      }),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return scheme.onPrimary;
        return scheme.onSurfaceVariant;
      }),
      trackOutlineColor: WidgetStatePropertyAll(scheme.outlineVariant),
    ),
    datePickerTheme: DatePickerThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: scheme.surface,
      headerBackgroundColor: scheme.primaryContainer,
      headerForegroundColor: scheme.onPrimaryContainer,
      dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return null;
      }),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      circularTrackColor: scheme.primaryContainer,
    ),
  );
}

/// Shape shared by cards (see DESIGN_SYSTEM.md): 24px radius, hairline border.
const goldCardShape = cardShapeRef;
const cardShapeRef = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(24)),
);
