import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../tokens/dashboard_v2_tokens.dart';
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
    this.slideOffset = const Offset(0, 0.025),
    this.itemDuration = const Duration(milliseconds: 210),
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
    this.duration = const Duration(milliseconds: 200),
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
            if(currentChild!=null)currentChild,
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

/// Memberi umpan balik spring scale halus saat elemen interaktif disentuh
/// tanpa mengganggu gesture recognizer anak (`ElevatedButton`, `Radio`, `InkWell`).
class LiquidTapScale extends StatefulWidget {
  const LiquidTapScale({
    super.key,
    required this.child,
    this.pressedScale = 0.965,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<LiquidTapScale> createState() => _LiquidTapScaleState();
}

class _LiquidTapScaleState extends State<LiquidTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: widget.enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setPressed(false) : null,
      child: AnimatedScale(
        scale: _pressed && widget.enabled ? widget.pressedScale : 1.0,
        duration: LiquidMotion.duration(
          context,
          LiquidGlassTokens.durationFast,
        ),
        curve: _pressed
            ? LiquidGlassTokens.springCurve
            : LiquidGlassTokens.springBounceCurve,
        child: widget.child,
      ),
    );
  }
}

/// Memberi efek halo kaca biru lembut saat field input menerima fokus,
/// menghormati Reduce Motion dan High Contrast.
class LiquidFocusGlow extends StatefulWidget {
  const LiquidFocusGlow({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  final Widget child;
  final BorderRadius borderRadius;

  @override
  State<LiquidFocusGlow> createState() => _LiquidFocusGlowState();
}

class _LiquidFocusGlowState extends State<LiquidFocusGlow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final bool highContrast =
        MediaQuery.maybeOf(context)?.highContrast ?? false;
    final bool showGlow = _focused && !highContrast;

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) {
        if (_focused != focused) {
          setState(() => _focused = focused);
        }
      },
      child: AnimatedContainer(
        duration: LiquidMotion.duration(
          context,
          const Duration(milliseconds: 180),
        ),
        curve: LiquidGlassTokens.springCurve,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          boxShadow: showGlow
              ? [
                  BoxShadow(
                    color: DashboardV2Tokens.primaryIcon(context)
                        .withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const <BoxShadow>[],
        ),
        child: widget.child,
      ),
    );
  }
}
