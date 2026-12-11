import 'dart:ui';
import 'package:flutter/material.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Tingkat kualitas rendering glass untuk komponen `GlassCard` / `GlassAppBar`.
enum GlassQuality {
  /// Elemen navigasi tetap (AppBar, Dialog, Header).
  premium,

  /// Card dalam scroll view moderat.
  standard,

  /// Translucent solid container tanpa BackdropFilter (fallback / list panjang).
  fallback,
}

/// Varian visual permukaan [GlassSurface].
enum GlassSurfaceVariant {
  /// Frosted glass jernih untuk tombol header dan kartu menu.
  frosted,

  /// Frosted biru gelap untuk kartu aksi utama ("Request Permintaan Baru").
  tinted,

  /// Permukaan dock bottom bar dengan blur 30 dan saturasi 2.0.
  bar,
}

/// Tingkat kualitas rendering untuk menjaga anggaran maksimal 3 BackdropFilter aktif.
enum GlassSurfaceTier {
  /// BackdropFilter penuh (blur 25–30 + saturasi 1.85–2.0).
  premium,

  /// BackdropFilter ringan (blur 16 tanpa matriks saturasi).
  standard,

  /// Simulasi frosted berlapis tanpa BackdropFilter agar 60 fps di list/menu.
  simulated,

  /// Permukaan solid putih semi-transparan alpha .85 tanpa blur.
  fallback,
}

/// Konfigurasi internal yang diteruskan ke [GlassSurfaceAdapter].
@immutable
class GlassSurfaceRenderConfig {
  const GlassSurfaceRenderConfig({
    required this.variant,
    required this.tier,
    required this.isDark,
    required this.highContrast,
    required this.preferFallback,
    required this.borderRadius,
    required this.width,
    required this.height,
    required this.constraints,
    required this.shadows,
    required this.clipBehavior,
    required this.child,
    this.borderColor,
  });

  final GlassSurfaceVariant variant;
  final GlassSurfaceTier tier;
  final bool isDark;
  final bool highContrast;
  final bool preferFallback;
  final BorderRadius borderRadius;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final List<BoxShadow> shadows;
  final Clip clipBehavior;
  final Widget child;
  final Color? borderColor;
}

/// Abstraksi adapter agar engine kaca (native dart:ui vs liquid_glass_widgets)
/// dapat diganti di satu tempat tanpa menyentuh kode layar.
abstract class GlassSurfaceAdapter {
  const GlassSurfaceAdapter();

  Widget buildSurface(BuildContext context, GlassSurfaceRenderConfig config);
}

/// Satu komponen permukaan Liquid Glass reusable untuk seluruh aplikasi.
class GlassSurface extends StatefulWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.variant = GlassSurfaceVariant.frosted,
    this.tier = GlassSurfaceTier.premium,
    this.borderRadius,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.constraints,
    this.shadows,
    this.onTap,
    this.semanticLabel,
    this.tooltip,
    this.borderColor,
    this.forceFallback = false,
    this.clipBehavior = Clip.antiAlias,
  });

  /// Adapter aktif; dapat diganti secara global (mis. ke `liquid_glass_widgets`).
  static GlassSurfaceAdapter adapter = const _NativeGlassSurfaceAdapter();

  /// Aktifkan untuk perangkat low-end atau renderer non-Impeller agar menonaktifkan blur.
  static bool lowEndFallbackMode = false;

  final Widget child;
  final GlassSurfaceVariant variant;
  final GlassSurfaceTier tier;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final String? tooltip;
  final Color? borderColor;
  final bool forceFallback;
  final Clip clipBehavior;

  @override
  State<GlassSurface> createState() => _GlassSurfaceState();
}

