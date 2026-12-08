import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';

OverlayEntry? _activeTopToastEntry;
VoidCallback? _activeTopToastDismiss;

/// Floating Glass Toast di bagian ATAS layar (gaya iOS) yang selaras dengan
/// tema Liquid Glass v2, tidak bertabrakan dengan bottom nav bar / keyboard,
/// mendukung geser ke atas untuk menutup, dan aman untuk widget test.
void showGlassSnackBar(
  BuildContext context, {
  required String message,
  Color? backgroundColor,
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
  SnackBarAction? action,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true) ??
      Overlay.maybeOf(context);
  if (overlay == null || !overlay.mounted) return;

  // Tutup toast sebelumnya secara aman agar tidak menumpuk atau melepas
  // OverlayEntry yang sudah tidak terpasang.
  final prevDismiss = _activeTopToastDismiss;
  final prevEntry = _activeTopToastEntry;
  _activeTopToastDismiss = null;
  _activeTopToastEntry = null;
  prevDismiss?.call();
  if (prevEntry != null && prevEntry.mounted) {
    prevEntry.remove();
  }

  final isDark = Theme.of(context).brightness == Brightness.dark;
  final highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
  final effectiveBg = backgroundColor ??
      (isDark ? const Color(0xFF0F1D36) : const Color(0xFF093A80));

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => _TopGlassToast(
      message: message,
      backgroundColor: effectiveBg,
      highContrast: highContrast,
      icon: icon,
      duration: duration,
      action: action,
      onRegisterImmediateRemove: (fn) {
        _activeTopToastDismiss = fn;
      },
      onDismissed: () {
        if (_activeTopToastEntry == entry) {
          _activeTopToastEntry = null;
          _activeTopToastDismiss = null;
        }
        if (entry.mounted) {
          entry.remove();
        }
      },
    ),
  );

  _activeTopToastEntry = entry;
  overlay.insert(entry);
}

class _TopGlassToast extends StatefulWidget {
  const _TopGlassToast({
    required this.message,
    required this.backgroundColor,
    required this.highContrast,
    required this.duration,
    required this.onDismissed,
    required this.onRegisterImmediateRemove,
    this.icon,
    this.action,
  });

  final String message;
  final Color backgroundColor;
  final bool highContrast;
  final IconData? icon;
  final Duration duration;
  final SnackBarAction? action;
  final VoidCallback onDismissed;
  final void Function(VoidCallback) onRegisterImmediateRemove;

  @override
  State<_TopGlassToast> createState() => _TopGlassToastState();
}

class _TopGlassToastState extends State<_TopGlassToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _autoDismissTimer;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      reverseDuration: const Duration(milliseconds: 180),
    );
    widget.onRegisterImmediateRemove(_cancelTimer);

    _controller.forward();
    _autoDismissTimer = Timer(widget.duration, _dismiss);
  }

  void _cancelTimer() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
  }

  Future<void> _dismiss() async {
    if (_isDismissing) return;
    _isDismissing = true;
    _cancelTimer();

    if (mounted) {
      await _controller.reverse();
    }
    widget.onDismissed();
  }

  @override
  void dispose() {
    _cancelTimer();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final reduceMotion = LiquidMotion.reduceMotion(context);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final toastCard = Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Dismissible(
          key: ValueKey('${widget.message}-${identityHashCode(this)}'),
          direction: DismissDirection.up,
          onDismissed: (_) {
            _isDismissing = true;
            _cancelTimer();
            widget.onDismissed();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: widget.backgroundColor
                  .withValues(alpha: widget.highContrast ? 1.0 : 0.94),
              borderRadius: LiquidGlassTokens.borderRadiusPill,
              border: Border.all(
                color: Colors.white
                    .withValues(alpha: widget.highContrast ? 0.9 : 0.34),
                width: widget.highContrast ? 1.5 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(15, 41, 74, 0.28),
                  blurRadius: 22,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    widget.message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                if (widget.action != null) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () {
                      widget.action!.onPressed();
                      _dismiss();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: LiquidGlassTokens.primaryBlueDark,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(48, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      widget.action!.label,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final animatedToast = reduceMotion
        ? FadeTransition(opacity: curved, child: toastCard)
        : FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.35),
                end: Offset.zero,
              ).animate(curved),
              child: toastCard,
            ),
          );

    return Positioned(
      top: topInset + 12,
      left: 16,
      right: 16,
      child: Align(
        alignment: Alignment.topCenter,
        child: animatedToast,
      ),
    );
  }
}
