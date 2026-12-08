import 'package:flutter/material.dart';

/// Definisi orb aurora pada kanvas referensi 390x844 dp.
@immutable
class AuroraOrbSpec {
  const AuroraOrbSpec({
    required this.color,
    required this.diameter,
    required this.left,
    required this.top,
  });

  final Color color;
  final double diameter;
  final double left;
  final double top;
}

/// Design tokens untuk Dashboard v2 (Liquid Glass).
/// Seluruh pasangan teks & permukaan menjaga rasio kontras WCAG AA (>= 4,5:1).
class DashboardV2Tokens {
  DashboardV2Tokens._();

  // ---------------------------------------------------------------------------
  // 1. AURORA BACKGROUND — STANDAR KEMENKES RI & PALET WEB RSAB (390x844)
  // ---------------------------------------------------------------------------
  static const Size referenceCanvas = Size(390, 844);

  static const List<Color> auroraBaseLight = [
    Color(0xFFF4FBFA), // Kemenkes Turqoise mist lembut
    Color(0xFFEEF8F7), // Kemenkes glass canvas
    Color(0xFFFFFFFF), // Putih bersih (#FFFFFF)
  ];

  static const List<Color> auroraBaseDark = [
    Color(0xFF05181C), // Deep Kemenkes Teal-Slate
    Color(0xFF072328),
    Color(0xFF041418),
  ];

  /// 6 Orb Liquid Glass 100% berbasis 4 Warna Resmi Kemenkes RI:
  /// - Turqoise Gelap (#00B9AD)
  /// - Turqoise Medium (#60C0D0)
  /// - Hijau Kuning (#CDDC29)
  /// - Abu-Abu / Netral Klinis (#686969)
  static const List<AuroraOrbSpec> auroraOrbs = [
    // 1. Kemenkes Hijau Kuning (#CDDC29) lembut kanan atas
    AuroraOrbSpec(
      color: Color.fromRGBO(205, 220, 41, 0.24),
      diameter: 280,
      left: 230,
      top: -50,
    ),
    // 2. Kemenkes Turqoise Gelap (#00B9AD) kiri atas
    AuroraOrbSpec(
      color: Color.fromRGBO(0, 185, 173, 0.30),
      diameter: 310,
      left: -100,
      top: 120,
    ),
    // 3. Kemenkes Turqoise Medium (#60C0D0) tengah kanan
    AuroraOrbSpec(
      color: Color.fromRGBO(96, 192, 208, 0.26),
      diameter: 320,
      left: 190,
      top: 330,
    ),
    // 4. Kemenkes Turqoise Gelap (#00B9AD) kiri tengah-bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(0, 185, 173, 0.24),
      diameter: 320,
      left: -110,
      top: 460,
    ),
    // 5. Kemenkes Turqoise Medium (#60C0D0) kanan bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(96, 192, 208, 0.22),
      diameter: 260,
      left: 220,
      top: 630,
    ),
    // 6. Kemenkes Hijau Kuning (#CDDC29) lembut bawah tengah
    AuroraOrbSpec(
      color: Color.fromRGBO(205, 220, 41, 0.18),
      diameter: 300,
      left: 50,
      top: 680,
    ),
  ];

  // ---------------------------------------------------------------------------
  // 2. TIPOGRAFI & IKON — KEMENKES RI (#00B9AD, #0E7490) & NAVY RSAB (#041434)
  // ---------------------------------------------------------------------------
  static const Color eyebrowBlue = Color(0xFF0C647D); // Clinical Cyan-Teal (6.5:1 on white, >= 4.5:1 WCAG AA)
  static const Color eyebrowBlueDark = Color(0xFF67E8F9); // Cyan Cerah untuk Dark Mode (>12:1 on #041434)

  static const Color textPrimary = Color(0xFF041434); // Web Navy Gelap (#041434 — 18.1:1 on white)
  static const Color textPrimaryDark = Color(0xFFFFFFFF); // Putih (#FFFFFF)

  static const Color textSubheading = Color(0xFF00615A); // Turunan Kemenkes #00B9AD (7.28:1 on white)
  static const Color textSubheadingDark = Color(0xFF60C0D0); // Kemenkes Turqoise Medium (#60C0D0)

  static const Color textSubtitle = Color(0xFF4F5252); // Turunan Kemenkes Abu-Abu #686969 (7.85:1)
  static const Color textSubtitleDark = Color(0xFFCBD5E1);

  static const Color iconPrimary = Color(0xFF006B64); // Kemenkes Turqoise Accessible (6.18:1)
  static const Color iconPrimaryDark = Color(0xFF00B9AD); // Kemenkes Turqoise Resmi (#00B9AD)

  static const Color chevron = Color(0xFF5A5B5B); // Kemenkes Abu-Abu (#686969 darkened for 6.5:1 on #EEF9F7)
  static const Color chevronDark = Color(0xFF9CA4B4); // Web Abu Kebiruan (#9CA4B4)

  static const Color tintedSubtitle = Color(0xFFEAFBFA);
  static const Color tintedArrowIcon = Color(0xFF041434); // Web Navy Gelap (#041434)

  static Color eyebrow(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? eyebrowBlueDark
          : eyebrowBlue;

  static Color primaryText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textPrimaryDark
          : textPrimary;

  static Color subheadingText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSubheadingDark
          : textSubheading;

  static Color subtitleText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSubtitleDark
          : textSubtitle;

  static Color primaryIcon(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? iconPrimaryDark
          : iconPrimary;

  static Color chevronColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? chevronDark : chevron;

  // ---------------------------------------------------------------------------
  // 3. PARAMETER GLASS & WARNA PERMUKAAN
  // ---------------------------------------------------------------------------
  static const double blurDefault = 25.0;
  static const double saturationDefault = 1.85;

  static const double blurBar = 30.0;
  static const double saturationBar = 2.0;

  static const double blurStandard = 16.0;

  static const Color tintedGradientStart = Color.fromRGBO(0, 125, 117, 0.94);
  static const Color tintedGradientEnd = Color.fromRGBO(0, 90, 84, 0.96);

  static const Color fallbackWhite = Color.fromRGBO(255, 255, 255, 0.88);
  static const Color fallbackDark = Color.fromRGBO(11, 29, 34, 0.92);

  static const BoxShadow glassShadow = BoxShadow(
    offset: Offset(0, 10),
    blurRadius: 26,
    color: Color.fromRGBO(0, 107, 100, 0.10),
  );

  static const BoxShadow logoCapsuleShadow = BoxShadow(
    offset: Offset(0, 10),
    blurRadius: 24,
    color: Color.fromRGBO(0, 107, 102, 0.14),
  );

  static const BoxShadow navActiveShadow = BoxShadow(
    offset: Offset(0, 8),
    blurRadius: 18,
    color: Color.fromRGBO(0, 107, 102, 0.26),
  );
}
