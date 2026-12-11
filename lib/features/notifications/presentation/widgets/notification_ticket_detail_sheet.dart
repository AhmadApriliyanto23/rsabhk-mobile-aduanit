import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/services/api_service.dart';

/// Mengekstrak nomor tiket dari payload notifikasi (`ticket_no`, atau fallback `#A00000001`).
String extractNotificationTicketNo(Map<String, dynamic> notification) {
  final direct = notification['ticket_no']?.toString().trim() ?? '';
  if (direct.isNotEmpty) return direct;

  final combined =
      '${notification['title'] ?? ''} ${notification['body'] ?? ''}';
  final match = RegExp(r'#([A-Za-z]\d{3,})').firstMatch(combined);
  return match?.group(1) ?? '';
}

/// Membuka bottom sheet detail tiket langsung dari item notifikasi yang diketuk.
/// Memuat data live terbaru (detail + timeline riwayat) dari server RSAB.
Future<void> showNotificationTicketDetailSheet(
  BuildContext context, {
  required Map<String, dynamic> notification,
  String? primaryActionLabel,
  VoidCallback? onPrimaryAction,
}) async {
  final ticketNo = extractNotificationTicketNo(notification);
  if (ticketNo.isEmpty) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NotificationTicketDetailSheet(
      notification: notification,
      ticketNo: ticketNo,
      primaryActionLabel: primaryActionLabel,
      onPrimaryAction: onPrimaryAction,
    ),
  );
}

class _NotificationTicketDetailSheet extends ConsumerStatefulWidget {
  const _NotificationTicketDetailSheet({
    required this.notification,
    required this.ticketNo,
    this.primaryActionLabel,
    this.onPrimaryAction,
  });

  final Map<String, dynamic> notification;
  final String ticketNo;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;

  @override
  ConsumerState<_NotificationTicketDetailSheet> createState() =>
      _NotificationTicketDetailSheetState();
}

