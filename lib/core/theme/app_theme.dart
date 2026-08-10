import 'package:flutter/material.dart';

/// BookMate design tokens: "modern classic literature meets tactile
/// minimalism." Warm parchment surfaces, deep navy ink accents,
/// muted leather/gold for secondary emphasis.
class AppColors {
  AppColors._();

  // Backgrounds / surfaces — warm beige, parchment
  static const Color background = Color(0xFFFAF8F5);
  static const Color surface = Color(0xFFF5F2EB);
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEDE8DE);

  // Primary — deep navy ink
  static const Color navy = Color(0xFF1B263B);
  static const Color navyDeep = Color(0xFF0D1B2A);
  static const Color navySoft = Color(0xFF2C3E5C);

  // Secondary accents
  static const Color leather = Color(0xFF7B5E45);
  static const Color charcoal = Color(0xFF3A3A38);
  static const Color gold = Color(0xFFB8935F);
  static const Color goldMuted = Color(0xFFD4B896);

  // Semantic
  static const Color error = Color(0xFF9B4A3F);
  static const Color success = Color(0xFF4A6741);

  // Borders / dividers — fine hairlines, not harsh
  static const Color hairline = Color(0xFFDCD5C7);
  static const Color hairlineStrong = Color(0xFFC9C0AC);

  // Text
  static const Color textPrimary = navyDeep;
  static const Color textSecondary = Color(0xFF5A6478);
  static const Color textOnNavy = Color(0xFFF5F2EB);
  static const Color textMuted = Color(0xFF8B8578);
}

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.navy,
        onPrimary: AppColors.textOnNavy,
        secondary: AppColors.gold,
        onSecondary: AppColors.navyDeep,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
        onError: Colors.white,
        outline: AppColors.hairline,
        surfaceContainerHighest: AppColors.surfaceMuted,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: AppColors.hairline,
        iconTheme: IconThemeData(color: AppColors.navy),
        centerTitle: false,
      ),

      cardTheme: CardThemeData(
        color: AppColors.surfaceElevated,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.hairline, width: 1),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.textOnNavy,
          disabledBackgroundColor: AppColors.hairlineStrong,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.navy, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.leather),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.navy.withValues(alpha: 0.08),
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),

      iconTheme: const IconThemeData(color: AppColors.navy, size: 22),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navyDeep,
        contentTextStyle: const TextStyle(color: AppColors.textOnNavy),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Soft, warm-toned shadow for elevated cards — never pure black.
  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: AppColors.navyDeep.withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: AppColors.navyDeep.withValues(alpha: 0.03),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ];
}
