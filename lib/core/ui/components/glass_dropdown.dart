import 'dart:ui';

import 'package:flutter/material.dart';

import '../glass/glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Token visual Liquid Glass v2 untuk dropdown & trigger agar tidak putih polos,
/// punya gradasi kaca halus, border specular, warna aktif dinamis, dan tipografi
/// IBM Plex Sans yang tegas namun profesional.
class GlassDropdownStyle {
  GlassDropdownStyle._();

  static const BorderRadius radius = BorderRadius.all(Radius.circular(16));

  static Gradient triggerGradient(
    BuildContext context, {
    required bool isActive,
    required bool isOpen,
    Color? accentOverride,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final accent = accentOverride ?? DashboardV2Tokens.primaryIcon(context);

    if (highContrast) {
      final solid = isDark
          ? LiquidGlassTokens.surfaceSolidDark
          : LiquidGlassTokens.surfaceSolidLight;
      return LinearGradient(colors: [solid, solid]);
    }

    if (isOpen || isActive) {
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                accent.withValues(alpha: isOpen ? 0.28 : 0.20),
                const Color(0xFF152238).withValues(alpha: 0.88),
              ]
            : [
                Color.lerp(Colors.white, accent, isOpen ? 0.14 : 0.09)!
                    .withValues(alpha: 0.94),
                Color.lerp(const Color(0xFFEAF3FF), accent, isOpen ? 0.18 : 0.11)!
                    .withValues(alpha: 0.88),
              ],
      );
    }

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? [
              const Color(0xFF1A2740).withValues(alpha: 0.82),
              const Color(0xFF11192B).withValues(alpha: 0.72),
            ]
          : [
              Colors.white.withValues(alpha: 0.88),
              const Color(0xFFEAF2FF).withValues(alpha: 0.72),
            ],
    );
  }

  static Color borderColor(
    BuildContext context, {
    required bool isActive,
    required bool isOpen,
    Color? accentOverride,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final accent = accentOverride ?? DashboardV2Tokens.primaryIcon(context);

    if (highContrast) {
      return isDark ? Colors.white : DashboardV2Tokens.textPrimary;
    }
    if (isOpen) return accent.withValues(alpha: 0.85);
    if (isActive) return accent.withValues(alpha: 0.55);
    return isDark
        ? Colors.white.withValues(alpha: 0.20)
        : Colors.white.withValues(alpha: 0.95);
  }

  static List<BoxShadow> triggerShadow(
    BuildContext context, {
    required bool isActive,
    required bool isOpen,
    Color? accentOverride,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    if (highContrast) return const [];

    final accent = accentOverride ?? DashboardV2Tokens.primaryIcon(context);
    if (isOpen || isActive) {
      return [
        BoxShadow(
          color: accent.withValues(alpha: isOpen ? 0.24 : 0.14),
          blurRadius: isOpen ? 16 : 10,
          offset: const Offset(0, 4),
        ),
      ];
    }

    return [
      BoxShadow(
        color: isDark
            ? Colors.black.withValues(alpha: 0.26)
            : const Color(0xFF0F294A).withValues(alpha: 0.06),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ];
  }

  static TextStyle valueTextStyle(
    BuildContext context, {
    bool isHighlighted = false,
  }) {
    final base = Theme.of(context).textTheme.bodyMedium;
    return (base ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w600,
      letterSpacing: -0.15,
      color: DashboardV2Tokens.primaryText(context),
    );
  }

  static TextStyle hintTextStyle(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium;
    return (base ?? const TextStyle()).copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.1,
      color: DashboardV2Tokens.chevronColor(context),
    );
  }

  /// Pemetaan warna semantik untuk status / prioritas tiket.
  static Color? semanticStatusColor(String label) {
    final lower = label.trim().toLowerCase();
    if (lower.contains('selesai')) return LiquidGlassTokens.accentGreenAccessible;
    if (lower.contains('proses')) return LiquidGlassTokens.accentOrange;
    if (lower.contains('pending')) return LiquidGlassTokens.accentPurple;
    if (lower.contains('ulasan')) return LiquidGlassTokens.accentCyan;
    if (lower.contains('dibuat')) return LiquidGlassTokens.primaryBlue;
    if (lower.contains('urgent')) return LiquidGlassTokens.accentRed;
    if (lower.contains('tinggi')) return LiquidGlassTokens.accentOrange;
    return null;
  }
}

/// Dropdown Liquid Glass v2 dengan trigger bergradasi kaca, animasi warna &
/// rotasi chevron, serta popup menu frosted glass mengambang (bukan putih polos).
class GlassDropdownField<T> extends StatefulWidget {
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
    this.itemAccentColor,
    this.menuMaxHeight = 300,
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
  final Color? Function(T item)? itemAccentColor;
  final double menuMaxHeight;

  @override
  State<GlassDropdownField<T>> createState() => _GlassDropdownFieldState<T>();
}

class _GlassDropdownFieldState<T> extends State<GlassDropdownField<T>> {
  final GlobalKey _triggerBoxKey = GlobalKey();
  bool _isOpen = false;

  String _labelOf(T item) => widget.itemLabel?.call(item) ?? item.toString();

  Color? _accentOf(T? item) {
    if (item == null) return null;
    if (widget.itemAccentColor != null) return widget.itemAccentColor!(item);
    return GlassDropdownStyle.semanticStatusColor(_labelOf(item));
  }

  Future<void> _openMenu() async {
    if (widget.items.isEmpty) return;
    final box = _triggerBoxKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final offset = box.localToGlobal(Offset.zero);
    final rect = offset & box.size;

    LiquidHaptics.selection();
    setState(() => _isOpen = true);

    final selected = await Navigator.of(context, rootNavigator: false).push<T>(
      _GlassDropdownPopupRoute<T>(
        anchorRect: rect,
        items: widget.items,
        selectedValue: widget.value,
        maxHeight: widget.menuMaxHeight,
        labelOf: _labelOf,
        accentOf: _accentOf,
        itemBuilder: widget.itemBuilder,
      ),
    );

    if (!mounted) return;
    setState(() => _isOpen = false);

    if (selected != null) {
      LiquidHaptics.selection();
      widget.onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasValue = widget.value != null;
    final displayText =
        hasValue ? _labelOf(widget.value as T) : (widget.hintText ?? 'Pilih');
    final activeAccent = widget.isActive ? _accentOf(widget.value) : null;
    final accent = activeAccent ?? DashboardV2Tokens.primaryIcon(context);
    final duration = LiquidMotion.duration(
      context,
      LiquidGlassTokens.durationFast,
    );
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: displayText,
      child: LiquidTapScale(
        pressedScale: 0.975,
        child: Material(
          key: widget.fieldKey,
          color: Colors.transparent,
          borderRadius: GlassDropdownStyle.radius,
          child: InkWell(
            key: _triggerBoxKey,
            borderRadius: GlassDropdownStyle.radius,
            splashColor: accent.withValues(alpha: 0.14),
            highlightColor: accent.withValues(alpha: 0.08),
            onTap: _openMenu,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                gradient: GlassDropdownStyle.triggerGradient(
                  context,
                  isActive: widget.isActive,
                  isOpen: _isOpen,
                  accentOverride: activeAccent,
                ),
                borderRadius: GlassDropdownStyle.radius,
                border: Border.all(
                  color: GlassDropdownStyle.borderColor(
                    context,
                    isActive: widget.isActive,
                    isOpen: _isOpen,
                    accentOverride: activeAccent,
                  ),
                  width: highContrast ? 1.5 : (_isOpen ? 1.5 : 1.15),
                ),
                boxShadow: GlassDropdownStyle.triggerShadow(
                  context,
                  isActive: widget.isActive,
                  isOpen: _isOpen,
                  accentOverride: activeAccent,
                ),
              ),
              child: Row(
                children: [
                  if (widget.prefixIcon != null) ...[
                    AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: _isOpen || widget.isActive
                              ? (isDark ? 0.28 : 0.16)
                              : (isDark ? 0.18 : 0.10),
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        widget.prefixIcon,
                        size: 15,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: duration,
                      transitionBuilder: (child, anim) {
                        if (LiquidMotion.reduceMotion(context)) {
                          return FadeTransition(opacity: anim, child: child);
                        }
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.18),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                            child: child,
                          ),
                        );
                      },
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          ...previousChildren,
                          if (currentChild != null) currentChild,
                        ],
                      ),
                      child: Text(
                        displayText,
                        key: ValueKey(displayText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hasValue
                            ? GlassDropdownStyle.valueTextStyle(
                                context,
                                isHighlighted: widget.isActive || _isOpen,
                              )
                            : GlassDropdownStyle.hintTextStyle(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _isOpen ? 0.5 : 0.0,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 19,
                      color: _isOpen || widget.isActive
                          ? accent
                          : DashboardV2Tokens.chevronColor(context),
                    ),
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

class _GlassDropdownPopupRoute<T> extends PopupRoute<T> {
  _GlassDropdownPopupRoute({
    required this.anchorRect,
    required this.items,
    required this.selectedValue,
    required this.maxHeight,
    required this.labelOf,
    required this.accentOf,
    this.itemBuilder,
  });

  final Rect anchorRect;
  final List<T> items;
  final T? selectedValue;
  final double maxHeight;
  final String Function(T item) labelOf;
  final Color? Function(T? item) accentOf;
  final Widget Function(BuildContext context, T item)? itemBuilder;

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: 0.10);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Tutup pilihan dropdown';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 220);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final padding = media.padding;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = media.highContrast;
    final reduceMotion = LiquidMotion.reduceMotion(context);
    final disableBlur = highContrast || GlassSurface.lowEndFallbackMode;

    const edgeMargin = 14.0;
    final menuWidth = anchorRect.width.clamp(180.0, screen.width - edgeMargin * 2);
    final left = anchorRect.left.clamp(
      edgeMargin,
      screen.width - menuWidth - edgeMargin,
    );

    final spaceBelow =
        screen.height - anchorRect.bottom - padding.bottom - edgeMargin - 6;
    final spaceAbove = anchorRect.top - padding.top - edgeMargin - 6;
    final openUpward = spaceBelow < 160 && spaceAbove > spaceBelow;

    final availableHeight = (openUpward ? spaceAbove : spaceBelow)
        .clamp(120.0, maxHeight);
    final top = openUpward
        ? (anchorRect.top - availableHeight - 6)
            .clamp(padding.top + edgeMargin, screen.height - availableHeight)
        : (anchorRect.bottom + 6)
            .clamp(padding.top + edgeMargin, screen.height - availableHeight);

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final menuBody = Material(
      color: Colors.transparent,
      child: Container(
        width: menuWidth,
        constraints: BoxConstraints(maxHeight: availableHeight),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: highContrast
                ? [
                    isDark
                        ? LiquidGlassTokens.surfaceSolidDark
                        : LiquidGlassTokens.surfaceSolidLight,
                    isDark
                        ? LiquidGlassTokens.surfaceSolidDark
                        : LiquidGlassTokens.surfaceSolidLight,
                  ]
                : (isDark
                    ? [
                        const Color(0xE8162238),
                        const Color(0xF00E1626),
                      ]
                    : [
                        const Color(0xEFFFFFFF),
                        const Color(0xEAF0F6FF),
                      ]),
          ),
          border: Border.all(
            color: highContrast
                ? (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.96)),
            width: highContrast ? 1.5 : 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.45)
                  : const Color(0xFF0A244D).withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: disableBlur
              ? _buildItemList(context, isDark)
              : BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: _buildItemList(context, isDark),
                ),
        ),
      ),
    );

    final animatedMenu = reduceMotion
        ? FadeTransition(opacity: curved, child: menuBody)
        : FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0, openUpward ? 0.04 : -0.04),
                end: Offset.zero,
              ).animate(curved),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
                alignment:
                    openUpward ? Alignment.bottomCenter : Alignment.topCenter,
                child: menuBody,
              ),
            ),
          );

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          child: animatedMenu,
        ),
      ],
    );
  }

  Widget _buildItemList(BuildContext context, bool isDark) {
    final defaultAccent = DashboardV2Tokens.primaryIcon(context);

    return ListView.separated(
      padding: const EdgeInsets.all(6),
      shrinkWrap: true,
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 2),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = item == selectedValue;
        final itemAccent = accentOf(item) ?? defaultAccent;
        final label = labelOf(item);

        return Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            splashColor: itemAccent.withValues(alpha: 0.16),
            highlightColor: itemAccent.withValues(alpha: 0.10),
            onTap: () => Navigator.of(context).pop<T>(item),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: isSelected
                    ? LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          itemAccent.withValues(alpha: isDark ? 0.28 : 0.16),
                          itemAccent.withValues(alpha: isDark ? 0.14 : 0.06),
                        ],
                      )
                    : null,
                border: isSelected
                    ? Border.all(
                        color: itemAccent.withValues(alpha: 0.40),
                        width: 1.0,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  if (itemBuilder == null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: itemAccent.withValues(
                          alpha: isSelected ? 1.0 : 0.55,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: itemAccent.withValues(alpha: 0.45),
                                  blurRadius: 6,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(width: 9),
                  ],
                  Expanded(
                    child: itemBuilder != null
                        ? itemBuilder!(context, item)
                        : Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlassDropdownStyle.valueTextStyle(
                              context,
                              isHighlighted: isSelected,
                            ).copyWith(
                              color: isSelected
                                  ? (isDark
                                      ? Colors.white
                                      : DashboardV2Tokens.textPrimary)
                                  : DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.check_circle_rounded,
                      size: 17,
                      color: itemAccent,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
    final duration = LiquidMotion.duration(
      context,
      LiquidGlassTokens.durationFast,
    );

    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: LiquidTapScale(
        pressedScale: 0.975,
        child: Material(
          color: Colors.transparent,
          borderRadius: GlassDropdownStyle.radius,
          child: InkWell(
            borderRadius: GlassDropdownStyle.radius,
            splashColor: accent.withValues(alpha: 0.14),
            highlightColor: accent.withValues(alpha: 0.08),
            onTap: () {
              LiquidHaptics.selection();
              onTap();
            },
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                gradient: GlassDropdownStyle.triggerGradient(
                  context,
                  isActive: isActive,
                  isOpen: false,
                ),
                borderRadius: GlassDropdownStyle.radius,
                border: Border.all(
                  color: GlassDropdownStyle.borderColor(
                    context,
                    isActive: isActive,
                    isOpen: false,
                  ),
                  width: highContrast ? 1.5 : 1.15,
                ),
                boxShadow: GlassDropdownStyle.triggerShadow(
                  context,
                  isActive: isActive,
                  isOpen: false,
                ),
              ),
              child: Row(
                children: [
                  if (prefixIcon != null) ...[
                    AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: isActive
                              ? (isDark ? 0.28 : 0.16)
                              : (isDark ? 0.18 : 0.10),
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(prefixIcon, size: 15, color: accent),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: duration,
                      transitionBuilder: (child, anim) {
                        if (LiquidMotion.reduceMotion(context)) {
                          return FadeTransition(opacity: anim, child: child);
                        }
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.18),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: anim,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                            child: child,
                          ),
                        );
                      },
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          ...previousChildren,
                          if(currentChild!=null) currentChild,
                        ],
                      ),
                      child: Text(
                        label,
                        key: ValueKey(label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GlassDropdownStyle.valueTextStyle(
                          context,
                          isHighlighted: isActive,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 19,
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
