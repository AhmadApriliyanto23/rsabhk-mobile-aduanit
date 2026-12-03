import 'dart:ui' show FontFeature;

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Konfigurasi ThemeData Liquid Glass (v2) untuk Light & Dark Mode
/// dengan pasangan tipografi standar profesional rumah sakit & Kemenkes RI:
/// - Display & Headings: Plus Jakarta Sans (tegas, modern, institusional)
/// - Body, Form & KPI: Source Sans 3 (keterbacaan klinis tinggi + angka tabular)
class LiquidGlassTheme {
  LiquidGlassTheme._();

  static const List<FontFeature> _tabularNumbers = [
    FontFeature.tabularFigures(),
  ];

  /// Membangun skala tipografi profesional RSAB Harapan Kita (Kemenkes RI)
  /// berbasis Plus Jakarta Sans (heading) + Source Sans 3 (body/data)
  /// dengan 3 bobot utama (400 / 600 / 700) dan angka tabular untuk KPI/tiket.
  static TextTheme _buildTextTheme(
    TextTheme base, {
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    final display = GoogleFonts.plusJakartaSansTextTheme(base).apply(
      bodyColor: primaryColor,
      displayColor: primaryColor,
    );
    final body = GoogleFonts.sourceSans3TextTheme(base).apply(
      bodyColor: primaryColor,
      displayColor: primaryColor,
    );

    return body.copyWith(
      displayLarge: display.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        height: 1.14,
        color: primaryColor,
      ),
      displayMedium: display.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.55,
        height: 1.16,
        color: primaryColor,
      ),
      displaySmall: display.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
        height: 1.18,
        color: primaryColor,
      ),
      headlineLarge: display.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.2,
        color: primaryColor,
      ),
      headlineMedium: display.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.22,
        color: primaryColor,
      ),
      headlineSmall: display.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.24,
        color: primaryColor,
      ),
      titleLarge: display.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.26,
        color: primaryColor,
      ),
      titleMedium: display.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.32,
        color: primaryColor,
        fontFeatures: _tabularNumbers,
      ),
      titleSmall: display.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.0,
        height: 1.35,
        color: primaryColor,
      ),
      bodyLarge: body.bodyLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.0,
        height: 1.5,
        color: primaryColor,
      ),
      bodyMedium: body.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.05,
        height: 1.46,
        color: primaryColor,
        fontFeatures: _tabularNumbers,
      ),
      bodySmall: body.bodySmall?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.1,
        height: 1.42,
        color: secondaryColor,
        fontFeatures: _tabularNumbers,
      ),
      labelLarge: body.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.3,
        color: primaryColor,
      ),
      labelMedium: body.labelMedium?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.3,
        color: primaryColor,
        fontFeatures: _tabularNumbers,
      ),
      labelSmall: body.labelSmall?.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.35,
        height: 1.28,
        color: secondaryColor,
      ),
    );
  }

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
    final textTheme = _buildTextTheme(
      base.textTheme,
      primaryColor: DashboardV2Tokens.textPrimary,
      secondaryColor: DashboardV2Tokens.textSubtitle,
    );

    final inputRadius = BorderRadius.circular(16);

    return base.copyWith(
      brightness: Brightness.light,
      primaryColor: DashboardV2Tokens.iconPrimary,
      scaffoldBackgroundColor: DashboardV2Tokens.auroraBaseLight.first,
      pageTransitionsTheme: _buildPageTransitionsTheme(
        DashboardV2Tokens.auroraBaseLight.first,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: DashboardV2Tokens.iconPrimary,
        brightness: Brightness.light,
        primary: DashboardV2Tokens.iconPrimary,
        surface: LiquidGlassTokens.surfaceSolidLight,
        onSurface: DashboardV2Tokens.textPrimary,
      ),
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.72),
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
          color: DashboardV2Tokens.textPrimary,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: DashboardV2Tokens.textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.86),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: DashboardV2Tokens.chevron,
          fontSize: 14,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: DashboardV2Tokens.textSubtitle,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: LiquidGlassTokens.webBlueGrey.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: LiquidGlassTokens.webBlueGrey.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: const BorderSide(
            color: DashboardV2Tokens.iconPrimary,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: const BorderSide(
            color: LiquidGlassTokens.accentRed,
            width: 1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: DashboardV2Tokens.iconPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48), // WCAG 48dp minimum tanpa force full-width
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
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
            borderRadius: BorderRadius.circular(16),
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
    final textTheme = _buildTextTheme(
      base.textTheme,
      primaryColor: DashboardV2Tokens.textPrimaryDark,
      secondaryColor: DashboardV2Tokens.textSubtitleDark,
    );

    final inputRadius = BorderRadius.circular(16);

    return base.copyWith(
      brightness: Brightness.dark,
      primaryColor: DashboardV2Tokens.iconPrimaryDark,
      scaffoldBackgroundColor: DashboardV2Tokens.auroraBaseDark.first,
      pageTransitionsTheme: _buildPageTransitionsTheme(
        DashboardV2Tokens.auroraBaseDark.first,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: DashboardV2Tokens.iconPrimaryDark,
        brightness: Brightness.dark,
        primary: DashboardV2Tokens.iconPrimaryDark,
        surface: LiquidGlassTokens.surfaceSolidDark,
        onSurface: DashboardV2Tokens.textPrimaryDark,
      ),
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.14),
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
          color: DashboardV2Tokens.textPrimaryDark,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: DashboardV2Tokens.textPrimaryDark),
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
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.16),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: const BorderSide(
            color: DashboardV2Tokens.iconPrimaryDark,
            width: 1.6,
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
            borderRadius: BorderRadius.circular(16),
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
            borderRadius: BorderRadius.circular(16),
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
