import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Konfigurasi ThemeData Liquid Glass untuk Light & Dark Mode.
class LiquidGlassTheme {
  LiquidGlassTheme._();

  static PageTransitionsTheme _buildPageTransitionsTheme(Color fillColor) {
    final builder = SharedAxisPageTransitionsBuilder(
      transitionType: SharedAxisTransitionType.horizontal,
      fillColor: fillColor,
    );
    return PageTransitionsTheme(
      builders: {
        TargetPlatform.android: builder,
        TargetPlatform.iOS: builder,
        TargetPlatform.windows: builder,
        TargetPlatform.macOS: builder,
        TargetPlatform.linux: builder,
      },
    );
  }

  // ---------------------------------------------------------------------------
  // LIGHT THEME
  // ---------------------------------------------------------------------------
  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: const Color(0xFF0F172A),
      displayColor: const Color(0xFF0F172A),
    );

    return base.copyWith(
      brightness: Brightness.light,
      primaryColor: LiquidGlassTokens.primaryBlue,
      scaffoldBackgroundColor: LiquidGlassTokens.backgroundLight,
      pageTransitionsTheme: _buildPageTransitionsTheme(
        LiquidGlassTokens.backgroundLight,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: LiquidGlassTokens.primaryBlue,
        brightness: Brightness.light,
        primary: LiquidGlassTokens.primaryBlue,
        surface: LiquidGlassTokens.surfaceSolidLight,
        onSurface: const Color(0xFF0F172A),
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: LiquidGlassTokens.borderRadiusLg,
          side: BorderSide(
            color: Colors.black.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
        color: LiquidGlassTokens.surfaceSolidLight,
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: const Color(0xFF0F172A),
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: LiquidGlassTokens.textMutedLight,
          fontSize: 14,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: LiquidGlassTokens.textSecondaryLight,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: const BorderSide(
            color: LiquidGlassTokens.primaryBlue,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: const BorderSide(
            color: LiquidGlassTokens.accentRed,
            width: 1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: LiquidGlassTokens.primaryBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48), // WCAG 48dp minimum tanpa force full-width
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: LiquidGlassTokens.borderRadiusMd,
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: LiquidGlassTokens.borderRadiusMd,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DARK THEME
  // ---------------------------------------------------------------------------
  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: const Color(0xFFF8FAFC),
      displayColor: const Color(0xFFF8FAFC),
    );

    return base.copyWith(
      brightness: Brightness.dark,
      primaryColor: LiquidGlassTokens.primaryBlueDark,
      scaffoldBackgroundColor: LiquidGlassTokens.backgroundDark,
      pageTransitionsTheme: _buildPageTransitionsTheme(
        LiquidGlassTokens.backgroundDark,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: LiquidGlassTokens.primaryBlueDark,
        brightness: Brightness.dark,
        primary: LiquidGlassTokens.primaryBlueDark,
        surface: LiquidGlassTokens.surfaceSolidDark,
        onSurface: const Color(0xFFF8FAFC),
      ),
      textTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: LiquidGlassTokens.borderRadiusLg,
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        color: LiquidGlassTokens.surfaceSolidDark,
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: const Color(0xFFF8FAFC),
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Color(0xFFF8FAFC)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF161F30),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: LiquidGlassTokens.textMutedDark,
          fontSize: 14,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: LiquidGlassTokens.textSecondaryDark,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: LiquidGlassTokens.borderRadiusMd,
          borderSide: const BorderSide(
            color: LiquidGlassTokens.primaryBlueDark,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: LiquidGlassTokens.primaryButtonDark,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: LiquidGlassTokens.borderRadiusMd,
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: LiquidGlassTokens.borderRadiusMd,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }
}
