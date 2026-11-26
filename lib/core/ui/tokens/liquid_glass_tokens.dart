import 'package:flutter/material.dart';

/// Design tokens untuk Liquid Glass Design System (iOS 26 Style).
/// Menyediakan nilai terpusat untuk warna, radiasi, blur, specular highlight,
/// bayangan, dan kurva motion spring.
class LiquidGlassTokens {
  LiquidGlassTokens._();

  // ---------------------------------------------------------------------------
  // 1. BRAND & ACCENT COLORS — STANDAR PALET KEMENKES RI (WCAG AA >= 4.5:1)
  // ---------------------------------------------------------------------------
  /// Kemenkes Primary Tosca/Teal (6.15:1 on white) & Web Action Blue
  static const Color kemenkesTeal = Color(0xFF006B66);
  static const Color kemenkesTurquoise = Color(0xFF00B1A9);
  static const Color kemenkesLime = Color(0xFF8CC63F);
  static const Color webActionBlue = Color(0xFF0095FF);
  static const Color webCoralRed = Color(0xFFCC294E);

  static const Color primaryBlue = Color(0xFF006B66); // Kemenkes Primary Tosca
  static const Color primaryBlueDark = Color(0xFF2DD4BF); // 9.25:1 on #0B191E
  static const Color primaryButtonDark = Color(0xFF007972); // 5.18:1 w/ white

  /// Status & Category Accents (Kemenkes Harmonized)
  static const Color accentGreen = Color(0xFF10B981);
  static const Color accentGreenAccessible = Color(0xFF006B54); // 6.24:1 w/ white
  static const Color accentOrange = Color(0xFFF59E0B);
  static const Color accentPurple = Color(0xFF6B21A8);
  static const Color accentRed = Color(0xFFCC294E); // 5.12:1 on white (Coral Rose)
  static const Color accentCyan = Color(0xFF00B1A9);

  /// WCAG AA Semantic Text Tokens
  static const Color textPrimaryLight = Color(0xFF0A2E36);
  static const Color textSecondaryLight = Color(0xFF33535C); // 7.82:1 on white
  static const Color textMutedLight = Color(0xFF43636B); // 6.38:1 on white
  static const Color textPrimaryDark = Color(0xFFF0FDFA);
  static const Color textSecondaryDark = Color(0xFFCCFBF1); // 13.1:1 on #0B191E
  static const Color textMutedDark = Color(0xFF94A3B8); // 6.4:1 on #0B191E

  static Color textPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textPrimaryDark
          : textPrimaryLight;

  static Color textSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSecondaryDark
          : textSecondaryLight;