class _GlassSurfaceState extends State<GlassSurface> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mediaQuery = MediaQuery.maybeOf(context);
    final bool highContrast = mediaQuery?.highContrast ?? false;
    final bool reduceTransparency =
        (mediaQuery?.accessibleNavigation ?? false) || highContrast;
    final bool preferFallback = reduceTransparency ||
        widget.forceFallback ||
        GlassSurface.lowEndFallbackMode ||
        widget.tier == GlassSurfaceTier.fallback;

    final BorderRadius effectiveRadius =
        widget.borderRadius ?? const BorderRadius.all(Radius.circular(24));

    Widget innerContent = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    if (widget.onTap != null) {
      innerContent = Container(
        width: widget.width,
        height: widget.height,
        constraints: widget.constraints,
        alignment: Alignment.center,
        child: innerContent,
      );
      innerContent = Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: effectiveRadius,
          splashColor: widget.variant == GlassSurfaceVariant.tinted
              ? Colors.white.withValues(alpha: 0.14)
              : null,
          highlightColor: widget.variant == GlassSurfaceVariant.tinted
              ? Colors.white.withValues(alpha: 0.08)
              : null,
          onTap: widget.onTap,
          onHighlightChanged: _setPressed,
          child: innerContent,
        ),
      );
    } else if (widget.width != null ||
        widget.height != null ||
        widget.constraints != null) {
      innerContent = Container(
        width: widget.width,
        height: widget.height,
        constraints: widget.constraints,
        child: innerContent,
      );
    }

    final Color? interactiveBorderColor = _pressed
        ? (widget.variant == GlassSurfaceVariant.tinted
            ? Colors.white.withValues(alpha: 0.55)
            : LiquidGlassTokens.kemenkesTurquoise.withValues(
                alpha: isDark ? 0.55 : 0.48,
              ))
        : widget.borderColor;

    final List<BoxShadow> effectiveShadows = widget.shadows ??
        (_pressed
            ? [
                BoxShadow(
                  offset: const Offset(0, 4),
                  blurRadius: 14,
                  color: LiquidGlassTokens.kemenkesTeal.withValues(
                    alpha: isDark ? 0.28 : 0.14,
                  ),
                ),
              ]
            : const [DashboardV2Tokens.glassShadow]);

    Widget surface = GlassSurface.adapter.buildSurface(
      context,
      GlassSurfaceRenderConfig(
        variant: widget.variant,
        tier: widget.tier,
        isDark: isDark,
        highContrast: highContrast,
        preferFallback: preferFallback,
        borderRadius: effectiveRadius,
        constraints: widget.constraints,
        width: widget.width,
        height: widget.height,
        shadows: effectiveShadows,
        clipBehavior: widget.clipBehavior,
        borderColor: interactiveBorderColor,
        child: innerContent,
      ),
    );

    // AntiSlopUI K3: feedback tekan berbasis border/shadow/tint (140ms) tanpa scaling kartu.
    if (widget.onTap != null) {
      surface = AnimatedContainer(
        duration: LiquidMotion.duration(
          context,
          LiquidGlassTokens.durationFast,
        ),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: effectiveRadius,
          color: _pressed
              ? (widget.variant == GlassSurfaceVariant.tinted
                  ? Colors.white.withValues(alpha: 0.06)
                  : LiquidGlassTokens.kemenkesTurquoise.withValues(
                      alpha: isDark ? 0.08 : 0.05,
                    ))
              : Colors.transparent,
        ),
        child: surface,
      );
    }

    if (widget.margin != null) {
      surface = Padding(padding: widget.margin!, child: surface);
    }

    if (widget.tooltip != null) {
      surface = Tooltip(message: widget.tooltip!, child: surface);
    }

    if (widget.semanticLabel != null) {
      surface = Semantics(
        button: widget.onTap != null,
        label: widget.semanticLabel,
        child: surface,
      );
    }

    return RepaintBoundary(child: surface);
  }
}

class _NativeGlassSurfaceAdapter extends GlassSurfaceAdapter {
  const _NativeGlassSurfaceAdapter();

  static List<double> _saturationMatrix(double sat) {
    final double inv = 1.0 - sat;
    const double r = 0.2126;
    const double g = 0.7152;
    const double b = 0.0722;
    final double sr = inv * r;
    final double sg = inv * g;
    final double sb = inv * b;
    return <double>[
      sr + sat, sg, sb, 0, 0,
      sr, sg + sat, sb, 0, 0,
      sr, sg, sb + sat, 0, 0,
      0, 0, 0, 1, 0,
    ];
  }

