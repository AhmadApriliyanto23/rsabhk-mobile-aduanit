import 'package:flutter/material.dart';
import '../glass/liquid_glass_surface.dart';
import '../motion/liquid_motion.dart';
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

/// Floating Pill Bottom Navigation Bar dengan refraksi Liquid Glass dan
/// indikator tab morphing berbasis spring animation (iOS 26 Style).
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

    // Animasi muncul / sembunyi saat scroll
    return AnimatedSlide(
      duration: LiquidMotion.duration(context, LiquidGlassTokens.durationSpring),
      curve: LiquidGlassTokens.springCurve,
      offset: visible ? Offset.zero : const Offset(0, 1.8),
      child: AnimatedOpacity(
        duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
        opacity: visible ? 1.0 : 0.0,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: LiquidGlassTokens.space20,
              vertical: LiquidGlassTokens.space12,
            ),
            child: LiquidGlassSurface(
              quality: GlassQuality.premium,
              borderRadius: LiquidGlassTokens.borderRadiusPill,
              elevation: 4.0,
              padding: const EdgeInsets.all(LiquidGlassTokens.space4),
              child: SizedBox(
                height: 60,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / items.length;
                    final activeIndex = currentIndex.clamp(0, items.length - 1);

                    return Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        // Spring Morphing Active Pill Indicator
                        AnimatedPositioned(
                          duration: LiquidMotion.duration(
                            context,
                            LiquidGlassTokens.durationSpring,
                          ),
                          curve: LiquidGlassTokens.springBounceCurve,
                          left: itemWidth * activeIndex,
                          width: itemWidth,
                          top: 2,
                          bottom: 2,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              borderRadius: LiquidGlassTokens.borderRadiusPill,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        LiquidGlassTokens.primaryBlueDark
                                            .withValues(alpha: 0.35),
                                        LiquidGlassTokens.auroraIndigo
                                            .withValues(alpha: 0.25),
                                      ]
                                    : [
                                        LiquidGlassTokens.primaryBlue
                                            .withValues(alpha: 0.18),
                                        LiquidGlassTokens.auroraCyan
                                            .withValues(alpha: 0.12),
                                      ],
                              ),
                              border: Border.all(
                                color: (isDark
                                        ? LiquidGlassTokens.primaryBlueDark
                                        : LiquidGlassTokens.primaryBlue)
                                    .withValues(alpha: 0.4),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: LiquidGlassTokens.primaryBlue
                                      .withValues(alpha: isDark ? 0.3 : 0.15),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Navigation Items Row
                        Row(
                          children: List.generate(items.length, (index) {
                            final item = items[index];
                            final isSelected = index == activeIndex;

                            final activeColor =
                                LiquidGlassTokens.primaryAccent(context);
                            final inactiveColor =
                                LiquidGlassTokens.textSecondary(context);
                            final semanticLabel = item.badge != null
                                ? '${item.label}, ${item.badge} notifikasi'
                                : item.label;

                            return Expanded(
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: semanticLabel,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius:
                                        LiquidGlassTokens.borderRadiusPill,
                                    onTap: () {
                                      if (!isSelected) {
                                        LiquidHaptics.selection();
                                        onTap(index);
                                      }
                                    },
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Icon dengan spring scale & badge bila ada
                                          Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              AnimatedScale(
                                                scale: isSelected ? 1.08 : 1.0,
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
                                                  size: 22,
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
                                          const SizedBox(height: 3),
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
                                                  : FontWeight.w500,
                                              color: isSelected
                                                  ? activeColor
                                                  : inactiveColor,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ],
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
        ),
      ),
    );
  }
}
