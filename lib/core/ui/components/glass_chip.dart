import 'package:flutter/material.dart';
import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Chip filter & opsi (atau status badge jika [onSelected] == null) dengan
/// styling Liquid Glass, kontras WCAG AA, dan target sentuh >= 48dp saat interaktif.
class GlassChip extends StatelessWidget {
  const GlassChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
    this.icon,
    this.selectedColor,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = selectedColor ?? LiquidGlassTokens.primaryAccent(context);

    final pill = AnimatedContainer(
      duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
      curve: LiquidGlassTokens.springCurve,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected
            ? primary.withValues(alpha: isDark ? 0.24 : 0.14)
            : (isDark
                ? LiquidGlassTokens.surfaceSolidDark.withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.85)),
        borderRadius: LiquidGlassTokens.borderRadiusPill,
        border: Border.all(
          color: selected
              ? primary.withValues(alpha: 0.65)
              : (isDark ? Colors.white : Colors.black)
                  .withValues(alpha: isDark ? 0.16 : 0.12),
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 16,
              color: selected ? primary : LiquidGlassTokens.textSecondary(context),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? primary : LiquidGlassTokens.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );

    if (onSelected == null) {
      return Semantics(
        label: label,
        child: pill,
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: LiquidGlassTokens.borderRadiusPill,
          onTap: () {
            LiquidHaptics.selection();
            onSelected!(!selected);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1.0,
              child: pill,
            ),
          ),
        ),
      ),
    );
  }
}
