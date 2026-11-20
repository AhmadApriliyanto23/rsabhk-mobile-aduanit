import 'dart:ui';
import 'package:flutter/material.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Tingkat kualitas rendering glass
enum GlassQuality {
  /// Digunakan pada elemen navigasi tetap (Bottom Bar, Floating Header, Dialog).
  premium,

  /// Digunakan pada card dalam scroll view moderat.
  standard,

  /// Translucent solid container tanpa BackdropFilter (low-end / reduce transparency).
  fallback,
}

/// Widget permukaan Liquid Glass dengan refraksi blur, 1px specular gradient
/// highlight di tepi, dan isolasi [RepaintBoundary].
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.quality = GlassQuality.standard,
    this.tint,
    this.borderGradient,
    this.borderColor,
    this.borderWidth = 1.0,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.elevation = 1.0,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final GlassQuality quality;
  final Color? tint;
  final Gradient? borderGradient;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final double elevation;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mediaQuery = MediaQuery.maybeOf(context);

    // Cek apakah sistem menyalakan Reduce Transparency / High Contrast / Aksesibilitas
    final bool highContrast = mediaQuery?.highContrast ?? false;
    final bool reduceTransparency =
        (mediaQuery?.accessibleNavigation ?? false) || highContrast;
    final bool preferSolid =
        reduceTransparency || quality == GlassQuality.fallback;

    final effectiveRadius = borderRadius ?? LiquidGlassTokens.borderRadiusLg;

    // Warna dasar kaca atau solid fallback yang terjamin kontrasnya
    final Color effectiveFill;
    if (tint != null) {
      effectiveFill = highContrast ? tint!.withValues(alpha: 1.0) : tint!;
    } else if (highContrast) {
      effectiveFill = isDark
          ? LiquidGlassTokens.surfaceSolidDark
          : LiquidGlassTokens.surfaceSolidLight;
    } else if (preferSolid) {
      effectiveFill = isDark
          ? LiquidGlassTokens.fallbackFillDark
          : LiquidGlassTokens.fallbackFillLight;
    } else {
      effectiveFill = isDark
          ? LiquidGlassTokens.glassFillDark
          : LiquidGlassTokens.glassFillLight;
    }

    // Border highlight gradient atau border kontras tinggi untuk solid mode
    final Gradient effectiveBorderGradient = borderGradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? LiquidGlassTokens.borderGradientDark
              : LiquidGlassTokens.borderGradientLight,
        );

    final double effectiveBorderWidth =
        highContrast && borderWidth < 1.5 ? 1.5 : borderWidth;

    final Color? effectiveBorderColor;
    if (highContrast) {
      effectiveBorderColor = borderColor ??
          (isDark ? Colors.white : LiquidGlassTokens.textPrimaryLight);
    } else if (preferSolid && borderColor == null && borderGradient == null) {
      effectiveBorderColor = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : LiquidGlassTokens.textPrimaryLight.withValues(alpha: 0.10);
    } else {
      effectiveBorderColor = borderColor;
    }

    final double blurSigma = switch (quality) {
      GlassQuality.premium => LiquidGlassTokens.blurPremium,
      GlassQuality.standard => LiquidGlassTokens.blurStandard,
      GlassQuality.fallback => 0.0,
    };

    final shadows = isDark
        ? LiquidGlassTokens.glassShadowDark(elevation: elevation)
        : LiquidGlassTokens.glassShadowLight(elevation: elevation);

    Widget content = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: effectiveFill,
        borderRadius: effectiveRadius,
      ),
      child: child,
    );

    // Bungkus dengan BackdropFilter hanya jika aktif (bukan mode fallback / reduce transparency)
    if (!preferSolid && blurSigma > 0.0) {
      content = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: content,
      );
    }

    // Border 1px specular highlight container
    Widget surface = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        boxShadow: elevation > 0 ? shadows : null,
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        clipBehavior: clipBehavior,
        child: CustomPaint(
          foregroundPainter: _GlassBorderPainter(
            borderRadius: effectiveRadius,
            gradient: effectiveBorderGradient,
            color: effectiveBorderColor,
            borderWidth: effectiveBorderWidth,
          ),
          child: content,
        ),
      ),
    );

    // Isolasi repainting agar performa rendering tetap 60 fps
    return RepaintBoundary(child: surface);
  }
}

/// Painter kustom untuk menggambar border gradient 1px presisi di sekeliling radius
class _GlassBorderPainter extends CustomPainter {
  const _GlassBorderPainter({
    required this.borderRadius,
    required this.gradient,
    this.color,
    required this.borderWidth,
  });

  final BorderRadius borderRadius;
  final Gradient gradient;
  final Color? color;
  final double borderWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (borderWidth <= 0) return;

    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(borderWidth / 2);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    if (color != null) {
      paint.color = color!;
    } else {
      paint.shader = gradient.createShader(rect);
    }

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassBorderPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.color != color ||
        oldDelegate.gradient != gradient;
  }
}
