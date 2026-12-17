import 'package:flutter/material.dart';

/// Mengekstrak label status teks yang aman dari berbagai bentuk respons API
/// (String biasa maupun nested Eloquent Map seperti `{id: 1, status: "Open", ...}`),
/// sehingga field internal database tidak pernah bocor ke UI.
String extractStatusLabel(dynamic raw, {String fallback = ''}) {
  if (raw == null) return fallback;
  if (raw is Map) {
    for (final key in const ['status', 'name', 'nama', 'nama_status', 'label']) {
      final candidate = raw[key];
      if (candidate != null && candidate is! Map && candidate is! List) {
        final text = candidate.toString().trim();
        if (text.isNotEmpty && text.toLowerCase() != 'null') return text;
      }
    }
    return fallback;
  }
  final text = raw.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') return fallback;
  if (text.startsWith('{') && text.endsWith('}')) {
    final match = RegExp(
      r'(?:status|name|nama|nama_status)\s*:\s*([^,}]+)',
      caseSensitive: false,
    ).firstMatch(text);
    final extracted = match?.group(1)?.trim() ?? '';
    return extracted.isNotEmpty ? extracted : fallback;
  }
  return text;
}

/// Badge status tiket terpadu (AntiSlopUI compliant):
/// - Selalu menyertakan ikon semantik + label teks (tidak pernah warna saja).
/// - Rasio kontras terverifikasi WCAG AA (>= 4.5:1) untuk Light & Dark mode.
/// - Bebas warna ungu/violet non-brand; mengikuti palet klinis Kemenkes/RSAB.
class TicketStatusBadge extends StatelessWidget {
  const TicketStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanLabel = extractStatusLabel(status, fallback: '-');
    final lower = cleanLabel.toLowerCase();

    final (IconData icon, Color lightBg, Color lightFg, Color darkBg, Color darkFg) =
        switch (lower) {
      'selesai' ||
      'selesai by user' ||
      'selesai oleh user' ||
      'sudah dinilai' => (
          Icons.check_circle_outline_rounded,
          const Color(0xFFDCFCE7),
          const Color(0xFF15803D),
          const Color(0xFF14532D).withValues(alpha: 0.55),
          const Color(0xFF86EFAC),
        ),
      'selesai tl' || 'menunggu ulasan' || 'menunggu rating' => (
          Icons.fact_check_outlined,
          const Color(0xFFCCFBF1),
          const Color(0xFF0F766E),
          const Color(0xFF134E4A).withValues(alpha: 0.55),
          const Color(0xFF5EEAD4),
        ),
      'ditugaskan' => (
          Icons.assignment_ind_outlined,
          const Color(0xFFE0F2FE),
          const Color(0xFF0E7490),
          const Color(0xFF164E63).withValues(alpha: 0.55),
          const Color(0xFF67E8F9),
        ),
      'proses' || 'diproses' => (
          Icons.sync_rounded,
          const Color(0xFFE0F2FE),
          const Color(0xFF0369A1),
          const Color(0xFF0C4A6E).withValues(alpha: 0.55),
          const Color(0xFF7DD3FC),
        ),
      'pending' || 'belum ditutup' => (
          Icons.pause_circle_outline_rounded,
          const Color(0xFFFEF3C7),
          const Color(0xFF92400E),
          const Color(0xFF78350F).withValues(alpha: 0.55),
          const Color(0xFFFDE68A),
        ),
      'batal' || 'dibatalkan' || 'ditolak' => (
          Icons.cancel_outlined,
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
          const Color(0xFF7F1D1D).withValues(alpha: 0.55),
          const Color(0xFFFCA5A5),
        ),
      _ when lower.contains('hangus') || lower.contains('expired') => (
          Icons.timer_off_outlined,
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
          const Color(0xFF7F1D1D).withValues(alpha: 0.55),
          const Color(0xFFFCA5A5),
        ),
      _ => (
          Icons.schedule_rounded,
          const Color(0xFFF1F5F9),
          const Color(0xFF334155),
          const Color(0xFF1E293B).withValues(alpha: 0.72),
          const Color(0xFFCBD5E1),
        ),
    };

    final bg = isDark ? darkBg : lightBg;
    final fg = isDark ? darkFg : lightFg;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: fg.withValues(alpha: isDark ? 0.30 : 0.22),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 13, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              cleanLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10.5 : 11,
                fontWeight: FontWeight.w700,
                color: fg,
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge prioritas tiket dengan ikon semantik + kontras WCAG AA.
class TicketPriorityBadge extends StatelessWidget {
  const TicketPriorityBadge({
    super.key,
    required this.priority,
  });

  final String priority;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lower = priority.trim().toLowerCase();

    final (IconData icon, Color lightBg, Color lightFg, Color darkBg, Color darkFg) =
        switch (lower) {
      'urgent' || 'kritis' => (
          Icons.priority_high_rounded,
          const Color(0xFFFEE2E2),
          const Color(0xFFB91C1C),
          const Color(0xFF7F1D1D).withValues(alpha: 0.55),
          const Color(0xFFFCA5A5),
        ),
      'tinggi' => (
          Icons.arrow_upward_rounded,
          const Color(0xFFFEF3C7),
          const Color(0xFF92400E),
          const Color(0xFF78350F).withValues(alpha: 0.55),
          const Color(0xFFFDE68A),
        ),
      _ => (
          Icons.horizontal_rule_rounded,
          const Color(0xFFE0F2FE),
          const Color(0xFF0369A1),
          const Color(0xFF0C4A6E).withValues(alpha: 0.55),
          const Color(0xFF7DD3FC),
        ),
    };

    final bg = isDark ? darkBg : lightBg;
    final fg = isDark ? darkFg : lightFg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: fg.withValues(alpha: isDark ? 0.30 : 0.22),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 3),
          Text(
            priority.trim().isEmpty ? 'Normal' : priority.trim(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}
