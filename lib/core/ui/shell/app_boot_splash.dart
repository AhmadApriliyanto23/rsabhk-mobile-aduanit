import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../background/aurora_background.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Overlay boot splash ringan (lazy loading awal) dengan logo resmi RSAB Harapan Kita.
/// Secara paralel melakukan precache aset logo & pemulihan sesi [restoreSession]
/// dari Android Keystore / iOS Keychain sebelum fade-out mulus ke halaman tujuan.
class AppBootSplashGate extends ConsumerStatefulWidget {
  const AppBootSplashGate({
    super.key,
    required this.child,
    this.minDuration = const Duration(milliseconds: 850),
    this.forceShowInTests = false,
  });

  final Widget child;
  final Duration minDuration;
  final bool forceShowInTests;

  @override
  ConsumerState<AppBootSplashGate> createState() => _AppBootSplashGateState();
}

class _AppBootSplashGateState extends ConsumerState<AppBootSplashGate>
    with SingleTickerProviderStateMixin {
  static const String _logoAsset = 'icons/logo-fullname.png';

  late final bool _shouldShow;
  late final AnimationController _entranceController;
  bool _isVisible = true;
  bool _isDismissed = false;
  bool _bootStarted = false;
  Timer? _removeTimer;

  bool get _isRunningInTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _shouldShow = widget.forceShowInTests || !_isRunningInTest;
    _isVisible = _shouldShow;
    _isDismissed = !_shouldShow;

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    if (_shouldShow) {
      _entranceController.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shouldShow && !_bootStarted) {
      _bootStarted = true;
      _runBootSequence();
    }
  }

  Future<void> _runBootSequence() async {
    try {
      await Future.wait<void>([
        Future<void>.delayed(widget.minDuration),
        precacheImage(const AssetImage(_logoAsset), context)
            .catchError((_) {}),
        ref
            .read(authSessionProvider.notifier)
            .restoreSession()
            .then((_) {})
            .catchError((_) {}),
      ]);
    } catch (_) {
      // Lanjut masuk aplikasi meski salah satu langkah boot gagal
    }

    if (!mounted) return;
    setState(() => _isVisible = false);

    final fadeDuration = LiquidMotion.duration(
      context,
      const Duration(milliseconds: 280),
    );
    _removeTimer = Timer(fadeDuration, () {
      if (mounted) {
        setState(() => _isDismissed = true);
      }
    });
  }

  @override
  void dispose() {
    _removeTimer?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Pertahankan struktur Stack konstan agar Element subtree `widget.child`
    // (GoRouter/Navigator/Overlay) tidak pernah di-unmount saat splash selesai
    // (mencegah assertion `_dependents.isEmpty` pada InheritedElement).
    if (_isDismissed) {
      return Stack(
        children: [widget.child],
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = LiquidMotion.reduceMotion(context);
    final accent = DashboardV2Tokens.primaryIcon(context);
    final fadeOutDuration = LiquidMotion.duration(
      context,
      const Duration(milliseconds: 280),
    );

    final curved = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    final logoCapsule = Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(38),
        border: Border.all(
          color: Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF0A244D))
                .withValues(alpha: isDark ? 0.42 : 0.12),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Center(
        widthFactor: 1.0,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Image.asset(
            _logoAsset,
            height: 48,
            cacheHeight: 144,
            fit: BoxFit.contain,
            semanticLabel: 'Logo Kemenkes RSAB Harapan Kita',
            errorBuilder: (_, _, _) => const SizedBox(width: 120, height: 48),
          ),
        ),
      ),
    );

    final animatedLogo = reduceMotion
        ? logoCapsule
        : FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: logoCapsule,
            ),
          );

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_isVisible,
            child: AnimatedOpacity(
              opacity: _isVisible ? 1.0 : 0.0,
              duration: fadeOutDuration,
              curve: Curves.easeOutCubic,
              child: Material(
                color: Colors.transparent,
                child: AuroraBackground(
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          const Spacer(),
                          animatedLogo,
                          const SizedBox(height: 24),
                          Text(
                            'Portal Layanan IT',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.35,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Memuat layanan & memeriksa sesi...',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: DashboardV2Tokens.subtitleText(context),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: 148,
                            child: ClipRRect(
                              borderRadius: LiquidGlassTokens.borderRadiusPill,
                              child: LinearProgressIndicator(
                                minHeight: 4,
                                backgroundColor: accent.withValues(alpha: 0.16),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  accent,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Kemenkes RSAB Harapan Kita',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              color: DashboardV2Tokens.subheadingText(context),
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
        ),
      ],
    );
  }
}
