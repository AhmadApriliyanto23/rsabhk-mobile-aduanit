import 'package:flutter/material.dart';
import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';

enum GlassButtonVariant {
  primary,
  secondary,
  glass,
  destructive,
  ghost,
}

/// Tombol Liquid Glass dengan efek spring feedback saat ditekan,
/// target tap minimal 48dp (WCAG AA), dan indikator loading terintegrasi.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.variant = GlassButtonVariant.primary,
    this.isLoading = false,
    this.width,
    this.height = 48.0, // Minimal 48dp untuk aksesibilitas WCAG
    this.borderRadius,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final GlassButtonVariant variant;
  final bool isLoading;
  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveRadius = widget.borderRadius ?? LiquidGlassTokens.borderRadiusMd;
    final bool isInteractive = !widget.isLoading && widget.onPressed != null;

    // Menentukan warna tombol berdasarkan varian (memenuhi WCAG AA >= 4.5:1)
    final (Color bg, Color fg, Border? border) = switch (widget.variant) {
      GlassButtonVariant.primary => (
          isDark
              ? LiquidGlassTokens.primaryButtonDark
              : LiquidGlassTokens.primaryBlue,
          Colors.white,
          Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.25 : 0.4),
            width: 1,
          ),
        ),
      GlassButtonVariant.secondary => (
          isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          isDark
              ? LiquidGlassTokens.textPrimaryDark
              : LiquidGlassTokens.textPrimaryLight,
          Border.all(
            color: (isDark ? Colors.white : Colors.black)
                .withValues(alpha: 0.12),
            width: 1,
          ),
        ),
      GlassButtonVariant.glass => (
          isDark
              ? LiquidGlassTokens.glassFillDark
              : LiquidGlassTokens.fallbackFillLight,
          isDark
              ? LiquidGlassTokens.primaryBlueDark
              : LiquidGlassTokens.primaryBlue,
          Border.all(
            color: (isDark ? Colors.white : Colors.black)
                .withValues(alpha: isDark ? 0.22 : 0.16),
            width: 1,
          ),
        ),
      GlassButtonVariant.destructive => (
          LiquidGlassTokens.accentRed,
          Colors.white,
          Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      GlassButtonVariant.ghost => (
          Colors.transparent,
          isDark
              ? LiquidGlassTokens.primaryBlueDark
              : LiquidGlassTokens.primaryBlue,
          null,
        ),
    };

    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          const SizedBox(width: 10),
        ] else if (widget.icon != null) ...[
          Icon(widget.icon, size: 18, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );

    final double minH = widget.height < 48.0 ? 48.0 : widget.height;

    return Semantics(
      button: true,
      enabled: isInteractive,
      label: widget.label,
      child: AnimatedScale(
        duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
        curve: _isPressed
            ? LiquidGlassTokens.springCurve
            : LiquidGlassTokens.springBounceCurve,
        scale: _isPressed && isInteractive ? 0.965 : 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.width ?? 48.0,
            minHeight: minH,
          ),
          child: Container(
            width: widget.width,
            height: minH,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: effectiveRadius,
              boxShadow: widget.variant == GlassButtonVariant.primary
                  ? [
                      BoxShadow(
                        color: LiquidGlassTokens.primaryBlue
                            .withValues(alpha: isDark ? 0.35 : 0.25),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: effectiveRadius,
                border: border,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: effectiveRadius,
                  onTapDown: isInteractive
                      ? (_) => setState(() => _isPressed = true)
                      : null,
                  onTapUp: isInteractive
                      ? (_) => setState(() => _isPressed = false)
                      : null,
                  onTapCancel: isInteractive
                      ? () => setState(() => _isPressed = false)
                      : null,
                  onTap: !isInteractive
                      ? null
                      : () {
                          LiquidHaptics.tap();
                          widget.onPressed!();
                        },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
