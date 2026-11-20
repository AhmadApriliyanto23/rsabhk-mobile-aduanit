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
  // 1. AURORA BACKGROUND (390x844 reference)
  // ---------------------------------------------------------------------------
  static const Size referenceCanvas = Size(390, 844);

  static const List<Color> auroraBaseLight = [
    Color(0xFFE3EEFB),
    Color(0xFFDCEBF8),
    Color(0xFFE4EEF9),
  ];

  static const List<Color> auroraBaseDark = [
    Color(0xFF0A1120),
    Color(0xFF0D1629),
    Color(0xFF090F1D),
  ];

  static const List<AuroraOrbSpec> auroraOrbs = [
    // Ungu kanan atas
    AuroraOrbSpec(
      color: Color.fromRGBO(139, 92, 246, 0.60),
      diameter: 280,
      left: 230,
      top: -50,
    ),
    // Cyan kiri atas
    AuroraOrbSpec(
      color: Color.fromRGBO(34, 211, 238, 0.65),
      diameter: 310,
      left: -100,
      top: 120,
    ),
    // Biru tengah kanan
    AuroraOrbSpec(
      color: Color.fromRGBO(37, 99, 235, 0.55),
      diameter: 320,
      left: 190,
      top: 330,
    ),
    // Teal kiri tengah-bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(20, 184, 166, 0.60),
      diameter: 320,
      left: -110,
      top: 460,
    ),
    // Ungu kanan bawah
    AuroraOrbSpec(
      color: Color.fromRGBO(124, 58, 237, 0.45),
      diameter: 260,
      left: 220,
      top: 630,
    ),
    // Biru bawah tengah
    AuroraOrbSpec(
      color: Color.fromRGBO(59, 130, 246, 0.55),
      diameter: 300,
      left: 50,
      top: 680,
    ),
  ];

  // ---------------------------------------------------------------------------
  // 2. TIPOGRAFI & IKON (WCAG AA >= 4.5:1 Verified)
  // ---------------------------------------------------------------------------
  static const Color eyebrowBlue = Color(0xFF0B3B73);
  static const Color eyebrowBlueDark = Color(0xFF93C5FD);

  static const Color textPrimary = Color(0xFF0A2540);
  static const Color textPrimaryDark = Color(0xFFF8FAFC);

  static const Color textSubheading = Color(0xFF1E3A5F);
  static const Color textSubheadingDark = Color(0xFFCBD5E1);

  static const Color textSubtitle = Color(0xFF2A3E5C);
  static const Color textSubtitleDark = Color(0xFFCBD5E1);

  static const Color iconPrimary = Color(0xFF0B5CAD);
  static const Color iconPrimaryDark = Color(0xFF60A5FA);

  static const Color chevron = Color(0xFF3E5675);
  static const Color chevronDark = Color(0xFF94A3B8);

  static const Color tintedSubtitle = Color(0xFFEAF2FC);
  static const Color tintedArrowIcon = Color(0xFF0A3A6B);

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

  static const Color tintedGradientStart = Color.fromRGBO(9, 58, 128, 0.88);
  static const Color tintedGradientEnd = Color.fromRGBO(8, 44, 104, 0.90);

  static const Color fallbackWhite = Color.fromRGBO(255, 255, 255, 0.85);
  static const Color fallbackDark = Color.fromRGBO(19, 26, 41, 0.90);

  static const BoxShadow glassShadow = BoxShadow(
    offset: Offset(0, 18),
    blurRadius: 40,
    color: Color.fromRGBO(30, 70, 150, 0.20),
  );

  static const BoxShadow logoCapsuleShadow = BoxShadow(
    offset: Offset(0, 10),
    blurRadius: 24,
    color: Color.fromRGBO(30, 70, 150, 0.14),
  );

  static const BoxShadow navActiveShadow = BoxShadow(
    offset: Offset(0, 8),
    blurRadius: 18,
    color: Color.fromRGBO(30, 70, 150, 0.28),
  );
}
