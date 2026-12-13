import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF7051C4);
  static const Color primaryContainer = Color(0xFFE8DEF8);
  static const Color primaryFixed = Color(0xFFE0D5F5);
  static const Color primaryFixedDim = Color(0xFFC9BCE5);
  static const Color accent = Color(0xFFB29AFA);
  static const Color accentContainer = Color(0xFFFFF0F5);
  static const Color accentFixed = Color(0xFFF8E8F0);
  static const Color accentFixedDim = Color(0xFFDDC1E0);
  static const Color wellbeing = Color(0xFFEAE4FC);
  static const Color wellbeingContainer = Color(0xFFD6D0E8);
  static const Color wellbeingFixed = Color(0xFFE5E0F0);
  static const Color wellbeingFixedDim = Color(0xFFCFC8DC);
  static const Color planner = Color(0xFFFCF0CC);
  static const Color plannerContainer = Color(0xFFFEFAD6);
  static const Color plannerFixed = Color(0xFFF2E586);
  static const Color plannerFixedDim = Color(0xFFD5C853);
  static const Color inclusion = Color(0xFFDDEDDC);
  static const Color inclusionContainer = Color(0xFFE8E4EF);
  static const Color inclusionFixed = Color(0xFFD8D0E0);
  static const Color inclusionFixedDim = Color(0xFFBCB4C1);
  static const Color background = Color(0xFFF9F8F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color error = Color(0xFFCF6679);
  static const Color errorContainer = Color(0xFFFFD8DC);
  static const Color textPrimary = Color(0xFF242329);
  static const Color textSecondary = Color(0xFF5F5E5D);
  static const Color textTertiary = Color(0xFF868583);
}

extension AppColorsEx on ColorScheme {
  Color get wellbeing => AppColors.wellbeing;
  Color get planner => AppColors.planner;
  Color get inclusion => AppColors.inclusion;
}

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  fontFamily: 'Inter',
  visualDensity: VisualDensity.standard,
  colorScheme: const ColorScheme.light(
    primaryContainer: AppColors.primaryContainer,
    secondaryContainer: AppColors.primaryContainer,
    onSecondaryContainer: AppColors.textPrimary,
    onSecondary: AppColors.textPrimary,
    onError: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    primary: AppColors.primary,
    secondary: AppColors.accent,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.error,
    errorContainer: AppColors.errorContainer,
  ),
  scaffoldBackgroundColor: AppColors.background,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.background,
    foregroundColor: AppColors.textPrimary,
    elevation: 0,
  ),
  textTheme: _buildTextTheme(),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      minimumSize: const Size(48, 48),
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.primary, width: 1),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    hintStyle: TextStyle(color: AppColors.textSecondary),
    filled: true,
    fillColor: AppColors.surface,
    border: const OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      borderSide: BorderSide.none,
    ),
    contentPadding: const EdgeInsets.all(12),
  ),
  cardTheme: const CardThemeData(
    elevation: 0,
    margin: EdgeInsets.all(8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    ),
  ),
);

TextTheme _buildTextTheme() {
  return TextTheme(
    displayLarge: TextStyle(
      fontFamily: 'DM Serif Display',
      fontSize: 57,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.1,
    ),
    displayMedium: TextStyle(
      fontFamily: 'DM Serif Display',
      fontSize: 45,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.2,
    ),
    displaySmall: TextStyle(
      fontFamily: 'DM Serif Display',
      fontSize: 36,
      fontWeight: FontWeight.w400,
      color: AppColors.textPrimary,
      height: 1.3,
    ),
    headlineLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 32,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 1.2,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 28,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 1.3,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 24,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 1.4,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 22,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 1.4,
    ),
    titleMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: AppColors.textPrimary,
      height: 1.5,
    ),
    titleSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
      height: 1.5,
    ),
    bodyLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 16,
      fontWeight: FontWeight.normal,
      color: AppColors.textPrimary,
      height: 1.5,
    ),
    bodyMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 14,
      fontWeight: FontWeight.normal,
      color: AppColors.textSecondary,
      height: 1.6,
    ),
    bodySmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      fontWeight: FontWeight.normal,
      color: AppColors.textSecondary,
      height: 1.6,
    ),
    labelLarge: TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.5,
    ),
    labelMedium: TextStyle(
      fontFamily: 'Inter',
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
      height: 1.4,
    ),
    labelSmall: TextStyle(
      fontFamily: 'Inter',
      fontSize: 10,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
      height: 1.3,
    ),
  );
}
