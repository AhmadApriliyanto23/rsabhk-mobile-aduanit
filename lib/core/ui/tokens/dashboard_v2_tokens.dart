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
  // 1. AURORA BACKGROUND — PALET STANDAR KEMENKES RI (390x844 reference)
  // ---------------------------------------------------------------------------
  static const Size referenceCanvas = Size(390, 844);

  static const List<Color> auroraBaseLight = [
    Color(0xFFE4F5F2),
    Color(0xFFDDF2EE),
    Color(0xFFE8F6F2),
  ];

  static const List<Color> auroraBaseDark = [
    Color(0xFF06161A),
    Color(0xFF091E24),
    Color(0xFF051216),
  ];

  static const List<AuroraOrbSpec> auroraOrbs = [
    // Kemenkes Lime Hijau Muda kanan atas
    AuroraOrbSpec(
      color: Color.fromRGBO(140, 198, 63, 0.48),
      diameter: 280,
      left: 230,
      top: -50,
    ),
    // Kemenkes Turquoise kiri atas
    AuroraOrbSpec(
      color: Color.fromRGBO(0, 177, 169, 0.58),
      diameter: 310,
      left: -100,
      top: 120,
    ),
    // Kemenkes Tosca tengah kanan
    AuroraOrbSpec(
      color: Color.fromRGBO(16, 185, 129, 0.50),
      diameter: 320,
      left: 190,
      top: 330,
    ),
    // Kemenkes Deep Teal kiri tengah-bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(0, 135, 124, 0.55),
      diameter: 320,
      left: -110,
      top: 460,
    ),
    // Web Action Sky Blue kanan bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(0, 149, 255, 0.42),
      diameter: 260,
      left: 220,
      top: 630,
    ),
    // Kemenkes Mint bawah tengah
    AuroraOrbSpec(
      color: Color.fromRGBO(20, 184, 166, 0.52),
      diameter: 300,
      left: 50,
      top: 680,
    ),
  ];

  // ---------------------------------------------------------------------------
  // 2. TIPOGRAFI & IKON — STANDAR KEMENKES (WCAG AA >= 4.5:1 Verified)
  // ---------------------------------------------------------------------------
  static const Color eyebrowBlue = Color(0xFF004D47);
  static const Color eyebrowBlueDark = Color(0xFF5EEAD4);

  static const Color textPrimary = Color(0xFF0A253B);
  static const Color textPrimaryDark = Color(0xFFF0FDFA);

  static const Color textSubheading = Color(0xFF134047);
  static const Color textSubheadingDark = Color(0xFFCCFBF1);

  static const Color textSubtitle = Color(0xFF21484E);
  static const Color textSubtitleDark = Color(0xFFCBD5E1);

  static const Color iconPrimary = Color(0xFF00615C);
  static const Color iconPrimaryDark = Color(0xFF2DD4BF);

  static const Color chevron = Color(0xFF33575E);
  static const Color chevronDark = Color(0xFF94A3B8);

  static const Color tintedSubtitle = Color(0xFFE6FAF7);
  static const Color tintedArrowIcon = Color(0xFF004D47);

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