class _NotificationTicketDetailSheetState
    extends ConsumerState<_NotificationTicketDetailSheet> {
  bool _isLoading = true;
  String? _error;
  TicketDetail? _ticketDetail;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final api = ref.read(apiServiceProvider);
    final jenis =
        widget.notification['ticket_jenis']?.toString().trim().toLowerCase() ??
            '';
    final isPermintaan = jenis.contains('permintaan');
    final isKomplain = jenis.contains('komplain');

    try {
      TicketDetail result;
      if (isPermintaan) {
        result = await api.getPermintaanStatus(widget.ticketNo);
      } else if (isKomplain) {
        result = await api.getKomplainStatus(widget.ticketNo);
      } else {
        try {
          result = await api.getKomplainStatus(widget.ticketNo);
        } catch (_) {
          result = await api.getPermintaanStatus(widget.ticketNo);
        }
      }
      if (!mounted) return;
      setState(() {
        _ticketDetail = result;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.statusCode == 404
            ? 'Tiket #${widget.ticketNo} sudah tidak tersedia atau telah dihapus.'
            : 'Detail tiket #${widget.ticketNo} belum dapat dimuat: ${e.message}';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Detail tiket #${widget.ticketNo} belum dapat dimuat: $e';
        _isLoading = false;
      });
    }
  }

  String _pick(Map<String, dynamic> m, List<String> keys, [String fb = '-']) {
    for (final k in keys) {
      final v = m[k]?.toString().trim();
      if (v != null && v.isNotEmpty && v != 'null') return v;
    }
    return fb;
  }

  String _formatDateTime(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    if (s.isEmpty || s == 'null') return '-';
    final dt = DateTime.tryParse(s)?.toLocal();
    if (dt == null) return s;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${formatIndonesianDate(dt)}, $hh:$mm WIB';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final surface = isDark ? const Color(0xFF0F1E2E) : Colors.white;
    final cardBg = isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
    final textPrimary = isDark ? Colors.white : DashboardV2Tokens.textPrimary;
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    final detail = _ticketDetail?.detail ?? const <String, dynamic>{};
    final history = _ticketDetail?.history ?? const <Map<String, dynamic>>[];
    final notifTitle =
        widget.notification['title']?.toString().trim() ?? 'Notifikasi Tiket';
    final notifBody = widget.notification['body']?.toString().trim() ?? '';

    final status = _pick(detail, ['status', 'status_name'], '');
    final judul = _pick(
      detail,
      ['kerusakan', 'permintaan', 'judul'],
      'Tiket Layanan IT',
    );
    final keterangan = _pick(detail, ['keterangan'], '');
    final unit = _pick(detail, ['unit_kerja', 'ruangan']);
    final ruangan = _pick(detail, ['ruangan'], '');
    final pelapor = _pick(detail, ['pic', 'nama_pemohon', 'pelapor']);
    final phone = _pick(detail, ['no_telepon', 'no_telpon'], '-');
    final ext = _pick(detail, ['extension'], '');
    final phoneDisplay = ext.isNotEmpty ? '$phone (Ext. $ext)' : phone;
    final createdAt = _formatDateTime(detail['created_at']);
    final pendingNote = _pick(detail, ['pending_note', 'keterangan_pending'], '');
    final rating = (detail['rating'] as num?)?.toInt();
    final ulasanKategori = _pick(detail, ['ulasan_kategori'], '');
    final ulasan = _pick(detail, ['ulasan'], '');

    final teknisiNames = (detail['teknisi'] as List? ?? const [])
        .map((e) => e is Map ? (e['name']?.toString() ?? '') : e.toString())
        .where((n) => n.trim().isNotEmpty)
        .toList();

    final remaining = (detail['remaining_seconds'] as num?)?.toInt() ?? 0;
    final isExpired = detail['is_expired'] == true;
    final isPaused = detail['is_timer_paused'] == true;
    final statusLower = status.toLowerCase();
    final isTerminal = statusLower.contains('selesai') ||
        statusLower.contains('batal') ||
        statusLower.contains('hangus') ||
        statusLower.contains('expired');

    Widget infoTile(String label, String value, IconData icon) => Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Detail Tiket #${widget.ticketNo}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      if (status.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        TicketStatusBadge(status: status, compact: true),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: textMuted),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: border),

          // Body
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ringkasan notifikasi pemicu
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.14 : 0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                          color: accent,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notifTitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: textPrimary,
                                ),
                              ),
                              if (notifBody.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  notifBody,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    color: textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_isLoading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: CircularProgressIndicator(color: accent),
                      ),
                    )
                  else if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: textMuted,
                            size: 28,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: textMuted),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    if (!isTerminal && (remaining > 0 || isExpired || isPaused))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TicketCountdownBadge(
                            remainingSeconds: remaining,
                            isExpired: isExpired,
                            isPaused: isPaused,
                          ),
                        ),
                      ),
                    infoTile(
                      'Judul / Keluhan',
                      judul,
                      Icons.assignment_outlined,
                    ),
                    if (keterangan.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      infoTile(
                        'Uraian / Keterangan',
                        keterangan,
                        Icons.description_outlined,
                      ),
                    ],
                    const SizedBox(height: 8),
                    infoTile(
                      'Unit Kerja',
                      ruangan.isNotEmpty && ruangan != unit
                          ? '$unit • $ruangan'
                          : unit,
                      Icons.local_hospital_outlined,
                    ),
                    const SizedBox(height: 8),
                    infoTile(
                      'Pelapor & Kontak',
                      '$pelapor • $phoneDisplay',
                      Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 8),
                    infoTile(
                      'Waktu Laporan',
                      createdAt,
                      Icons.schedule_rounded,
                    ),
                    if (teknisiNames.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      infoTile(
                        'Teknisi IT Bertugas',
                        teknisiNames.join(', '),
                        Icons.engineering_outlined,
                      ),
                    ],
                    if (pendingNote.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      infoTile(
                        'Catatan Pending / Kendala',
                        pendingNote,
                        Icons.pause_circle_outline_rounded,
                      ),
                    ],
                    if (rating != null && rating > 0) ...[
                      const SizedBox(height: 8),
                      infoTile(
                        'Penilaian Layanan',
                        '$rating / 5 Bintang'
                            '${ulasanKategori.isNotEmpty ? ' • $ulasanKategori' : ''}'
                            '${ulasan.isNotEmpty ? '\n"$ulasan"' : ''}',
                        Icons.star_rounded,
                      ),
                    ],
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Riwayat Progres (${history.length})',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final h in history)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _pick(
                                        h,
                                        ['status', 'status_name'],
                                        'Update Progres',
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _formatDateTime(h['created_at']),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              if (_pick(h, ['keterangan'], '').isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  _pick(h, ['keterangan'], ''),
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.35,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ],
                ],
              ),
            ),
          ),

          // Footer Actions
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                if (widget.onPrimaryAction != null &&
                    widget.primaryActionLabel != null) ...[
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.open_in_new_rounded,
                      label: widget.primaryActionLabel!,
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onPrimaryAction!();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  flex: widget.onPrimaryAction != null ? 0 : 1,
                  child: GlassButton(
                    variant: GlassButtonVariant.glass,
                    label: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
