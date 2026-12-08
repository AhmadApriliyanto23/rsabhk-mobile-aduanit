import 'package:flutter/material.dart';

/// Design tokens untuk Liquid Glass Design System (iOS 26 Style).
/// Menyediakan nilai terpusat untuk warna, radiasi, blur, specular highlight,
/// bayangan, dan kurva motion spring.
class LiquidGlassTokens {
  LiquidGlassTokens._();

  // ---------------------------------------------------------------------------
  // 1. BRAND & ACCENT COLORS — STANDAR RESMI KEMENKES RI & PALET WEB RSAB
  // ---------------------------------------------------------------------------
  /// 4 Warna Resmi Pedoman Logo Kemenkes RI:
  /// - Turqoise Gelap (#00B9AD — R:0 G:185 B:173)
  /// - Hijau Kuning   (#CDDC29 — R:205 G:220 B:41)
  /// - Turqoise Medium(#60C0D0 — R:96 G:192 B:208)
  /// - Abu-Abu        (#686969 — R:104 G:105 B:105)
  static const Color kemenkesTurquoise = Color(0xFF00B9AD);
  static const Color kemenkesYellowGreen = Color(0xFFCDDC29);
  static const Color kemenkesTurquoiseMedium = Color(0xFF60C0D0);
  static const Color kemenkesGrey = Color(0xFF686969);

  /// Palet Klinis RSAB (AntiSlopUI C1-compliant — tanpa aksen ungu/violet):
  /// - Hijau Mint/Emerald (#22D48A)
  /// - Clinical Cyan-Teal (#0E7490)
  /// - Soft Ice Cyan      (#E0F2FE)
  /// - Peach Sand         (#FCCCB4)
  /// - Navy Gelap         (#041434)
  /// - Abu Kebiruan       (#9CA4B4)
  static const Color webMintEmerald = Color(0xFF22D48A);
  static const Color webDeepPurple = Color(0xFF0E7490);
  static const Color webLavender = Color(0xFFE0F2FE);
  static const Color webPeach = Color(0xFFFCCCB4);
  static const Color webDarkNavy = Color(0xFF041434);
  static const Color webBlueGrey = Color(0xFF9CA4B4);

  /// Varian accessible (WCAG AA >= 4.5:1 di atas putih / dengan teks putih)
  static const Color kemenkesTeal = Color(0xFF006B64); // Turunan gelap #00B9AD (6.18:1 w/ white)
  static const Color primaryBlue = Color(0xFF006B64);
  static const Color primaryBlueDark = Color(0xFF00B9AD); // 8.70:1 on #061317
  static const Color primaryButtonDark = Color(0xFF007A72); // 5.15:1 w/ white

  /// Status & Category Accents (Kemenkes + Clinical RSAB Harmonized)
  static const Color accentGreen = Color(0xFF22D48A); // Web Mint/Emerald
  static const Color accentGreenAccessible = Color(0xFF006B64); // Kemenkes Turqoise Accessible
  static const Color accentOrange = Color(0xFFB45309); // AntiSlopUI Safety/Alert Clay (5.0:1 w/ white)
  static const Color accentPurple = Color(0xFF0E7490); // Clinical Cyan-Teal (menggantikan ungu)
  static const Color accentRed = Color(0xFFCC294E); // Web Tombol Kembali Coral Rose (5.12:1)
  static const Color accentCyan = Color(0xFF60C0D0); // Kemenkes Turqoise Medium

  /// WCAG AA Semantic Text Tokens (Berbasis Web Navy #041434 & Kemenkes Abu-Abu #686969)
  static const Color textPrimaryLight = Color(0xFF041434); // Web Navy Gelap (18.1:1 on white)
  static const Color textSecondaryLight = Color(0xFF4F5252); // Turunan #686969 (7.85:1 on white)
  static const Color textMutedLight = Color(0xFF686969); // Kemenkes Abu-Abu Resmi (5.51:1 on white)
  static const Color textPrimaryDark = Color(0xFFF0FDFA);
  static const Color textSecondaryDark = Color(0xFFCCFBF1); // 13.1:1 on #0B1D22
  static const Color textMutedDark = Color(0xFF9CA4B4); // Web Abu Kebiruan (6.85:1 on #0B1D22)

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
  // 2. AURORA BACKDROP PALETTE (Kemenkes Resmi + Ilustrasi Web RSAB)
  // ---------------------------------------------------------------------------
  static const Color auroraBlue = Color(0xFF60C0D0); // Kemenkes Turqoise Medium
  static const Color auroraIndigo = Color(0xFF00B9AD); // Kemenkes Turqoise Gelap
  static const Color auroraCyan = Color(0xFF22D48A); // Web Hijau Mint/Emerald
  static const Color auroraPurple = Color(0xFF0E7490); // Clinical Cyan-Teal (bebas ungu)
  static const Color auroraPink = Color(0xFFCDDC29); // Kemenkes Hijau Kuning

  // ---------------------------------------------------------------------------
  // 3. SURFACE & BACKGROUND TOKENS
  // ---------------------------------------------------------------------------
  static const Color backgroundLight = Color(0xFFFFFFFF); // Web Putih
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

  /// 1px Specular Border Gradient Colors (menggunakan #9CA4B4 Abu Kebiruan Web)
  static const List<Color> borderGradientLight = [
    Color(0xCCFFFFFF), // Top specular highlight (80%)
    Color(0x40FFFFFF), // Mid fade (25%)
    Color(0x4D9CA4B4), // Bottom rim Abu Kebiruan Web (#9CA4B4)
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
  // 8. MOTION & SPRING CURVES (AntiSlopUI Motion Table: 100-300 ms)
  // ---------------------------------------------------------------------------
  static const Duration durationFast = Duration(milliseconds: 140);
  static const Duration durationSpring = Duration(milliseconds: 220);
  static const Duration durationPage = Duration(milliseconds: 260);
  static const Duration durationStaggerStep = Duration(milliseconds: 30);

  /// Apple-style critically damped spring deceleration (strictly bounded [0, 1])
  static const Curve springCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Subtle spring overshoot strictly for spatial transforms (scale / pill slide)
  static const Curve springBounceCurve = Cubic(0.34, 1.24, 0.64, 1.0);
  static const Curve morphCurve = Curves.easeInOutCubicEmphasized;
}
