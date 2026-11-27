import 'dart:async';

import 'package:flutter/material.dart';

/// Badge countdown sesi tiket 24 jam yang berdetak otomatis tiap menit di UI.
/// Warna dinamis:
/// - Hijau (> 6 jam)
/// - Oranye (1 - 6 jam)
/// - Merah (< 1 jam atau Hangus/Expired)
class TicketCountdownBadge extends StatefulWidget {
  const TicketCountdownBadge({
    super.key,
    required this.remainingSeconds,
    required this.isExpired,
    this.isPaused = false,
  });

  final int remainingSeconds;
  final bool isExpired;
  final bool isPaused;

  @override
  State<TicketCountdownBadge> createState() => _TicketCountdownBadgeState();
}

class _TicketCountdownBadgeState extends State<TicketCountdownBadge> {
  Timer? _ticker;
  late int _liveSeconds;

  @override
  void initState() {
    super.initState();
    _liveSeconds = widget.remainingSeconds;
    _startTickerIfNeeded();
  }

  @override
  void didUpdateWidget(covariant TicketCountdownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.remainingSeconds != widget.remainingSeconds ||
        oldWidget.isExpired != widget.isExpired ||
        oldWidget.isPaused != widget.isPaused) {
      _liveSeconds = widget.remainingSeconds;
      _ticker?.cancel();
      _startTickerIfNeeded();
    }
  }

  void _startTickerIfNeeded() {
    if (widget.isExpired || widget.isPaused || _liveSeconds <= 0) return;
    _ticker = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      setState(() {
        _liveSeconds = (_liveSeconds - 60).clamp(0, 86400 * 7);
        if (_liveSeconds <= 0) {
          _ticker?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final expired = widget.isExpired || _liveSeconds <= 0;

    final Color fg;
    final Color bg;
    final IconData icon;
    final String label;

    if (expired) {
      fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
      bg = const Color(0xFFFEE2E2).withValues(alpha: isDark ? 0.18 : 0.90);
      icon = Icons.timer_off_outlined;
      label = 'Hangus / Expired (24j)';
    } else if (_liveSeconds < 3600) {
      final m = (_liveSeconds / 60).ceil();
      fg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
      bg = const Color(0xFFFEE2E2).withValues(alpha: isDark ? 0.18 : 0.90);
      icon = Icons.warning_amber_rounded;
      label = 'Sisa $m mnt${widget.isPaused ? " (dijeda)" : ""}';
    } else if (_liveSeconds < 6 * 3600) {
      final h = _liveSeconds ~/ 3600;
      final m = (_liveSeconds % 3600) ~/ 60;
      fg = isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
      bg = const Color(0xFFFEF3C7).withValues(alpha: isDark ? 0.18 : 0.90);
      icon = Icons.hourglass_bottom_rounded;
      label = 'Sisa ${h}j ${m}m${widget.isPaused ? " (dijeda)" : ""}';
    } else {
      final h = _liveSeconds ~/ 3600;
      final m = (_liveSeconds % 3600) ~/ 60;
      fg = isDark ? const Color(0xFF5EEAD4) : const Color(0xFF006B64);
      bg = const Color(0xFFCCFBF1).withValues(alpha: isDark ? 0.18 : 0.85);
      icon = Icons.schedule_rounded;
      label = 'Sisa ${h}j ${m}m${widget.isPaused ? " (dijeda)" : ""}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
