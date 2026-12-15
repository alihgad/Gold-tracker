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

ThemeData buildGoldTheme({bool dark = false}) {
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Color(0xfff1ca73),
          onPrimary: Color(0xff251b00),
          primaryContainer: Color(0xff4a3a08),
          onPrimaryContainer: Color(0xfff6e3ae),
          surface: Color(0xff21231f),
          onSurface: Color(0xfff6f4ed),
          onSurfaceVariant: Color(0xffc8c4b8),
          outline: Color(0xff8a877c),
          outlineVariant: Color(0xff3a3d36),
          error: goldLossDark,
          onError: Color(0xff2a0d0b),
          surfaceContainerHighest: Color(0xff2b2e28),
        )
      : const ColorScheme.light(
          primary: Color(0xff765400),
          onPrimary: Colors.white,
          primaryContainer: Color(0xfff3dfae),
          onPrimaryContainer: Color(0xff332700),
          surface: Colors.white,
          onSurface: Color(0xff20211d),
          onSurfaceVariant: Color(0xff5a5b52),
          outline: Color(0xff8b8d80),
          outlineVariant: Color(0xffded9c8),
          error: goldLossLight,
          onError: Colors.white,
          surfaceContainerHighest: Color(0xfff0eee3),
        );
  final background = dark ? const Color(0xff151614) : const Color(0xfff8f7f3);
  const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 24 / 16,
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
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: controlShape,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: controlShape,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: BorderSide(color: scheme.outline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: controlShape,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      labelStyle: TextStyle(fontSize: 14, color: scheme.onSurface),
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.onPrimaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      contentPadding: const EdgeInsets.all(12),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 13, color: scheme.onSurface),
      ),
      iconTheme: WidgetStatePropertyAll(
        IconThemeData(size: 22, color: scheme.onSurfaceVariant),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      minTileHeight: 56,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
  );
}
