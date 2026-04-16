import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF7C6FCD);
  static const Color primaryDark = Color(0xFF5A4FB3);
  static const Color primaryLight = Color(0xFFEDE9FF);
  static const Color secondary = Color(0xFF4CAF82);
  static const Color secondaryLight = Color(0xFFE8F8EF);
  static const Color accent = Color(0xFFFF7043);
  static const Color accentYellow = Color(0xFFFFD600);

  static const Color background = Color(0xFFF8F7FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF2F0FA);
  static const Color border = Color(0xFFE4E1F5);
  static const Color textPrimary = Color(0xFF1A1630);
  static const Color textSecondary = Color(0xFF6B6580);
  static const Color textHint = Color(0xFFA09AB8);

  static const Color success = Color(0xFF4CAF82);
  static const Color warning = Color(0xFFFFB300);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF42A5F5);

  static const Color backgroundDark = Color(0xFF0F0D1A);
  static const Color surfaceDark = Color(0xFF1C1830);
  static const Color surfaceVariantDark = Color(0xFF252240);
  static const Color borderDark = Color(0xFF352F55);
  static const Color textPrimaryDark = Color(0xFFF0EEF8);
  static const Color textSecondaryDark = Color(0xFF9D97B8);
  static const Color primaryDarkMode = Color(0xFF9D91E0);
  static const Color secondaryDarkMode = Color(0xFF5DC490);

  static const Map<String, Color> categoryColors = {
    'HEALTH': Color(0xFF4CAF82),
    'FITNESS': Color(0xFFFF7043),
    'MIND': Color(0xFF7C6FCD),
    'WATER': Color(0xFF42A5F5),
    'SLEEP': Color(0xFF5C6BC0),
    'FOOD': Color(0xFFFF8F00),
    'SOCIAL': Color(0xFFEC407A),
    'LEARNING': Color(0xFF26C6DA),
  };

  static Color getCategoryColor(String category) {
    return categoryColors[category.toUpperCase()] ?? primary;
  }
}

class AppColorScheme {
  static ColorScheme light() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryLight,
      onPrimaryContainer: AppColors.textPrimary,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.secondaryLight,
      onSecondaryContainer: AppColors.textPrimary,
      tertiary: AppColors.accent,
      onTertiary: Colors.white,
      error: AppColors.error,
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      background: AppColors.background,
      onBackground: AppColors.textPrimary,
    );
  }

  static ColorScheme dark() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.primaryDarkMode,
      onPrimary: Colors.white,
      primaryContainer: AppColors.surfaceVariantDark,
      onPrimaryContainer: AppColors.textPrimaryDark,
      secondary: AppColors.secondaryDarkMode,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFF1D3D2E),
      onSecondaryContainer: AppColors.secondaryLight,
      tertiary: Color(0xFFFF8A65),
      onTertiary: Colors.black,
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      surface: AppColors.surfaceDark,
      onSurface: AppColors.textPrimaryDark,
      onSurfaceVariant: AppColors.textSecondaryDark,
      outline: AppColors.borderDark,
      background: AppColors.backgroundDark,
      onBackground: AppColors.textPrimaryDark,
    );
  }
}