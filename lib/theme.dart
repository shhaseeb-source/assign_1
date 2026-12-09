import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const navy = Color(0xFF172A5A);
  static const orange = Color(0xFFF4AB3E);
  static const bg = Color(0xFFF5F7FB);
  static const field = Color(0xFFEEF1F8);
  static const ink = Color(0xFF1B2440);
  static const muted = Color(0xFF6B7490);
  static const error = Color(0xFFD64545);

  // Dark-mode colours
  static const darkBg = Color(0xFF0F1426);
  static const darkSurface = Color(0xFF1A2138);
  static const darkField = Color(0xFF242C47);
  static const darkInk = Color(0xFFE8ECF8);
}

ThemeData buildTheme() => _build(Brightness.light);

ThemeData buildDarkTheme() => _build(Brightness.dark);

ThemeData _build(Brightness brightness) {
  final dark = brightness == Brightness.dark;

  final scheme = dark
      ? ColorScheme.fromSeed(
          seedColor: AppColors.navy,
          brightness: Brightness.dark,
          secondary: AppColors.orange,
          error: AppColors.error,
          surface: AppColors.darkSurface,
        )
      : ColorScheme.fromSeed(
          seedColor: AppColors.navy,
          primary: AppColors.navy,
          secondary: AppColors.orange,
          error: AppColors.error,
          surface: Colors.white,
        );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
  );

  final ink = dark ? AppColors.darkInk : AppColors.ink;
  final fieldColor = dark ? AppColors.darkField : AppColors.field;

  OutlineInputBorder border(Color c, [double w = 0]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: w == 0 ? BorderSide.none : BorderSide(color: c, width: w),
  );

  return base.copyWith(
    scaffoldBackgroundColor: dark ? AppColors.darkBg : AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
    ),
    textTheme: GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(bodyColor: ink, displayColor: ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(dark ? AppColors.orange : AppColors.navy, 1.6),
      errorBorder: border(AppColors.error, 1.2),
      focusedErrorBorder: border(AppColors.error, 1.6),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? AppColors.darkField : AppColors.navy,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
