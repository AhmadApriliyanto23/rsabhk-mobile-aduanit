import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../glass/glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Item navigasi untuk [AppGlassNavBar].
@immutable
class AppGlassNavItem {
  const AppGlassNavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
    this.semanticLabel,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final String? badge;
  final String? semanticLabel;
}

/// Konfigurasi visual & animasi untuk [AppGlassNavBar].
/// Seluruh parameter dapat disetel dari satu objek style.
@immutable
class AppGlassNavBarStyle {
  const AppGlassNavBarStyle({
    this.horizontalMargin = 20,
    this.bottomMargin = 26,
    this.respectBottomSafeArea = true,
    this.height = 72,
    this.innerPadding = 8,
    this.borderRadius = 36,
    this.pillBorderRadius = 28,
    this.blurSigma = 12,
    this.lowEndBlurSigma = 0,
    required this.fillTopColor,
    required this.fillBottomColor,
    required this.borderColor,
    required this.shadowColor,
    required this.selectedPillTopColor,
    required this.selectedPillBottomColor,
    required this.selectedPillBorderColor,
    required this.selectedForegroundColor,
    required this.unselectedForegroundColor,
    this.pressScale = 1.05,
    this.bounceScale = 1.10,
    this.squashStretchFactor = 0.16,
    this.slideDuration = const Duration(milliseconds: 280),
    this.bounceDuration = const Duration(milliseconds: 300),
    this.pressDuration = const Duration(milliseconds: 120),
  });

  final double horizontalMargin;
  final double bottomMargin;
  final bool respectBottomSafeArea;
  final double height;
  final double innerPadding;
  final double borderRadius;
  final double pillBorderRadius;
  final double blurSigma;
  final double lowEndBlurSigma;
  final Color fillTopColor;
  final Color fillBottomColor;
  final Color borderColor;
  final Color shadowColor;
  final Color selectedPillTopColor;
  final Color selectedPillBottomColor;
  final Color selectedPillBorderColor;
  final Color selectedForegroundColor;
  final Color unselectedForegroundColor;
  final double pressScale;
  final double bounceScale;
  final double squashStretchFactor;
  final Duration slideDuration;
  final Duration bounceDuration;
  final Duration pressDuration;

  /// Membangun style otomatis mengikuti token tema Light/Dark aplikasi.
  factory AppGlassNavBarStyle.fromTheme(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return AppGlassNavBarStyle(
        fillTopColor: const Color(0xCC16243D),
        fillBottomColor: const Color(0xB30F1B30),
        borderColor: Colors.white.withValues(alpha: 0.22),
        shadowColor: Colors.black.withValues(alpha: 0.40),
        selectedPillTopColor: Colors.white.withValues(alpha: 0.22),
        selectedPillBottomColor: Colors.white.withValues(alpha: 0.11),
        selectedPillBorderColor: Colors.white.withValues(alpha: 0.34),
        selectedForegroundColor: DashboardV2Tokens.iconPrimaryDark,
        unselectedForegroundColor: DashboardV2Tokens.textSubtitleDark,
      );
    }

    return AppGlassNavBarStyle(
      fillTopColor: Colors.white.withValues(alpha: 0.72),
      fillBottomColor: Colors.white.withValues(alpha: 0.46),
      borderColor: Colors.white.withValues(alpha: 0.88),
      shadowColor: const Color.fromRGBO(30, 70, 150, 0.20),
      selectedPillTopColor: Colors.white.withValues(alpha: 0.96),
      selectedPillBottomColor: Colors.white.withValues(alpha: 0.64),
      selectedPillBorderColor: Colors.white,
      selectedForegroundColor: DashboardV2Tokens.iconPrimary,
      unselectedForegroundColor: DashboardV2Tokens.textSubtitle,
    );
  }
}

