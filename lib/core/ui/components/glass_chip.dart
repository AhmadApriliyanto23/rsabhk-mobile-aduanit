import 'package:flutter/material.dart';
import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Chip filter & opsi dengan styling Liquid Glass dan transisi spring halus.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.selectedColor,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = selectedColor ??
        (isDark
            ? LiquidGlassTokens.primaryBlueDark
            : LiquidGlassTokens.primaryBlue);

    return AnimatedContainer(
      duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
      curve: LiquidGlassTokens.springCurve,
      decoration: BoxDecoration(
        color: selected
            ? primary.withValues(alpha: isDark ? 0.3 : 0.15)
            : (isDark
                ? const Color(0xFF131A29).withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.7)),
        borderRadius: LiquidGlassTokens.borderRadiusPill,
        border: Border.all(
          color: selected
              ? primary.withValues(alpha: 0.6)
              : (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: isDark ? 0.12 : 0.08),
          width: 1.0,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: primary.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LiquidGlassTokens.borderRadiusPill,
          onTap: () {
            LiquidHaptics.selection();
            onSelected(!selected);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected
                        ? primary
                        : (isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B)),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: selected
                        ? primary
                        : (isDark ? Colors.white : const Color(0xFF0F172A)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
