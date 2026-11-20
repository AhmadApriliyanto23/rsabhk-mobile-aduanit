import 'package:flutter/material.dart';
import '../glass/glass_surface.dart';
import '../glass/liquid_glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Kartu bergaya Liquid Glass v2 berbasis [GlassSurface],
/// menjaga anggaran BackdropFilter per layar (tier simulated untuk fallback/list).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
    this.padding = const EdgeInsets.all(LiquidGlassTokens.space16),
    this.margin,
    this.quality = GlassQuality.standard,
    this.variant = GlassSurfaceVariant.frosted,
    this.elevation = 1.5,
    this.tint,
    this.borderColor,
    this.width,
    this.height,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final GlassQuality quality;
  final GlassSurfaceVariant variant;
  final double elevation;
  final Color? tint;
  final Color? borderColor;
  final double? width;
  final double? height;

  GlassSurfaceTier _mapTier(GlassQuality quality) => switch (quality) {
        GlassQuality.premium => GlassSurfaceTier.premium,
        GlassQuality.standard => GlassSurfaceTier.standard,
        GlassQuality.fallback => GlassSurfaceTier.simulated,
      };

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = widgetRadius(borderRadius);

    return GlassSurface(
      variant: variant,
      tier: _mapTier(quality),
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      borderRadius: effectiveRadius,
      borderColor: borderColor,
      shadows: elevation > 0
          ? const [DashboardV2Tokens.glassShadow]
          : const [],
      onTap: onTap == null
          ? null
          : () {
              LiquidHaptics.tap();
              onTap!();
            },
      child: tint != null
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: tint,
                borderRadius: effectiveRadius,
              ),
              child: child,
            )
          : child,
    );
  }

  static BorderRadius widgetRadius(BorderRadius? custom) =>
      custom ?? const BorderRadius.all(Radius.circular(24));
}