/// Wrapper tunggal Bottom Navigation Bar bergaya Liquid Glass iOS 26.
///
/// Fitur utama:
/// - **Tekan-tahan & geser (slide-to-select)** lintas tab dengan live hit-test & RTL-aware.
/// - **Sliding glass pill dengan efek squash & stretch** saat berpindah jauh + elastic bounce saat commit & re-tap.
/// - **Haptic terukur**: `selectionClick` saat jari melintasi batas tab, `lightImpact` saat commit/release.
/// - **Transisi ikon outline → filled** halus (cross-fade + scale pop) + label aktif animasi.
/// - **Aksesibilitas & Performa**: tepat **1 BackdropFilter** dibungkus `RepaintBoundary`,
///   otomatis **0 BackdropFilter** pada `lowEndFallbackMode` / `highContrast` / `accessibleNavigation`,
///   menghormati `MediaQuery.disableAnimations`, aman terhadap keyboard, layar 320dp, & skala teks besar.
class AppGlassNavBar extends StatefulWidget {
  const AppGlassNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onChanged,
    this.visible = true,
    this.hapticFeedback = true,
    this.style,
  });

  /// Flag global mode hemat performa (menonaktifkan BackdropFilter menjadi frosted solid).
  /// Otomatis juga mengikuti [GlassSurface.lowEndFallbackMode].
  static bool lowEndFallbackMode = false;

  final List<AppGlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onChanged;
  final bool visible;
  final bool hapticFeedback;
  final AppGlassNavBarStyle? style;

  @override
  State<AppGlassNavBar> createState() => _AppGlassNavBarState();
}