  static Color textMuted(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textMutedDark
          : textMutedLight;

  static Color primaryAccent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? primaryBlueDark
          : primaryBlue;

  static Color primaryButtonFill(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? primaryButtonDark
          : primaryBlue;

  // ---------------------------------------------------------------------------
  // 2. AURORA BACKDROP PALETTE (Kemenkes Tosca, Emerald, Lime, & Web Blue)
  // ---------------------------------------------------------------------------
  static const Color auroraBlue = Color(0xFF0095FF);
  static const Color auroraIndigo = Color(0xFF006B66);
  static const Color auroraCyan = Color(0xFF00B1A9);
  static const Color auroraPurple = Color(0xFF8CC63F);
  static const Color auroraPink = Color(0xFF10B981);

  // ---------------------------------------------------------------------------
  // 3. SURFACE & BACKGROUND TOKENS
  // ---------------------------------------------------------------------------
  static const Color backgroundLight = Color(0xFFF0FAF8);
  static const Color backgroundDark = Color(0xFF061317);

  static const Color surfaceSolidLight = Color(0xFFFFFFFF);
  static const Color surfaceSolidDark = Color(0xFF0B1D22);

  /// Translucent solid fallback fills (~95%) for Reduce Transparency / GlassQuality.fallback
  static const Color fallbackFillLight = Color(0xF2FFFFFF);
  static const Color fallbackFillDark = Color(0xF20B1D22);

  // ---------------------------------------------------------------------------
  // 4. GLASS REFLECTION & SPECULAR HIGHLIGHT
  // ---------------------------------------------------------------------------
  /// Light mode glass fill
  static const Color glassFillLight = Color(0xB2FFFFFF); // ~70% white
  static const Color glassFillSubtleLight = Color(0x66FFFFFF); // ~40% white

  /// Dark mode glass fill
  static const Color glassFillDark = Color(0x99121B2B); // ~60% dark navy
  static const Color glassFillSubtleDark = Color(0x66121B2B);

  /// 1px Specular Border Gradient Colors
  static const List<Color> borderGradientLight = [
    Color(0xCCFFFFFF), // Top specular highlight (80%)
    Color(0x40FFFFFF), // Mid fade (25%)
    Color(0x2094A3B8), // Bottom rim (12%)
  ];

  static const List<Color> borderGradientDark = [
    Color(0x4DFFFFFF), // Top specular highlight (30%)
    Color(0x1FFFFFFF), // Mid fade (12%)
    Color(0x10000000), // Bottom rim (6%)
  ];

  /// Outer soft diffuse shadows
  static List<BoxShadow> glassShadowLight({double elevation = 1.0}) => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04 * elevation),
          blurRadius: 16 * elevation,
          offset: Offset(0, 6 * elevation),
        ),
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.02 * elevation),
          blurRadius: 4 * elevation,
          offset: Offset(0, 2 * elevation),
        ),
      ];

  static List<BoxShadow> glassShadowDark({double elevation = 1.0}) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35 * elevation),
          blurRadius: 20 * elevation,
          offset: Offset(0, 8 * elevation),
        ),
      ];

  // ---------------------------------------------------------------------------
  // 5. BLUR VALUES (SIGMA)
  // ---------------------------------------------------------------------------
  /// Kualitas Premium: Bottom Bar, Dialog, Header
  static const double blurPremium = 24.0;

  /// Kualitas Standard: Floating Card, Sheets
  static const double blurStandard = 14.0;

  /// Kualitas Subtle: Chips, small indicators
  static const double blurSubtle = 8.0;

  // ---------------------------------------------------------------------------
  // 6. RADII (iOS 26 High Curvature)
  // ---------------------------------------------------------------------------
  static const double radiusSm = 12.0;
  static const double radiusMd = 18.0;
  static const double radiusLg = 24.0;
  static const double radiusXl = 32.0;
  static const double radiusPill = 999.0;

  static BorderRadius get borderRadiusSm => BorderRadius.circular(radiusSm);
  static BorderRadius get borderRadiusMd => BorderRadius.circular(radiusMd);
  static BorderRadius get borderRadiusLg => BorderRadius.circular(radiusLg);
  static BorderRadius get borderRadiusXl => BorderRadius.circular(radiusXl);
  static BorderRadius get borderRadiusPill => BorderRadius.circular(radiusPill);

  // ---------------------------------------------------------------------------
  // 7. SPACING TOKENS
  // ---------------------------------------------------------------------------
  static const double space2 = 2.0;
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;

  // ---------------------------------------------------------------------------
  // 8. MOTION & SPRING CURVES (200 - 350 ms)
  // ---------------------------------------------------------------------------
  static const Duration durationFast = Duration(milliseconds: 180);
  static const Duration durationSpring = Duration(milliseconds: 280);
  static const Duration durationPage = Duration(milliseconds: 320);
  static const Duration durationStaggerStep = Duration(milliseconds: 40);

  /// Apple-style critically damped spring deceleration (strictly bounded [0, 1])
  static const Curve springCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Subtle spring overshoot strictly for spatial transforms (scale / pill slide)
  static const Curve springBounceCurve = Cubic(0.34, 1.24, 0.64, 1.0);
  static const Curve morphCurve = Curves.easeInOutCubicEmphasized;
}
