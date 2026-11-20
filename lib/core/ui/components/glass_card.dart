import 'package:flutter/material.dart';
import '../glass/liquid_glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Kartu bergaya Liquid Glass dengan permukaan frosted glass adaptif,
/// 1px specular border gradient, dan interaksi sentuh spring halus.
class GlassCard extends StatefulWidget {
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
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = widget.borderRadius ?? LiquidGlassTokens.borderRadiusLg;

    Widget cardContent = Padding(
      padding: widget.padding,
      child: widget.child,
    );

    if (widget.onTap != null) {
      cardContent = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: effectiveRadius,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: () {
            LiquidHaptics.tap();
            widget.onTap!();
          },
          child: cardContent,
        ),
      );
    }

    Widget surface = LiquidGlassSurface(
      width: widget.width,
      height: widget.height,
      quality: widget.quality,
      elevation: widget.elevation,
      borderRadius: effectiveRadius,
      tint: widget.tint,
      borderColor: widget.borderColor,
      padding: EdgeInsets.zero,
      child: cardContent,
    );

    if (widget.onTap != null) {
      surface = AnimatedScale(
        duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
        curve: LiquidGlassTokens.springCurve,
        scale: _isPressed ? 0.985 : 1.0,
        child: surface,
      );
    }

    return Padding(
      padding: widget.margin ?? EdgeInsets.zero,
      child: surface,
    );
  }
}
