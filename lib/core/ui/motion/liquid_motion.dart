import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Utilitas untuk mengecek preferensi Reduce Motion sistem dan menyesuaikan durasi.
class LiquidMotion {
  LiquidMotion._();

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  static Duration duration(BuildContext context, Duration normal) =>
      reduceMotion(context) ? Duration.zero : normal;
}

/// Helper haptic feedback konsisten untuk interaksi Liquid Glass.
class LiquidHaptics {
  LiquidHaptics._();

  static void tap() => HapticFeedback.lightImpact();

  static void selection() => HapticFeedback.selectionClick();

  static void confirm() => HapticFeedback.mediumImpact();
}

/// Efek masuk bertahap (staggered) berbasis [AnimationController] dan [Interval],
/// tanpa [Timer] atau [Future.delayed], serta menghormati Reduce Motion.
class LiquidStaggeredEntrance extends StatefulWidget {
  const LiquidStaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.slideOffset = const Offset(0, 0.04),
    this.itemDuration = const Duration(milliseconds: 260),
  });

  final Widget child;
  final int index;
  final Offset slideOffset;
  final Duration itemDuration;

  @override
  State<LiquidStaggeredEntrance> createState() =>
      _LiquidStaggeredEntranceState();
}

class _LiquidStaggeredEntranceState extends State<LiquidStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late CurvedAnimation _curve;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, 5);
    final delayMs =
        clampedIndex * LiquidGlassTokens.durationStaggerStep.inMilliseconds;
    final totalMs = widget.itemDuration.inMilliseconds + delayMs;
    final begin = totalMs > 0 ? (delayMs / totalMs).clamp(0.0, 0.6) : 0.0;

    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, 1.0, curve: LiquidGlassTokens.springCurve),
    );
    _slide = Tween<Offset>(
      begin: widget.slideOffset,
      end: Offset.zero,
    ).animate(_curve);

    _controller.forward();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (LiquidMotion.reduceMotion(context)) {
      return widget.child;
    }

    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

/// Transisi halus antar konten (mis. skeleton ke data/empty state) menggunakan
/// kombinasi fade dan slide ringan tanpa lompatan tinggi vertikal.
class LiquidContentTransition extends StatelessWidget {
  const LiquidContentTransition({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = LiquidMotion.reduceMotion(context);

    return AnimatedSwitcher(
      duration: LiquidMotion.duration(context, duration),
      reverseDuration: LiquidMotion.duration(
        context,
        const Duration(milliseconds: 180),
      ),
      switchInCurve: LiquidGlassTokens.springCurve,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: alignment,
          children: <Widget>[
            ...previousChildren,
            ?currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        if (reduceMotion) return child;
        final slideAnimation = Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slideAnimation,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Pembungkus expand/collapse halus untuk bagian form kondisional, memastikan
/// child tersembunyi benar-benar dilepas dari tree saat [show] bernilai false.
class LiquidAnimatedExpand extends StatelessWidget {
  const LiquidAnimatedExpand({
    super.key,
    required this.show,
    required this.child,
    this.hiddenKey,
  });

  final bool show;
  final Widget child;
  final Key? hiddenKey;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: LiquidMotion.duration(context, LiquidGlassTokens.durationSpring),
      curve: LiquidGlassTokens.springCurve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: LiquidMotion.duration(context, LiquidGlassTokens.durationFast),
        switchInCurve: LiquidGlassTokens.springCurve,
        switchOutCurve: Curves.easeInCubic,
        child: show
            ? child
            : SizedBox.shrink(
                key: hiddenKey ?? const ValueKey('liquid-collapsed'),
              ),
      ),
    );
  }
}
