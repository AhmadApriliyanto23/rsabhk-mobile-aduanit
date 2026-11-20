import 'package:flutter/material.dart';
import '../tokens/dashboard_v2_tokens.dart';

/// Latar belakang Aurora statis untuk Dashboard v2 (Liquid Glass).
/// Dibungkus [RepaintBoundary] dan [ExcludeSemantics] tanpa animasi agar tetap 60 fps
/// di perangkat low-end.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    this.showOrbs = true,
  });

  final Widget child;
  final bool showOrbs;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;

    final baseColors = isDark
        ? DashboardV2Tokens.auroraBaseDark
        : DashboardV2Tokens.auroraBaseLight;

    if (!showOrbs || highContrast) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: baseColors,
          ),
        ),
        child: child,
      );
    }

    final size = MediaQuery.sizeOf(context);
    final double sx = size.width / DashboardV2Tokens.referenceCanvas.width;
    final double sy = size.height / DashboardV2Tokens.referenceCanvas.height;
    final double sd = (sx + sy) / 2.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: baseColors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final orb in DashboardV2Tokens.auroraOrbs)
                        Positioned(
                          left: orb.left * sx,
                          top: orb.top * sy,
                          width: orb.diameter * sd,
                          height: orb.diameter * sd,
                          child: _AuroraOrb(
                            color: isDark
                                ? orb.color.withValues(alpha: orb.color.a * 0.38)
                                : orb.color,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AuroraOrb extends StatelessWidget {
  const _AuroraOrb({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 0.5,
          stops: const [0.0, 0.68],
          colors: [
            color,
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}
