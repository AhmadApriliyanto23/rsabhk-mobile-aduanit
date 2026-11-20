import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import '../glass/glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';

/// Dialog Liquid Glass (v2) dengan [GlassSurface] premium, highlight specular,
/// dan tampilan bersih selaras dengan Dashboard v2.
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
      child: GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.premium,
        borderRadius: BorderRadius.circular(28),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Center(child: icon!),
              const SizedBox(height: 16),
            ],
            DefaultTextStyle(
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: DashboardV2Tokens.primaryText(context),
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
              child: title,
            ),
            const SizedBox(height: 12),
            DefaultTextStyle(
              style: TextStyle(
                fontSize: 14,
                color: DashboardV2Tokens.subtitleText(context),
                height: 1.4,
              ),
              child: content,
            ),
            if (actions != null && actions!.isNotEmpty) ...[
              const SizedBox(height: 24),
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
