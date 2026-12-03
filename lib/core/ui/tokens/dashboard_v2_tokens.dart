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
    Color(0xFFF5FBFA),
    Color(0xFFEEF9F7),
    Color(0xFFFFFFFF), // Putih (#FFFFFF)
  ];

  static const List<Color> auroraBaseDark = [
    Color(0xFF041434), // Web Navy Gelap (#041434)
    Color(0xFF071B2E),
    Color(0xFF041026),
  ];

  static const List<AuroraOrbSpec> auroraOrbs = [
    // 1. Kemenkes Hijau Kuning (#CDDC29 — R:205 G:220 B:41) kanan atas
    AuroraOrbSpec(
      color: Color.fromRGBO(205, 220, 41, 0.45),
      diameter: 280,
      left: 230,
      top: -50,
    ),
    // 2. Kemenkes Turqoise Gelap (#00B9AD — R:0 G:185 B:173) kiri atas
    AuroraOrbSpec(
      color: Color.fromRGBO(0, 185, 173, 0.52),
      diameter: 310,
      left: -100,
      top: 120,
    ),
    // 3. Web Hijau Mint/Emerald (#22D48A — R:34 G:212 B:138) tengah kanan
    AuroraOrbSpec(
      color: Color.fromRGBO(34, 212, 138, 0.44),
      diameter: 320,
      left: 190,
      top: 330,
    ),
    // 4. Kemenkes Turqoise Medium (#60C0D0 — R:96 G:192 B:208) kiri tengah-bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(96, 192, 208, 0.54),
      diameter: 320,
      left: -110,
      top: 460,
    ),
    // 5. Kemenkes Cyan-Teal lembut (#0E7490) kanan bawah (menggantikan ungu agar konsisten klinis RSAB)
    AuroraOrbSpec(
      color: Color.fromRGBO(14, 116, 144, 0.24),
      diameter: 260,
      left: 220,
      top: 630,
    ),
    // 6. Warm Sand lembut (#FCCCB4 — R:252 G:204 B:180) bawah tengah
    AuroraOrbSpec(
      color: Color.fromRGBO(252, 204, 180, 0.42),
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

  static const Color tintedGradientStart = Color.fromRGBO(0, 118, 110, 0.92);
  static const Color tintedGradientEnd = Color.fromRGBO(0, 82, 77, 0.95);

  static const Color fallbackWhite = Color.fromRGBO(255, 255, 255, 0.85);
  static const Color fallbackDark = Color.fromRGBO(11, 29, 34, 0.90);

  static const BoxShadow glassShadow = BoxShadow(
    offset: Offset(0, 18),
    blurRadius: 40,
    color: Color.fromRGBO(0, 107, 102, 0.18),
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
