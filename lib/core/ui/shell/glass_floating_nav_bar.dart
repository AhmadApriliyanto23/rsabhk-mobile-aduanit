import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../glass/glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Item data model untuk [GlassFloatingNavBar]
class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final String? badge;
}

/// Floating Pill Bottom Navigation Bar (Dashboard v2 Liquid Glass).
/// Memakai [GlassSurface] varian `bar` (blur 30, saturasi 2.0) dan kapsul aktif putih
/// dengan animasi spring halus + haptic feedback.
class GlassFloatingNavBar extends StatelessWidget {
  const GlassFloatingNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.visible = true,
  });

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return AnimatedSlide(
      duration: LiquidMotion.duration(context, LiquidGlassTokens.durationSpring),
      curve: LiquidGlassTokens.springCurve,
      offset: visible ? Offset.zero : const Offset(0, 1.8),
      child: AnimatedOpacity(
        duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
        opacity: visible ? 1.0 : 0.0,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 26 + bottomSafe),
          child: GlassSurface(
            variant: GlassSurfaceVariant.bar,
            tier: GlassSurfaceTier.premium,
            height: 72,
            borderRadius: BorderRadius.circular(36),
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / items.length;
                final activeIndex = currentIndex.clamp(0, items.length - 1);

                return Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Kapsul tab aktif dengan animasi spring (200-300 ms)
                    AnimatedPositioned(
                      duration: LiquidMotion.duration(
                        context,
                        const Duration(milliseconds: 240),
                      ),
                      curve: LiquidGlassTokens.springBounceCurve,
                      left: itemWidth * activeIndex,
                      width: itemWidth,
                      top: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isDark
                                ? [
                                    Colors.white.withValues(alpha: 0.20),
                                    Colors.white.withValues(alpha: 0.10),
                                  ]
                                : [
                                    Colors.white.withValues(alpha: 0.96),
                                    Colors.white.withValues(alpha: 0.62),
                                  ],
                          ),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.30)
                                : Colors.white,
                            width: 1.0,
                          ),
                          boxShadow: const [DashboardV2Tokens.navActiveShadow],
                        ),
                      ),
                    ),

                    // Baris 4 tab selebar sama
                    Row(
                      children: List.generate(items.length, (index) {
                        final item = items[index];
                        final isSelected = index == activeIndex;
                        final activeColor =
                            DashboardV2Tokens.primaryIcon(context);
                        final inactiveColor =
                            DashboardV2Tokens.subtitleText(context);
                        final semanticLabel = item.badge != null
                            ? '${item.label}, ${item.badge} notifikasi'
                            : item.label;

                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: isSelected,
                            label: semanticLabel,
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(28),
                                onTap: () {
                                  if (!isSelected) {
                                    HapticFeedback.selectionClick();
                                    onTap(index);
                                  }
                                },
                                child: SizedBox.expand(
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              AnimatedScale(
                                                scale: isSelected ? 1.06 : 1.0,
                                                duration: LiquidMotion.duration(
                                                  context,
                                                  LiquidGlassTokens.durationFast,
                                                ),
                                                curve: LiquidGlassTokens
                                                    .springBounceCurve,
                                                child: Icon(
                                                  isSelected
                                                      ? (item.selectedIcon ??
                                                          item.icon)
                                                      : item.icon,
                                                  size: 21,
                                                  color: isSelected
                                                      ? activeColor
                                                      : inactiveColor,
                                                ),
                                              ),
                                              if (item.badge != null)
                                                Positioned(
                                                  top: -4,
                                                  right: -8,
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 5,
                                                      vertical: 1.5,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: LiquidGlassTokens
                                                          .accentRed,
                                                      borderRadius:
                                                          LiquidGlassTokens
                                                              .borderRadiusPill,
                                                    ),
                                                    child: Text(
                                                      item.badge!,
                                                      textScaler: MediaQuery
                                                              .textScalerOf(
                                                                  context)
                                                          .clamp(
                                                        maxScaleFactor: 1.2,
                                                      ),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textScaler:
                                                MediaQuery.textScalerOf(context)
                                                    .clamp(maxScaleFactor: 1.3),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              color: isSelected
                                                  ? activeColor
                                                  : inactiveColor,
                                              letterSpacing: -0.1,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
