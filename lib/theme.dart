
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

  // Dark theme colors
  static const darkBg = Color(0xFF101827);
  static const darkCard = Color(0xFF1C2940);
  static const darkField = Color(0xFF26344D);
  static const darkInk = Color(0xFFF5F7FB);
  static const darkMuted = Color(0xFFABB5C8);
}

// ================= LIGHT THEME =================

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.orange,
      error: AppColors.error,
      brightness: Brightness.light,
    ),
  );

  OutlineInputBorder border(Color c, [double w = 0]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: w == 0
            ? BorderSide.none
            : BorderSide(color: c, width: w),
      );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,

    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.navy,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
    ),

    textTheme: GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.field,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(AppColors.navy, 1.6),
      errorBorder: border(AppColors.error, 1.2),
      focusedErrorBorder: border(AppColors.error, 1.6),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.navy,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );
}

// ================= DARK THEME =================

ThemeData buildDarkTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.orange,
      primary: AppColors.orange,
      secondary: AppColors.orange,
      surface: AppColors.darkCard,
      error: AppColors.error,
      brightness: Brightness.dark,
    ),
  );

  OutlineInputBorder border(Color c, [double w = 0]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: w == 0
            ? BorderSide.none
            : BorderSide(color: c, width: w),
      );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.darkBg,

    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkCard,
      foregroundColor: Colors.white,
      centerTitle: false,
      elevation: 0,
    ),

    textTheme: GoogleFonts.plusJakartaSansTextTheme(
      base.textTheme,
    ).apply(
      bodyColor: AppColors.darkInk,
      displayColor: AppColors.darkInk,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkField,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      prefixIconColor: AppColors.darkMuted,
      suffixIconColor: AppColors.darkMuted,
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(AppColors.orange, 1.6),
      errorBorder: border(AppColors.error, 1.2),
      focusedErrorBorder: border(AppColors.error, 1.6),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.darkCard,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),

    cardTheme: CardThemeData(
      color: AppColors.darkCard,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
    ),

    dividerColor: Colors.white12,
  );
}
