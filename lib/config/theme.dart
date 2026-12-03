import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Brand Colors ──
  static const Color primary = Color(0xFFFF5C00);
  static const Color primaryDark = Color(0xFFE04F00);
  static const Color primaryLight = Color(0xFFFFF1EB);
  static const Color background = Color(0xFFF8F9FA);
  static const Color charcoal = Color(0xFF121417);
  static const Color surfaceDark = Color(0xFF121417);
  static const Color surface = Colors.white;
  static const Color surfaceDarkElevated = Color(0xFF1C1F24);
  static const Color onSurface = Color(0xFF111827);
  static const Color onSurfaceDark = Color(0xFFF9FAFB);
  static const Color border = Color(0xFFF0F1F4);
  static const Color borderDark = Color(0xFF2A2E35);
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color amber = Color(0xFFD97706);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color divider = Color(0xFFE5E7EB);

  // ── Dairy Domain Semantic Colors (Accessibility & Visual Cues) ──
  static const Color delivered = Color(0xFF10B981); // Emerald Green
  static const Color deliveredBg = Color(0xFFECFDF5);
  static const Color cowMilk = Color(0xFFD97706); // Amber
  static const Color cowMilkBg = Color(0xFFFEF3C7);
  static const Color buffaloMilk = Color(0xFF06B6D4); // Cyan
  static const Color buffaloMilkBg = Color(0xFFCFFAFE);
  static const Color skipped = Color(0xFFEF4444); // Alert Red
  static const Color skippedBg = Color(0xFFFEE2E2);
  static const Color paused = Color(0xFFEF4444);

  // ── Elevation & Shadow Helpers ──
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x09000000), blurRadius: 30, offset: Offset(0, 10)),
  ];
  static const List<BoxShadow> floatingShadow = [
    BoxShadow(color: Color(0x47000000), blurRadius: 40, offset: Offset(0, 16)),
  ];

  /// Resolves the primary color for a given milk type
  static Color getMilkColor(String milkType) {
    return milkType.toLowerCase() == 'buffalo' ? buffaloMilk : cowMilk;
  }

  /// Resolves the tinted background color for a given milk type
  static Color getMilkBgColor(String milkType) {
    return milkType.toLowerCase() == 'buffalo' ? buffaloMilkBg : cowMilkBg;
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        onPrimary: Colors.white,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
      textTheme: GoogleFonts.workSansTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: GoogleFonts.workSans(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        shadowColor: primary.withValues(alpha: 0.08),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.workSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: GoogleFonts.workSans(color: textSecondary),
        hintStyle: GoogleFonts.workSans(color: textMuted),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 8,
      ),
    );
  }
}
