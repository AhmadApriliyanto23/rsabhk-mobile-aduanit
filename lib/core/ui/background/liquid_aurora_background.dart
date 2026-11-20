import 'package:flutter/material.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Canvas latar belakang Aurora Mesh Gradient yang lembut.
/// Memberikan kedalaman warna agar refraksi blur pada Liquid Glass terlihat hidup,
/// namun tetap menjaga kontras teks konten WCAG AAA.
class LiquidAuroraBackground extends StatelessWidget {
  const LiquidAuroraBackground({
    super.key,
    required this.child,
    this.showAurora = true,
  });

  final Widget child;
  final bool showAurora;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;

    final baseColor = isDark
        ? LiquidGlassTokens.backgroundDark
        : LiquidGlassTokens.backgroundLight;

    if (!showAurora || highContrast) {
      return Container(
        color: baseColor,
        child: child,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: baseColor,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ambient Aurora Orbs diisolasi dalam RepaintBoundary agar scroll konten
          // tidak memicu repaint ulang radial gradient besar, dan dikecualikan dari semantics.
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: IgnorePointer(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        top: -120,
                        left: -80,
                        width: 360,
                        height: 360,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                (isDark
                                        ? LiquidGlassTokens.auroraIndigo
                                        : LiquidGlassTokens.auroraCyan)
                                    .withValues(alpha: isDark ? 0.18 : 0.12),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 220,
                        right: -100,
                        width: 380,
                        height: 380,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                (isDark
                                        ? LiquidGlassTokens.auroraPurple
                                        : LiquidGlassTokens.auroraBlue)
                                    .withValues(alpha: isDark ? 0.16 : 0.08),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -80,
                        left: 20,
                        width: 320,
                        height: 320,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                (isDark
                                        ? LiquidGlassTokens.primaryBlueDark
                                        : LiquidGlassTokens.accentGreen)
                                    .withValues(alpha: isDark ? 0.14 : 0.07),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Content
          child,
        ],
      ),
    );
  }
}
