import 'package:flutter/material.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Chip filter & opsi (atau status badge jika [onSelected] == null) dengan
/// styling Liquid Glass v2, kontras WCAG AA, dan target sentuh >= 48dp saat interaktif.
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
    final primary = selectedColor ?? DashboardV2Tokens.primaryIcon(context);

    final pill = AnimatedContainer(
      duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
      curve: LiquidGlassTokens.springCurve,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? primary.withValues(alpha: isDark ? 0.24 : 0.14) : null,
        gradient: selected
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        Colors.white.withValues(alpha: 0.14),
                        Colors.white.withValues(alpha: 0.06),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.92),
                        Colors.white.withValues(alpha: 0.62),
                      ],
              ),
        borderRadius: LiquidGlassTokens.borderRadiusPill,
        border: Border.all(
          color: selected
              ? primary.withValues(alpha: 0.65)
              : (isDark
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white),
          width: 1.0,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: primary.withValues(alpha: 0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color.fromRGBO(30, 70, 150, 0.08),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 16,
              color: selected ? primary : DashboardV2Tokens.subtitleText(context),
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
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                color: selected ? primary : DashboardV2Tokens.primaryText(context),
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
      child: LiquidTapScale(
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
      ),
    );
  }
}
