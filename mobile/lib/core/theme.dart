import 'package:flutter/material.dart';

// ── Brand colours ─────────────────────────────────────────────────────────────
const kNavy       = Color(0xFF0A0E2E);
const kNavyLight  = Color(0xFF141840);
const kYellow     = Color(0xFFF5B92A);
const kYellowDark = Color(0xFFD9A020);
const kLightBg    = Color(0xFFEEF0F8);
const kInputBg    = Color(0xFFE4E6F0);
const kTextMuted  = Color(0xFF7B7E9B);
const kRed        = Color(0xFFE53E3E);
const kGreen      = Color(0xFF38A169);

// ── App theme ─────────────────────────────────────────────────────────────────
ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.white,
    colorScheme: const ColorScheme.light(
      primary: kNavy,
      secondary: kYellow,
      surface: Colors.white,
    ),
    fontFamily: 'SF Pro Display',
    textTheme: const TextTheme(
      displayLarge: TextStyle(
          fontSize: 56, fontWeight: FontWeight.w900, color: kNavy, letterSpacing: -1),
      headlineLarge: TextStyle(
          fontSize: 28, fontWeight: FontWeight.w900, color: kNavy),
      headlineMedium: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w900, color: kNavy),
      titleLarge: TextStyle(
          fontSize: 18, fontWeight: FontWeight.w800, color: kNavy),
      bodyLarge: TextStyle(fontSize: 15, color: kNavy),
      bodyMedium: TextStyle(fontSize: 14, color: kTextMuted),
      labelLarge: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kYellow,
        foregroundColor: kNavy,
        minimumSize: const Size(double.infinity, 58),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kInputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: const BorderSide(color: kNavy, width: 1.5),
      ),
      hintStyle: const TextStyle(color: kTextMuted, fontSize: 15),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}
