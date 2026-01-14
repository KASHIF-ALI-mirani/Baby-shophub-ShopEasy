import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static ThemeData get lightTheme {
    // Daraz-inspired orange-red primary with JazzCash green accent
    final baseColorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE74C3C), // Daraz red-orange
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFFE74C3C), // Daraz red-orange
      secondary: const Color(0xFF27AE60), // JazzCash green
      tertiary: const Color(0xFFF39C12), // Orange accent
      surface: const Color(0xFFFAFAFA), // Light background
      surfaceContainerHighest: const Color(0xFFF5F5F5),
      error: const Color(0xFFE74C3C),
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onTertiary: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseColorScheme,
      scaffoldBackgroundColor: baseColorScheme.surface,
      fontFamily: GoogleFonts.poppins().fontFamily,

      // AppBar aligns with Material 3 specs
      appBarTheme: AppBarTheme(
        backgroundColor: baseColorScheme.primary,
        foregroundColor: baseColorScheme.onPrimary,
        surfaceTintColor: baseColorScheme.primaryContainer,
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: baseColorScheme.onPrimary,
        ),
        iconTheme: IconThemeData(color: baseColorScheme.onPrimary),
      ),

      // Navigation bar (bottom) styling
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: baseColorScheme.surface,
        surfaceTintColor: baseColorScheme.surfaceTint,
        indicatorColor: baseColorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        iconTheme: MaterialStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected
                ? baseColorScheme.onSecondaryContainer
                : baseColorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: MaterialStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? baseColorScheme.onSecondaryContainer
                : baseColorScheme.onSurfaceVariant,
          );
        }),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: baseColorScheme.primaryContainer,
        foregroundColor: baseColorScheme.onPrimaryContainer,
        elevation: 1,
      ),

      cardTheme: CardThemeData(
        color: baseColorScheme.surface,
        surfaceTintColor: baseColorScheme.surfaceTint,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: baseColorScheme.primary,
          foregroundColor: baseColorScheme.onPrimary,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: baseColorScheme.surfaceVariant.withOpacity(0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.all(16),
      ),

      textTheme: GoogleFonts.poppinsTextTheme(),
    );
  }
}