  ImageFilter? _buildImageFilter(GlassSurfaceRenderConfig config) {
    if (config.preferFallback || config.tier == GlassSurfaceTier.simulated) {
      return null;
    }

    if (config.tier == GlassSurfaceTier.standard) {
      return ImageFilter.blur(
        sigmaX: DashboardV2Tokens.blurStandard,
        sigmaY: DashboardV2Tokens.blurStandard,
        tileMode: TileMode.clamp,
      );
    }

    final double sigma = config.variant == GlassSurfaceVariant.bar
        ? DashboardV2Tokens.blurBar
        : DashboardV2Tokens.blurDefault;
    final double saturation = config.variant == GlassSurfaceVariant.bar
        ? DashboardV2Tokens.saturationBar
        : DashboardV2Tokens.saturationDefault;

    return ImageFilter.compose(
      outer: ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.clamp,
      ),
      inner: ColorFilter.matrix(_saturationMatrix(saturation)),
    );
  }

  Decoration _buildFillDecoration(GlassSurfaceRenderConfig config) {
    if (config.variant == GlassSurfaceVariant.tinted) {
      if (config.preferFallback) {
        return BoxDecoration(
          borderRadius: config.borderRadius,
          color: Color.fromRGBO(
            0,
            97,
            92,
            config.highContrast ? 1.0 : 0.95,
          ),
        );
      }
      return BoxDecoration(
        borderRadius: config.borderRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            DashboardV2Tokens.tintedGradientStart,
            DashboardV2Tokens.tintedGradientEnd,
          ],
        ),
      );
    }

    if (config.preferFallback) {
      return BoxDecoration(
        borderRadius: config.borderRadius,
        color: config.isDark
            ? (config.highContrast
                ? LiquidGlassTokens.surfaceSolidDark
                : DashboardV2Tokens.fallbackDark)
            : (config.highContrast
                ? Colors.white
                : DashboardV2Tokens.fallbackWhite),
      );
    }

    if (config.isDark) {
      final bool isSim = config.tier == GlassSurfaceTier.simulated;
      return BoxDecoration(
        borderRadius: config.borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.55, 1.0],
          colors: [
            const Color(0xFF1A2538).withValues(alpha: isSim ? 0.84 : 0.68),
            const Color(0xFF121B2B).withValues(alpha: isSim ? 0.72 : 0.50),
            const Color(0xFF182235).withValues(alpha: isSim ? 0.80 : 0.62),
          ],
        ),
      );
    }

    final bool isSimulated = config.tier == GlassSurfaceTier.simulated;
    return BoxDecoration(
      borderRadius: config.borderRadius,
      color: isSimulated
          ? Colors.white.withValues(alpha: 0.42)
          : null,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.55, 1.0],
        colors: [
          Colors.white.withValues(alpha: isSimulated ? 0.66 : 0.46),
          Colors.white.withValues(alpha: isSimulated ? 0.40 : 0.20),
          Colors.white.withValues(alpha: isSimulated ? 0.56 : 0.34),
        ],
      ),
    );
  }

  Decoration? _buildSpecularGleam(GlassSurfaceRenderConfig config) {
    if (config.preferFallback) return null;

    if (config.variant == GlassSurfaceVariant.tinted) {
      return BoxDecoration(
        borderRadius: config.borderRadius,
        gradient: RadialGradient(
          center: Alignment.topLeft,
          radius: 1.15,
          stops: const [0.0, 0.55],
          colors: [
            Colors.white.withValues(alpha: 0.24),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      );
    }

    if (config.isDark) {
      return BoxDecoration(
        borderRadius: config.borderRadius,
        gradient: RadialGradient(
          center: Alignment.topLeft,
          radius: 1.15,
          stops: const [0.0, 0.55],
          colors: [
            Colors.white.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.0),
          ],
        ),
      );
    }

    return BoxDecoration(
      borderRadius: config.borderRadius,
      gradient: RadialGradient(
        center: Alignment.topLeft,
        radius: 1.15,
        stops: const [0.0, 0.55],
        colors: [
          Colors.white.withValues(alpha: 0.62),
          Colors.white.withValues(alpha: 0.0),
        ],
      ),
    );
  }

  @override
  Widget buildSurface(BuildContext context, GlassSurfaceRenderConfig config) {
    final ImageFilter? filter = _buildImageFilter(config);
    final Decoration fillDecoration = _buildFillDecoration(config);
    final Decoration? gleamDecoration = _buildSpecularGleam(config);

    final bool isTinted = config.variant == GlassSurfaceVariant.tinted;

    final Color outerBorderColor;
    final double outerBorderWidth;
    if (config.highContrast) {
      outerBorderWidth = 1.5;
      outerBorderColor = isTinted
          ? Colors.white
          : (config.isDark ? Colors.white : DashboardV2Tokens.textPrimary);
    } else if (config.borderColor != null) {
      outerBorderWidth = 1.0;
      outerBorderColor = config.borderColor!;
    } else if (isTinted) {
      outerBorderWidth = 1.0;
      outerBorderColor = Colors.white.withValues(alpha: 0.55);
    } else if (config.isDark) {
      outerBorderWidth = 1.0;
      outerBorderColor = Colors.white.withValues(alpha: 0.22);
    } else {
      outerBorderWidth = 1.0;
      outerBorderColor = Colors.white.withValues(alpha: 0.72);
    }

    final Color topHighlightColor = config.preferFallback
        ? Colors.transparent
        : (isTinted
            ? Colors.white.withValues(alpha: 0.36)
            : (config.isDark
                ? Colors.white.withValues(alpha: 0.28)
                : Colors.white.withValues(alpha: 0.95)));

    final Color bottomHighlightColor = config.preferFallback
        ? Colors.transparent
        : (isTinted
            ? Colors.white.withValues(alpha: 0.14)
            : (config.isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.40)));

    Widget contentBox = DecoratedBox(
      decoration: fillDecoration,
      child: DecoratedBox(
        decoration: gleamDecoration ?? const BoxDecoration(),
        child: config.child,
      ),
    );

    if (filter != null) {
      contentBox = BackdropFilter(
        filter: filter,
        child: contentBox,
      );
    }

    return Container(
      width: config.width,
      height: config.height,
      constraints: config.constraints,
      decoration: BoxDecoration(
        borderRadius: config.borderRadius,
        boxShadow: config.shadows,
      ),
      child: ClipRRect(
        borderRadius: config.borderRadius,
        clipBehavior: config.clipBehavior,
        child: CustomPaint(
          foregroundPainter: _GlassEdgePainter(
            borderRadius: config.borderRadius,
            outerBorderColor: outerBorderColor,
            outerBorderWidth: outerBorderWidth,
            topHighlightColor: topHighlightColor,
            bottomHighlightColor: bottomHighlightColor,
          ),
          child: contentBox,
        ),
      ),
    );
  }
}

