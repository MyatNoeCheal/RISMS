import 'package:flutter/material.dart';

/// Colours of the RISMS logo: deep plum and amber orange on a warm cream page, white
/// rounded cards with a thin warm border, big touch targets.
/// (The names navy / teal are kept from the first design so every screen follows the
/// new palette: navy = dark plum for text and the side rail, teal = plum for primary
/// buttons and selected items, accent = the logo's amber.)
class AppColors {
  static const navy = Color(0xFF3A1334); // dark plum
  static const teal = Color(0xFF6B2D6F); // primary plum
  static const tealSoft = Color(0xFFF3E8F1); // light plum tint
  static const accent = Color(0xFFD6862B); // logo amber
  static const accentSoft = Color(0xFFFBEBD3);
  static const cream = Color(0xFFF9F5EF);
  static const border = Color(0xFFE7DED6);
  static const borderStrong = Color(0xFFD8CCC6);
  static const muted = Color(0xFF6B5868);
  static const ok = Color(0xFF166534);
  static const okBg = Color(0xFFDCFCE7);
  static const warn = Color(0xFFB45309);
  static const warnBg = Color(0xFFFEF3C7);
  static const bad = Color(0xFFB91C1C);
  static const badBg = Color(0xFFFEE2E2);
}

class AppTheme {
  static const double radius = 18;
  static const double touch = 52; // minimum height of tappable controls

  static ThemeData light({String? fontFamily}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      secondary: AppColors.accent,
      surface: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.cream,
      // Use a font with Myanmar glyphs (Noto Sans Myanmar) as the fallback.
      fontFamily: fontFamily,
      fontFamilyFallback: const ['Noto Sans Myanmar', 'Padauk'],
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.navy),
        titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy),
        bodyMedium: TextStyle(fontSize: 15.5, color: AppColors.navy),
        labelSmall: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .6, color: AppColors.muted),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, touch),
          backgroundColor: AppColors.teal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, touch),
          foregroundColor: AppColors.teal,
          side: const BorderSide(color: AppColors.teal, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderStrong),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: AppColors.navy,
        backgroundColor: Colors.white,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        side: const BorderSide(color: AppColors.borderStrong),
        shape: const StadiumBorder(),
      ),
    );
  }
}