class _AppGlassNavBarState extends State<AppGlassNavBar>
    with TickerProviderStateMixin {
  final GlobalKey _rowKey = GlobalKey();

  late AnimationController _pillController;
  late AnimationController _bounceController;
  late Animation<double> _bounceScale;

  double _pillFrom = 0;
  double _pillTo = 0;
  int? _pressedIndex;
  bool _didSlideAcrossTabs = false;

  @override
  void initState() {
    super.initState();
    final safeIdx = widget.items.isEmpty
        ? 0
        : widget.currentIndex.clamp(0, widget.items.length - 1);
    _pillFrom = safeIdx.toDouble();
    _pillTo = safeIdx.toDouble();

    _pillController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1.0,
    );
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
    _rebuildBounceAnimation(1.10);
  }

  void _rebuildBounceAnimation(double peakScale) {
    // Jangan pernah pakai kurva overshoot sebagai parent kurva TweenSequence;
    // pasang kurva per-item di dalam TweenSequenceItem agar aman dari assertion.
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: peakScale)
            .chain(CurveTween(curve: Curves.easeOutQuad)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: peakScale, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
    ]).animate(_bounceController);
  }

  @override
  void didUpdateWidget(covariant AppGlassNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty) return;

    final newIdx = widget.currentIndex.clamp(0, widget.items.length - 1);
    if (newIdx != _pillTo.round()) {
      _animatePillTo(newIdx);
    }
  }

  void _animatePillTo(int targetIndex) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final currentVisual = _currentPillPosition();
    _pillFrom = currentVisual;
    _pillTo = targetIndex.toDouble();

    if (reduceMotion) {
      _pillController.value = 1.0;
      setState(() {});
      return;
    }

    _pillController.forward(from: 0.0);
  }

  void _triggerBounce(AppGlassNavBarStyle style) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _rebuildBounceAnimation(style.bounceScale);
    _bounceController.duration = style.bounceDuration;
    _bounceController.forward(from: 0.0);
  }

  double _currentPillPosition() {
    final t = Curves.easeOutCubic.transform(_pillController.value);
    return lerpDouble(_pillFrom, _pillTo, t) ?? _pillTo;
  }

  @override
  void dispose() {
    _pillController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  int? _hitTest(Offset globalPosition) {
    final ctx = _rowKey.currentContext;
    if (ctx == null || widget.items.isEmpty) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final local = box.globalToLocal(globalPosition);
    if (local.dx < 0 ||
        local.dx > box.size.width ||
        local.dy < 0 ||
        local.dy > box.size.height) {
      return null;
    }
    final count = widget.items.length;
    final itemWidth = box.size.width / count;
    final visualIndex = (local.dx / itemWidth).floor().clamp(0, count - 1);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return isRtl ? (count - 1 - visualIndex) : visualIndex;
  }

  void _onPointerDown(PointerDownEvent event, AppGlassNavBarStyle style) {
    final index = _hitTest(event.position);
    if (index == null) return;
    _didSlideAcrossTabs = false;
    setState(() => _pressedIndex = index);

    if (index == widget.currentIndex) {
      // Re-tap tab aktif: mainkan elastic bounce & light haptic
      if (widget.hapticFeedback) HapticFeedback.lightImpact();
      _triggerBounce(style);
    } else {
      if (widget.hapticFeedback) HapticFeedback.selectionClick();
      _animatePillTo(index);
      _triggerBounce(style);
      widget.onChanged(index);
    }
  }

  void _onPointerMove(PointerMoveEvent event, AppGlassNavBarStyle style) {
    final index = _hitTest(event.position);
    if (index == _pressedIndex) return;
    setState(() => _pressedIndex = index);

    if (index != null && index != widget.currentIndex) {
      _didSlideAcrossTabs = true;
      if (widget.hapticFeedback) HapticFeedback.selectionClick();
      _animatePillTo(index);
      _triggerBounce(style);
      widget.onChanged(index);
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (_didSlideAcrossTabs && widget.hapticFeedback) {
      HapticFeedback.lightImpact();
    }
    _didSlideAcrossTabs = false;
    if (_pressedIndex != null) {
      setState(() => _pressedIndex = null);
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _didSlideAcrossTabs = false;
    if (_pressedIndex != null) {
      setState(() => _pressedIndex = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();

    final style = widget.style ?? AppGlassNavBarStyle.fromTheme(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mq = MediaQuery.of(context);
    final reduceMotion = mq.disableAnimations;
    final keyboardOpen = mq.viewInsets.bottom > 0;
    final effectiveVisible = widget.visible && !keyboardOpen;

    final useFallback = AppGlassNavBar.lowEndFallbackMode ||
        GlassSurface.lowEndFallbackMode ||
        mq.highContrast ||
        mq.accessibleNavigation;

    final safeBottom = style.respectBottomSafeArea ? mq.padding.bottom : 0.0;
    final radius = BorderRadius.circular(style.borderRadius);
    final activeIndex = widget.currentIndex.clamp(0, widget.items.length - 1);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    _pillController.duration = style.slideDuration;

    final innerContent = Container(
      height: style.height,
      padding: EdgeInsets.all(style.innerPadding),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: useFallback
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [style.fillTopColor, style.fillBottomColor],
              ),
        color: useFallback
            ? (isDark
                ? const Color(0xF5152036)
                : const Color(0xF5F2F6FC))
            : null,
        border: Border.all(
          color: useFallback
              ? (isDark
                  ? Colors.white.withValues(alpha: 0.25)
                  : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14))
              : style.borderColor,
          width: 1.0,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = widget.items.length;
          final itemWidth = constraints.maxWidth / count;

          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _onPointerDown(e, style),
            onPointerMove: (e) => _onPointerMove(e, style),
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerCancel,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Sliding Glass Pill dengan efek Squash & Stretch
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _pillController,
                    _bounceController,
                  ]),
                  builder: (context, child) {
                    final pos = _currentPillPosition();
                    final visualPos = isRtl ? (count - 1 - pos) : pos;

                    // Squash & stretch proporsional terhadap jarak perpindahan
                    final distance = (_pillTo - _pillFrom).abs();
                    final progress = _pillController.value;
                    final midFlight =
                        reduceMotion ? 0.0 : (4.0 * progress * (1.0 - progress));
                    final stretch = (distance.clamp(0.0, 2.0) *
                            0.5 *
                            style.squashStretchFactor *
                            midFlight)
                        .clamp(0.0, 0.22);

                    final pillWidth = itemWidth * (1.0 + stretch);
                    final rawLeft =
                        visualPos * itemWidth - (pillWidth - itemWidth) / 2;
                    final clampedLeft = rawLeft.clamp(
                      0.0,
                      (constraints.maxWidth - pillWidth).clamp(0.0, double.infinity),
                    );
                    final squashY = 1.0 - (stretch * 0.25);

                    return Positioned(
                      left: clampedLeft,
                      width: pillWidth,
                      top: 0,
                      bottom: 0,
                      child: Transform.scale(
                        scaleX: 1.0,
                        scaleY: squashY,
                        child: child,
                      ),
                    );
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        style.pillBorderRadius,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          style.selectedPillTopColor,
                          style.selectedPillBottomColor,
                        ],
                      ),
                      border: Border.all(
                        color: style.selectedPillBorderColor,
                        width: 1.0,
                      ),
                      boxShadow: const [DashboardV2Tokens.navActiveShadow],
                    ),
                  ),
                ),

                // Baris item tab (touch target >= 48dp, anti-overflow 320dp & 1.5x)
                Row(
                  key: _rowKey,
                  children: List.generate(count, (index) {
                    final item = widget.items[index];
                    final isSelected = index == activeIndex;
                    final isPressed = index == _pressedIndex;
                    final semanticLabel = item.semanticLabel ??
                        (item.badge != null
                            ? '${item.label}, ${item.badge} notifikasi'
                            : item.label);

                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: isSelected,
                        label: semanticLabel,
                        child: AnimatedBuilder(
                          animation: _bounceController,
                          builder: (context, child) {
                            final bounce =
                                (isSelected && !reduceMotion) ? _bounceScale.value : 1.0;
                            final press =
                                (isPressed && !reduceMotion) ? style.pressScale : 1.0;
                            return Transform.scale(
                              scale: bounce * press,
                              child: child,
                            );
                          },
                          child: SizedBox(
                            height: constraints.maxHeight.clamp(48.0, 72.0),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          AnimatedSwitcher(
                                            duration: LiquidMotion.duration(
                                              context,
                                              LiquidGlassTokens.durationFast,
                                            ),
                                            transitionBuilder: (child, anim) {
                                              if (reduceMotion) return child;
                                              return FadeTransition(
                                                opacity: anim,
                                                child: ScaleTransition(
                                                  scale: Tween<double>(
                                                    begin: 0.86,
                                                    end: 1.0,
                                                  ).animate(anim),
                                                  child: child,
                                                ),
                                              );
                                            },
                                            child: Icon(
                                              isSelected
                                                  ? (item.selectedIcon ??
                                                      item.icon)
                                                  : item.icon,
                                              key: ValueKey(
                                                '${item.label}-$isSelected',
                                              ),
                                              size: 21,
                                              color: isSelected
                                                  ? style.selectedForegroundColor
                                                  : style
                                                      .unselectedForegroundColor,
                                            ),
                                          ),
                                          if (item.badge != null)
                                            Positioned(
                                              top: -4,
                                              right: -8,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: LiquidGlassTokens
                                                      .accentRed,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  item.badge!,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1.1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      AnimatedDefaultTextStyle(
                                        duration: LiquidMotion.duration(
                                          context,
                                          LiquidGlassTokens.durationFast,
                                        ),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? style.selectedForegroundColor
                                              : style.unselectedForegroundColor,
                                          height: 1.1,
                                        ),
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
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
            ),
          );
        },
      ),
    );

    final glassPill = RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: style.shadowColor,
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: useFallback
              ? innerContent
              : BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: style.blurSigma,
                    sigmaY: style.blurSigma,
                  ),
                  child: innerContent,
                ),
        ),
      ),
    );

    return IgnorePointer(
      ignoring: !effectiveVisible,
      child: AnimatedSlide(
        duration: LiquidMotion.duration(
          context,
          LiquidGlassTokens.durationSpring,
        ),
        curve: LiquidGlassTokens.springCurve,
        offset: effectiveVisible ? Offset.zero : const Offset(0, 1.8),
        child: AnimatedOpacity(
          duration: LiquidMotion.duration(
            context,
            LiquidGlassTokens.durationFast,
          ),
          opacity: effectiveVisible ? 1.0 : 0.0,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              style.horizontalMargin,
              0,
              style.horizontalMargin,
              style.bottomMargin + safeBottom,
            ),
            child: glassPill,
          ),
        ),
      ),
    );
  }
}
