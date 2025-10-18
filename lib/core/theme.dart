import 'package:flutter/material.dart';

class AppColors {
  // Brand
  static const brand = Color(0xFFFF6B6B);
  static const brandDark = Color(0xFFD94A4A);
  // Carrot accent
  static const carrot = Color(0xFFFC924C);
  static const carrotDark = Color(0xFFCC6A1F);
  // Navbar / deep palette
  static const nav = Color(0xFF1F2E25);
  static const navDark = Color(0xFF18241E);
  // Surfaces
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF5F7F5);
}

class AppTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.brand,
      onPrimary: Colors.white,
      primaryContainer: AppColors.brand.withOpacity(.12),
      onPrimaryContainer: AppColors.brandDark,
      secondary: AppColors.carrot,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.carrot.withOpacity(.12),
      onSecondaryContainer: AppColors.carrotDark,
      surface: AppColors.surface,
      onSurface: const Color(0xFF1B1B1B),
      surfaceContainerHighest: AppColors.surfaceAlt,
      error: const Color(0xFFB3261E),
      onError: Colors.white,
      outline: const Color(0xFFE0E0E0),
      outlineVariant: const Color(0xFFBDBDBD),
      shadow: Colors.black12,
      scrim: Colors.black54,
      tertiary: AppColors.nav,
      onTertiary: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.surfaceAlt,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.nav,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.black.withOpacity(.08)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.black.withOpacity(.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceAlt,
        selectedColor: AppColors.brand.withOpacity(.12),
        labelStyle: const TextStyle(color: Colors.black87),
        selectedShadowColor: AppColors.brand,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        side: BorderSide(color: Colors.black.withOpacity(.06)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.carrot,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(8),
      ),
      dividerTheme: DividerThemeData(color: Colors.black.withOpacity(.06)),
    );
  }
}
