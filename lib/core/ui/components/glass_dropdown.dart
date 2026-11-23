import 'package:flutter/material.dart';

import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Helper terpusat untuk dekorasi dropdown bergaya Liquid Glass v2
/// agar 100% selaras dengan [GlassTextFormField] (fill frosted, border 1px
/// specular, radius 16, tipografi IBM Plex Sans, dan dukungan High Contrast).
class GlassDropdownStyle {
  GlassDropdownStyle._();

  static const BorderRadius radius = BorderRadius.all(Radius.circular(16));

  static Color fillColor(BuildContext context, {bool isActive = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;

    if (highContrast) {
      return isDark
          ? LiquidGlassTokens.surfaceSolidDark
          : LiquidGlassTokens.surfaceSolidLight;
    }

    if (isActive) {
      return DashboardV2Tokens.primaryIcon(context)
          .withValues(alpha: isDark ? 0.16 : 0.08);
    }

    return isDark
        ? const Color(0xFF131A29).withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.86);
  }

  static Color menuBackgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    if (highContrast) {
      return isDark
          ? LiquidGlassTokens.surfaceSolidDark
          : LiquidGlassTokens.surfaceSolidLight;
    }
    return isDark ? const Color(0xF5151E30) : const Color(0xFAFFFFFF);
  }

  static Color borderColor(BuildContext context, {bool isActive = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;

    if (highContrast) {
      return isDark ? Colors.white : DashboardV2Tokens.textPrimary;
    }
    if (isActive) {
      return DashboardV2Tokens.primaryIcon(context).withValues(alpha: 0.55);
    }
    return isDark
        ? Colors.white.withValues(alpha: 0.22)
        : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14);
  }

  static TextStyle valueTextStyle(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium;
    return (base ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.1,
      color: DashboardV2Tokens.primaryText(context),
    );
  }

  static TextStyle hintTextStyle(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium;
    return (base ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: DashboardV2Tokens.chevronColor(context),
    );
  }

  static InputDecoration decoration(
    BuildContext context, {
    IconData? prefixIcon,
    String? hintText,
    bool isActive = false,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final accent = DashboardV2Tokens.primaryIcon(context);

    final baseBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: borderColor(context, isActive: isActive),
        width: highContrast ? 1.5 : (isActive ? 1.3 : 1.0),
      ),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(
        color: accent,
        width: highContrast ? 2.0 : 1.6,
      ),
    );

    return InputDecoration(
      hintText: hintText,
      hintStyle: hintTextStyle(context),
      isDense: true,
      filled: true,
      fillColor: fillColor(context, isActive: isActive),
      contentPadding: contentPadding ??
          EdgeInsets.fromLTRB(prefixIcon != null ? 10 : 14, 12, 10, 12),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: accent)
          : null,
      prefixIconConstraints: prefixIcon != null
          ? const BoxConstraints(minWidth: 38, minHeight: 38)
          : null,
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: focusedBorder,
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: LiquidGlassTokens.accentRed,
          width: highContrast ? 1.5 : 1.0,
        ),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: LiquidGlassTokens.accentRed,
          width: 1.6,
        ),
      ),
    );
  }
}

/// Dropdown form field Liquid Glass v2 dengan animasi [LiquidFocusGlow] +
/// [LiquidTapScale], feedback haptic, dan tipografi IBM Plex Sans.
class GlassDropdownField<T> extends StatelessWidget {
  const GlassDropdownField({
    super.key,
    this.fieldKey,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hintText,
    this.prefixIcon,
    this.isActive = false,
    this.itemBuilder,
    this.itemLabel,
    this.menuMaxHeight = 320,
  });

  final Key? fieldKey;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String? hintText;
  final IconData? prefixIcon;
  final bool isActive;
  final Widget Function(BuildContext context, T item)? itemBuilder;
  final String Function(T item)? itemLabel;
  final double menuMaxHeight;

  @override
  Widget build(BuildContext context) {
    final textStyle = GlassDropdownStyle.valueTextStyle(context);
    final hintStyle = GlassDropdownStyle.hintTextStyle(context);

    return LiquidTapScale(
      pressedScale: 0.985,
      child: LiquidFocusGlow(
        borderRadius: GlassDropdownStyle.radius,
        child: DropdownButtonFormField<T>(
          key: fieldKey,
          initialValue: value,
          isExpanded: true,
          menuMaxHeight: menuMaxHeight,
          elevation: 6,
          dropdownColor: GlassDropdownStyle.menuBackgroundColor(context),
          borderRadius: GlassDropdownStyle.radius,
          style: textStyle,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 20,
            color: isActive
                ? DashboardV2Tokens.primaryIcon(context)
                : DashboardV2Tokens.chevronColor(context),
          ),
          hint: hintText != null
              ? Text(
                  hintText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: hintStyle,
                )
              : null,
          decoration: GlassDropdownStyle.decoration(
            context,
            prefixIcon: prefixIcon,
            isActive: isActive,
          ),
          items: items.map((item) {
            return DropdownMenuItem<T>(
              value: item,
              child: itemBuilder != null
                  ? itemBuilder!(context, item)
                  : Text(
                      itemLabel?.call(item) ?? item.toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle,
                    ),
            );
          }).toList(),
          onChanged: (selected) {
            LiquidHaptics.selection();
            onChanged(selected);
          },
        ),
      ),
    );
  }
}

/// Trigger bergaya identik dengan [GlassDropdownField] untuk pilihan yang
/// membuka modal searchable sheet (mis. puluhan Unit Kerja RSAB).
class GlassDropdownTrigger extends StatelessWidget {
  const GlassDropdownTrigger({
    super.key,
    required this.label,
    required this.onTap,
    this.prefixIcon,
    this.isActive = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? prefixIcon;
  final bool isActive;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final duration = LiquidMotion.duration(
      context,
      LiquidGlassTokens.durationFast,
    );

    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: LiquidTapScale(
        pressedScale: 0.985,
        child: Material(
          color: Colors.transparent,
          borderRadius: GlassDropdownStyle.radius,
          child: InkWell(
            borderRadius: GlassDropdownStyle.radius,
            onTap: () {
              LiquidHaptics.selection();
              onTap();
            },
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 46),
              padding: EdgeInsets.fromLTRB(
                prefixIcon != null ? 10 : 14,
                11,
                10,
                11,
              ),
              decoration: BoxDecoration(
                color: GlassDropdownStyle.fillColor(
                  context,
                  isActive: isActive,
                ),
                borderRadius: GlassDropdownStyle.radius,
                border: Border.all(
                  color: GlassDropdownStyle.borderColor(
                    context,
                    isActive: isActive,
                  ),
                  width: highContrast ? 1.5 : (isActive ? 1.3 : 1.0),
                ),
              ),
              child: Row(
                children: [
                  if (prefixIcon != null) ...[
                    Icon(prefixIcon, size: 18, color: accent),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: duration,
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          ...previousChildren,
                          ?currentChild,
                        ],
                      ),
                      child: Text(
                        label,
                        key: ValueKey(label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlassDropdownStyle.valueTextStyle(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: isActive
                        ? accent
                        : DashboardV2Tokens.chevronColor(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
