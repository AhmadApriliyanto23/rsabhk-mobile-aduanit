import 'package:flutter/material.dart';

import 'package:req_rsab/core/ui/components/components.dart';

const Color _kAccentTeal = Color(0xFF00796B);
const Color _kNavyText = Color(0xFF041434);

/// Modal bottom sheet solid, responsif, dan berkontras tinggi
/// untuk melihat detail lengkap tiket komplain dari sisi Teknisi IT.
Future<void> showTeknisiTicketDetailSheet(
  BuildContext context, {
  required Map<String, dynamic> ticket,
  VoidCallback? onViewPendingTxt,
  Widget? actionBar,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final media = MediaQuery.of(sheetCtx);
      final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
      final surface = isDark ? const Color(0xFF0F1E2E) : Colors.white;
      final textPrimary = isDark ? Colors.white : _kNavyText;
      final textMuted =
          isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
      final cardBg =
          isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
      final border =
          isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

      String pickText(List<String> keys, [String fallback = '']) {
        for (final k in keys) {
          final v = ticket[k];
          if (v == null) continue;
          final s = v is Map
              ? (v['status'] ?? v['name'] ?? v['nama'] ?? v['nama_status'] ?? '')
                  .toString()
                  .trim()
              : v.toString().trim();
          if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
        }
        return fallback;
      }

      String resolveStatus() {
        final sid = int.tryParse('${ticket['status_id']}');
        if (sid == 4) {
          final isRated = (num.tryParse('${ticket['my_rating'] ?? ticket['rating']}') ?? 0) > 0 ||
              (ticket['ulasan_at']?.toString().trim().isNotEmpty ?? false);
          return isRated ? 'Selesai' : 'Menunggu Rating';
        }
        if (sid == 7) return 'Selesai oleh User';
        final direct = pickText(const ['display_status', 'status', 'status_name']);
        if (direct.isNotEmpty) return direct;
        return switch (sid) {
          1 => 'Dibuat',
          2 => 'Proses',
          3 => 'Pending',
          5 => 'Dibatalkan',
          6 => 'Hangus',
          8 => 'Ditugaskan',
          _ => '-',
        };
      }

      final ticketNo = pickText(const ['ticket_no', 'no_tiket'], '-');
      final status = resolveStatus();
      final judul = pickText(
        const ['kerusakan', 'judul', 'permintaan'],
        'Tiket Komplain IT',
      );
      final keterangan = pickText(
        const ['keterangan', 'keterangan_komplain'],
      );
      final unit = pickText(const ['unit_kerja', 'unit_kerja_internal'], '-');
      final pelapor = pickText(const ['pic', 'pelapor'], '-');
      final phone = pickText(
        const ['no_telepon', 'no_telpon', 'telephone', 'telepon', 'no_hp'],
        '-',
      );
      final ext = pickText(const ['extension']);
      final phoneDisplay = ext.isNotEmpty ? '$phone (Ext. $ext)' : phone;
      final createdAt = pickText(const ['created_at', 'tanggal'], '-');
      final pendingNote = pickText(
        const ['pending_note', 'keterangan_pending'],
      );
      final pendingBy = pickText(const ['pending_note_by'], 'Teknisi IT');
      final processNote = pickText(
        const ['process_note', 'keterangan_proses'],
      );
      final completedBy = pickText(const ['completed_by']);
      final remaining = (ticket['remaining_seconds'] as num?)?.toInt() ?? 0;
      final isExpired = ticket['is_expired'] == true;
      final isPaused = ticket['is_timer_paused'] == true;
      final statusLower = status.toLowerCase();
      final isTerminal = statusLower.contains('selesai') ||
          statusLower.contains('batal') ||
          statusLower.contains('hangus') ||
          statusLower.contains('expired');

      final rawTeknisi = ticket['teknisi'];
      final teknisiList = rawTeknisi is List
          ? rawTeknisi
              .map(
                (e) => e is Map
                    ? (e['name'] ?? e['nama'] ?? '').toString().trim()
                    : e.toString().trim(),
              )
              .where((n) => n.isNotEmpty)
              .toList()
          : (rawTeknisi?.toString().trim().isNotEmpty == true
              ? rawTeknisi
                  .toString()
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toList()
              : const <String>[]);

      final rating = (ticket['my_rating'] ?? ticket['rating']) as num?;
      final ulasanKategori =
          (ticket['my_ulasan_kategori'] ?? ticket['ulasan_kategori'])
                  ?.toString() ??
              '';
      final ulasan =
          (ticket['my_ulasan'] ?? ticket['ulasan'])?.toString() ?? '';

      final Color statusColor = statusLower.contains('selesai')
          ? const Color(0xFF15803D)
          : (statusLower.contains('pending')
              ? const Color(0xFFD97706)
              : (statusLower.contains('hangus') ||
                      statusLower.contains('expired') ||
                      statusLower.contains('batal')
                  ? const Color(0xFFDC2626)
                  : _kAccentTeal));

      Widget infoItem(String label, String value, IconData icon) => Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 16, color: _kAccentTeal),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

      return Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: media.size.height * 0.88,
          ),
          child: Material(
            color: surface,
            elevation: 16,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                // Sticky Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.confirmation_number_outlined,
                          color: statusColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Detail Tiket #$ticketNo',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TicketStatusBadge(
                                  status: status,
                                  compact: true,
                                ),
                                if (!isTerminal &&
                                    (remaining > 0 || isExpired || isPaused))
                                  TicketCountdownBadge(
                                    remainingSeconds: remaining,
                                    isExpired: isExpired,
                                    isPaused: isPaused,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: () => Navigator.pop(sheetCtx),
                        icon: Icon(Icons.close_rounded, color: textMuted),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: border),
                // Scrollable Detail Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 400;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'IDENTITAS PELAPOR',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: _kAccentTeal,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (wide) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: infoItem(
                                      'Unit Kerja',
                                      unit,
                                      Icons.apartment_rounded,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: infoItem(
                                      'Pelapor / PIC',
                                      pelapor,
                                      Icons.person_outline_rounded,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: infoItem(
                                      'Kontak',
                                      phoneDisplay,
                                      Icons.phone_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: infoItem(
                                      'Waktu Laporan',
                                      createdAt,
                                      Icons.schedule_rounded,
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              infoItem(
                                'Unit Kerja',
                                unit,
                                Icons.apartment_rounded,
                              ),
                              const SizedBox(height: 8),
                              infoItem(
                                'Pelapor / PIC',
                                pelapor,
                                Icons.person_outline_rounded,
                              ),
                              const SizedBox(height: 8),
                              infoItem(
                                'Kontak',
                                phoneDisplay,
                                Icons.phone_outlined,
                              ),
                              const SizedBox(height: 8),
                              infoItem(
                                'Waktu Laporan',
                                createdAt,
                                Icons.schedule_rounded,
                              ),
                            ],
                            const SizedBox(height: 18),
                            Text(
                              'DETAIL KENDALA',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: _kAccentTeal,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    judul,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: textPrimary,
                                    ),
                                  ),
                                  if (keterangan.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    SelectableText(
                                      keterangan,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: textMuted,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'PENANGANAN & TIM TEKNISI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: _kAccentTeal,
                              ),
                            ),
                            const SizedBox(height: 8),
                            infoItem(
                              'Teknisi Ditugaskan',
                              teknisiList.isEmpty
                                  ? 'Belum ada teknisi'
                                  : teknisiList.join(', '),
                              Icons.engineering_outlined,
                            ),
                            if (completedBy.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              infoItem(
                                'Diselesaikan Oleh',
                                completedBy,
                                Icons.task_alt_rounded,
                              ),
                            ],
                            if (processNote.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              infoItem(
                                'Catatan Proses',
                                processNote,
                                Icons.notes_rounded,
                              ),
                            ],
                            if (pendingNote.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD97706)
                                      .withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFD97706)
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.pause_circle_outline_rounded,
                                          size: 16,
                                          color: Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            'Catatan Kendala ($pendingBy)',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFB45309),
                                            ),
                                          ),
                                        ),
                                        if (onViewPendingTxt != null)
                                          TextButton.icon(
                                            onPressed: () {
                                              Navigator.pop(sheetCtx);
                                              onViewPendingTxt();
                                            },
                                            style: TextButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            icon: const Icon(
                                              Icons.description_outlined,
                                              size: 15,
                                            ),
                                            label: const Text('Buka .txt'),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      pendingNote,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: textPrimary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (rating != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF3C7)
                                      .withValues(alpha: isDark ? 0.16 : 0.9),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 18,
                                          color: Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            'Rating: $rating/5${ulasanKategori.isEmpty ? '' : ' • $ulasanKategori'}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: isDark
                                                  ? const Color(0xFFFDE68A)
                                                  : const Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (ulasan.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '"$ulasan"',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontStyle: FontStyle.italic,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ),
                // Sticky Footer
                Divider(height: 1, color: border),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: actionBar ??
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              backgroundColor: _kAccentTeal,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Tutup',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
