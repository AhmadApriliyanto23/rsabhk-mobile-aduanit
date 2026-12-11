import 'package:flutter/material.dart';

/// Transisi konten tab searah (kanan/kiri) + fade-through lembut
/// dengan durasi 260-300 ms dan kurva `easeOutCubic`.
///
/// Menghormati `MediaQuery.disableAnimations` (matikan slide saat reduce motion).
class GlassDirectionalTabTransition extends StatefulWidget {
  const GlassDirectionalTabTransition({
    super.key,
    required this.activeIndex,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
  });

  final int activeIndex;
  final Widget child;
  final Duration duration;

  @override
  State<GlassDirectionalTabTransition> createState() =>
      _GlassDirectionalTabTransitionState();
}

class _GlassDirectionalTabTransitionState
    extends State<GlassDirectionalTabTransition> {
  int _direction = 1; // 1: ke kanan, -1: ke kiri

  @override
  void didUpdateWidget(covariant GlassDirectionalTabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeIndex != oldWidget.activeIndex) {
      _direction = widget.activeIndex >= oldWidget.activeIndex ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return widget.child;
    }

    return AnimatedSwitcher(
      duration: widget.duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            ...previousChildren,
            if(currentChild!=null)currentChild,
          ],
        );
      },
      transitionBuilder: (child, animation) {
        final offsetTween = Tween<Offset>(
          begin: Offset(0.05 * _direction, 0),
          end: Offset.zero,
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetTween.animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(widget.activeIndex),
        child: widget.child,
      ),
    );
  }
}
