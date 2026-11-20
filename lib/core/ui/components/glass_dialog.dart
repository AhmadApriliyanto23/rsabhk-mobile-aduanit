import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import '../glass/liquid_glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Dialog Liquid Glass modern dengan backdrop blur, 1px highlight,
/// dan tampilan bersih khas iOS 26.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.icon,
  });

  final Widget title;
  final Widget content;
  final List<Widget>? actions;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: LiquidGlassSurface(
        quality: GlassQuality.premium,
        borderRadius: LiquidGlassTokens.borderRadiusXl,
        elevation: 6.0,
        padding: const EdgeInsets.all(LiquidGlassTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Center(child: icon!),
              const SizedBox(height: LiquidGlassTokens.space16),
            ],
            DefaultTextStyle(
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : const Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
              child: title,
            ),
            const SizedBox(height: LiquidGlassTokens.space12),
            DefaultTextStyle(
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF475569),
                height: 1.4,
              ),
              child: content,
            ),
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: LiquidGlassTokens.space24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Helper untuk menampilkan [GlassDialog] dengan animasi FadeScale
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required Widget title,
  required Widget content,
  List<Widget>? actions,
  Widget? icon,
}) {
  return showModal<T>(
    context: context,
    configuration: FadeScaleTransitionConfiguration(
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: LiquidMotion.duration(
        context,
        const Duration(milliseconds: 260),
      ),
      reverseTransitionDuration: LiquidMotion.duration(
        context,
        const Duration(milliseconds: 180),
      ),
    ),
    builder: (ctx) => GlassDialog(
      title: title,
      content: content,
      actions: actions,
      icon: icon,
    ),
  );
}
