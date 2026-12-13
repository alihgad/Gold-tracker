import 'package:flutter/material.dart';

ThemeData buildGoldTheme({bool dark = false}) {
  final accent = dark ? const Color(0xfff1ca73) : const Color(0xff765400);
  final base = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: base.copyWith(
      primary: accent,
      onPrimary: dark ? const Color(0xff251b00) : Colors.white,
      surface: dark ? const Color(0xff21231f) : Colors.white,
    ),
    scaffoldBackgroundColor: dark
        ? const Color(0xff151614)
        : const Color(0xfff8f7f3),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xff21231f) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