class _GlassEdgePainter extends CustomPainter {
  const _GlassEdgePainter({
    required this.borderRadius,
    required this.outerBorderColor,
    required this.outerBorderWidth,
    required this.topHighlightColor,
    required this.bottomHighlightColor,
  });

  final BorderRadius borderRadius;
  final Color outerBorderColor;
  final double outerBorderWidth;
  final Color topHighlightColor;
  final Color bottomHighlightColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    // 1. Top inner specular highlight 1.5px
    if (topHighlightColor.a > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.45));
      final topRect = rect.deflate(outerBorderWidth + 0.75);
      final topPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.25, 1.0],
          colors: [
            topHighlightColor,
            topHighlightColor.withValues(alpha: topHighlightColor.a * 0.35),
            topHighlightColor.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawRRect(borderRadius.toRRect(topRect), topPaint);
      canvas.restore();
    }

    // 2. Bottom inner rim highlight 1.0px
    if (bottomHighlightColor.a > 0) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 0.45),
      );
      final bottomRect = rect.deflate(outerBorderWidth + 0.5);
      final bottomPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          stops: const [0.0, 0.22, 1.0],
          colors: [
            bottomHighlightColor,
            bottomHighlightColor.withValues(alpha: bottomHighlightColor.a * 0.3),
            bottomHighlightColor.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawRRect(borderRadius.toRRect(bottomRect), bottomPaint);
      canvas.restore();
    }

    // 3. Outer 1px specular border
    if (outerBorderWidth > 0 && outerBorderColor.a > 0) {
      final outerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerBorderWidth
        ..color = outerBorderColor;
      canvas.drawRRect(
        borderRadius.toRRect(rect).deflate(outerBorderWidth / 2),
        outerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlassEdgePainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.outerBorderColor != outerBorderColor ||
        oldDelegate.outerBorderWidth != outerBorderWidth ||
        oldDelegate.topHighlightColor != topHighlightColor ||
        oldDelegate.bottomHighlightColor != bottomHighlightColor;
  }
}
