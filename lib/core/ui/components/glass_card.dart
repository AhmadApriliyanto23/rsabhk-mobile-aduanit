import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../glass/liquid_glass_surface.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Kartu bergaya Liquid Glass dengan permukaan frosted glass adaptif,
/// 1px specular border gradient, dan interaksi sentuh halus.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
    this.padding = const EdgeInsets.all(LiquidGlassTokens.space16),
    this.margin,
    this.quality = GlassQuality.standard,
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
  final double elevation;
  final Color? tint;
  final Color? borderColor;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? LiquidGlassTokens.borderRadiusLg;

    Widget cardContent = Padding(
      padding: padding,
      child: child,
    );

    if (onTap != null) {
      cardContent = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: effectiveRadius,
          onTap: () {
            HapticFeedback.lightImpact();
            onTap!();
          },
          child: cardContent,
        ),
      );
    }

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: LiquidGlassSurface(
        width: width,
        height: height,
        quality: quality,
        elevation: elevation,
        borderRadius: effectiveRadius,
        tint: tint,
        borderColor: borderColor,
        padding: EdgeInsets.zero,
        child: cardContent,
      ),
    );
  }
}
