import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/config/feature_flags.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/features/teknisi/presentation/widgets/teknisi_ticket_detail_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

/// Helpdesk v3 Tahap 3 — Antrean & tiket aktif Teknisi IT.
class AntreanTeknisiPage extends StatelessWidget {
  const AntreanTeknisiPage({super.key, this.embedded = false});

  /// Jika true, dirender di dalam tab HomePage Teknisi agar bottom bar tetap tampil.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(child: _AntreanTeknisiView(embedded: embedded));
  }
}

class _AntreanTeknisiView extends ConsumerStatefulWidget {
  const _AntreanTeknisiView({required this.embedded});

  final bool embedded;

  @override
  ConsumerState<_AntreanTeknisiView> createState() =>
      _AntreanTeknisiViewState();
}

class _AntreanTeknisiViewState extends ConsumerState<_AntreanTeknisiView> {
  // 0: Ditugaskan (belum Mulai Proses), 1: Antrean tersedia, 2: Tiket saya (aktif), 3: Tim aktif (join)
  int _tabIndex = 0;
  bool _isLoading = true;
  String? _error;
  TechnicianQueueResult? _result;
  String? _busyKey;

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
    try {
      final result = await ref.read(apiServiceProvider).getTechnicianQueue();
      if (!mounted) return;
      final isFirstLoad = _result == null;
      setState(() {
        _result = result;
        if (isFirstLoad &&
            _tabIndex == 0 &&
            result.assigned.isEmpty &&
            result.available.isNotEmpty) {
          _tabIndex = 1;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat antrean teknisi: $e';
        _isLoading = false;
      });
    }
  }

  String _ticketKey(Map<String, dynamic> ticket) =>
      ticket['key']?.toString() ?? 'komplain-${ticket['id']}';

  Future<void> _runAction({
    required String key,
    required String successMessage,
    required Future<void> Function() action,
  }) async {
    setState(() => _busyKey = key);
    try {
      await action();
      if (!mounted) return;
      // Refresh dulu: jangan tampilkan "berhasil" bila daftar gagal dimuat.
      await _load();
      if (!mounted) return;
      if (_error != null) {
        showGlassSnackBar(
          context,
          message: 'Aksi berhasil, tetapi daftar gagal dimuat: $_error',
          icon: Icons.error_outline_rounded,
        );
        return;
      }
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: successMessage,
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiException ? e.message : '$e';
      showGlassSnackBar(
        context,
        message: 'Aksi gagal: $message',
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final confirmed = await showGlassDialog<bool>(
      context: context,
      title: Text(title),
      content: Text(message),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context, false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () => Navigator.pop(context, true),
            label: confirmLabel,
          ),
        ),
      ],
    );
    return confirmed ?? false;
  }

  Future<String?> _askNote({
    required String title,
    required String hint,
    required String label,
    int minLength = 5,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _NoteInputDialog(
        title: title,
        hint: hint,
        label: label,
        minLength: minLength,
      ),
    );
  }

  Future<void> _startProcess(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final assignId = (ticket['my_assign_id'] as num?)?.toInt();
    final confirmed = await _confirm(
      title: 'Mulai Proses #$no',
      message:
          'Apakah Anda yakin memproses tiket ini? Perhitungan KPI < 15 menit akan berjalan!',
      confirmLabel: 'Mulai Proses',
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no mulai diproses. Timer KPI berjalan.',
      action: () => ref
          .read(apiServiceProvider)
          .startProcessKomplain(no, assignId: assignId)
          .then((_) {}),
    );
  }

  Future<void> _claim(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final komplainId = int.tryParse('${ticket['komplain_id'] ?? ticket['id']}');
    final uid = ref.read(authSessionProvider).userId;
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no berhasil diklaim.',
      action: () => ref
          .read(apiServiceProvider)
          .claimKomplain(
            no,
            komplainId: komplainId,
            userId: uid > 0 ? uid : null,
          )
          .then((_) {}),
    );
  }

  Future<void> _join(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final komplainId = int.tryParse('${ticket['komplain_id'] ?? ticket['id']}');
    final statusId = int.tryParse('${ticket['status_id']}');
    final uid = ref.read(authSessionProvider).userId;
    final existingIds = <int>{
      for (final rawId in (ticket['assigned_teknisi_ids'] as List? ?? const []))
        if ((int.tryParse('$rawId') ?? 0) > 0) int.parse('$rawId'),
      for (final rec in (ticket['assign_records'] as List? ?? const []))
        if (rec is Map &&
            (int.tryParse('${rec['user_id'] ?? rec['id']}') ?? 0) > 0)
          int.parse('${rec['user_id'] ?? rec['id']}'),
    }.toList();
    await _runAction(
      key: _ticketKey(ticket),
      successMessage:
          'Anda bergabung menangani tiket #$no (tercatat untuk evaluasi rating 10 menit).',
      action: () => ref
          .read(apiServiceProvider)
          .joinKomplain(
            no,
            komplainId: komplainId,
            userId: uid > 0 ? uid : null,
            currentStatusId: statusId,
            existingAssignIds: existingIds,
          )
          .then((_) {}),
    );
  }

  Future<void> _viewPendingNoteTxt(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    try {
      final data = await ref.read(apiServiceProvider).getPendingNoteTxt(no);
      if (!mounted) return;
      final content = data['content']?.toString() ?? '-';
      final filename = data['filename']?.toString() ?? 'catatan-$no.txt';
      await showGlassDialog<void>(
        context: context,
        title: Text(filename),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
            ),
          ),
        ),
        actions: [
          GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () => Navigator.pop(context),
            label: 'Tutup',
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal membuka catatan teks: $e',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _pending(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final note = await _askNote(
      title: 'Tandai Pending #$no',
      hint: 'Contoh: Menunggu suku cadang dari gudang',
      label: 'Catatan kendala',
    );
    if (note == null || !mounted) return;
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no berstatus Pending. Timer 24 jam dijeda.',
      action: () => ref
          .read(apiServiceProvider)
          .submitAdminPendingNote(ticketNo: no, catatan: note)
          .then((_) {}),
    );
  }

  Future<void> _resume(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final note = await _askNote(
      title: 'Lanjutkan Tiket #$no',
      hint: 'Catatan opsional saat melanjutkan pekerjaan',
      label: 'Catatan lanjutan',
      minLength: 0,
    );
    if (note == null || !mounted) return;
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no dilanjutkan.',
      action: () => ref
          .read(apiServiceProvider)
          .resumeKomplain(no, catatan: note)
          .then((_) {}),
    );
  }

  Future<void> _complete(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final confirmed = await _confirm(
      title: 'Selesaikan Tiket #$no',
      message: 'Pastikan kendala user benar-benar selesai ditangani. '
          'Tiket akan menunggu ulasan pelapor.',
      confirmLabel: 'Selesai',
    );
    if (!confirmed || !mounted) return;
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no selesai ditindaklanjuti.',
      action: () => ref
          .read(apiServiceProvider)
          .completeAdminKomplain(ticketNo: no)
          .then((_) {}),
    );
  }

  Future<void> _cancel(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    final reason = await _askNote(
      title: 'Batalkan Tiket #$no',
      hint: 'Contoh: Tiket duplikat',
      label: 'Alasan pembatalan',
    );
    if (reason == null || !mounted) return;
    final confirmed = await showGlassDialog<bool>(
      context: context,
      title: const Text('Konfirmasi Pembatalan'),
      content: Text(
        'Apakah Anda yakin ingin membatalkan tiket #$no? '
        'Tindakan ini tidak dapat dibatalkan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Kembali'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Ya, Batalkan'),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no dibatalkan.',
      action: () => ref
          .read(apiServiceProvider)
          .cancelKomplain(no, alasan: reason)
          .then((_) {}),
    );
  }

  void _openTicketDetail(
    Map<String, dynamic> ticket, {
    bool isAssigned = false,
    required bool isAvailable,
    required bool isTeamActive,
  }) {
    final isExpired = ticket['is_expired'] == true;
    final isPending = ticket['status_id'] == 3 ||
        ticket['status']?.toString().toLowerCase().contains('pending') == true;
    final hasPendingNote =
        (ticket['pending_note']?.toString() ?? '').trim().isNotEmpty;

    showTeknisiTicketDetailSheet(
      context,
      ticket: ticket,
      onViewPendingTxt: (FeatureFlags.enablePendingNoteTxt && hasPendingNote)
          ? () => _viewPendingNoteTxt(ticket)
          : null,
      actionBar: isExpired
          ? null
          : isAssigned
              ? SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _startProcess(ticket);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: const Color(0xFF0E7490),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.play_arrow_rounded,
                      size: 20,
                    ),
                    label: const Text(
                      'Mulai Proses Tiket',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                )
              : isAvailable
              ? SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _claim(ticket);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: const Color(0xFF00796B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.assignment_turned_in_outlined,
                      size: 19,
                    ),
                    label: const Text(
                      'Klaim Tiket Sekarang',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                )
              : isTeamActive
                  ? SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _join(ticket);
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: const Color(0xFF00796B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.group_add_rounded, size: 19),
                        label: const Text(
                          'Gabung Tangani Tiket',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              if (isPending) {
                                _resume(ticket);
                              } else {
                                _pending(ticket);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(isPending ? 'Lanjutkan' : 'Pending'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _complete(ticket);
                            },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              backgroundColor: const Color(0xFF00796B),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Selesai',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }

  Widget _buildCard(
    Map<String, dynamic> ticket, {
    bool isAssigned = false,
    required bool isAvailable,
    bool isTeamActive = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final key = _ticketKey(ticket);
    final busy = _busyKey == key;
    final isPending = ticket['status_id'] == 3 ||
        ticket['status']?.toString().toLowerCase().contains('pending') == true;
    final isExpired = ticket['is_expired'] == true;
    final paused = ticket['is_timer_paused'] == true;
    final remaining = (ticket['remaining_seconds'] as num?)?.toInt() ?? 0;
    final statusLabel =
        ticket['display_status']?.toString().trim().isNotEmpty == true
            ? ticket['display_status'].toString()
            : (ticket['status']?.toString() ?? '-');

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => _openTicketDetail(
        ticket,
        isAssigned: isAssigned,
        isAvailable: isAvailable,
        isTeamActive: isTeamActive,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isAssigned
                    ? Icons.assignment_ind_outlined
                    : isAvailable
                        ? Icons.assignment_add
                        : isTeamActive
                            ? Icons.group_add_outlined
                            : Icons.build_outlined,
                size: 18,
                color: DashboardV2Tokens.primaryIcon(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '#${ticket['ticket_no'] ?? '-'}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                  ),
                ),
              ),
              TicketStatusBadge(
                status: statusLabel,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            (ticket['kerusakan'] ?? ticket['permintaan'] ?? 'Tiket IT')
                .toString(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
            ),
          ),
          if ((ticket['keterangan']?.toString() ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              ticket['keterangan'].toString().trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: DashboardV2Tokens.subtitleText(context),
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Unit: ${ticket['unit_kerja'] ?? '-'} • ${ticket['pic'] ?? '-'}',
                style: TextStyle(
                  fontSize: 12,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              TicketCountdownBadge(
                remainingSeconds: remaining,
                isExpired: isExpired,
                isPaused: paused,
              ),
            ],
          ),
          if ((ticket['pending_note']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Catatan Kendala (${ticket['pending_note_by'] ?? 'Teknisi'}): ${ticket['pending_note']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ),
                if (FeatureFlags.enablePendingNoteTxt)
                  TextButton.icon(
                    onPressed: () => _viewPendingNoteTxt(ticket),
                    icon: const Icon(Icons.description_outlined, size: 15),
                    label: const Text('.txt', style: TextStyle(fontSize: 11.5)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (isAssigned)
            Row(
              children: [
                Expanded(
                  child: _ActionTileButton(
                    icon: Icons.info_outline_rounded,
                    label: 'Detail',
                    height: 44,
                    onPressed: () => _openTicketDetail(
                      ticket,
                      isAssigned: true,
                      isAvailable: false,
                      isTeamActive: false,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _ActionTileButton(
                    icon: Icons.play_arrow_rounded,
                    label: isExpired ? 'Hangus (24j)' : 'Mulai Proses',
                    height: 44,
                    isPrimary: true,
                    isLoading: busy,
                    onPressed:
                        busy || isExpired ? null : () => _startProcess(ticket),
                  ),
                ),
              ],
            )
          else if (isAvailable)
            Row(
              children: [
                Expanded(
                  child: _ActionTileButton(
                    icon: Icons.info_outline_rounded,
                    label: 'Detail',
                    height: 44,
                    onPressed: () => _openTicketDetail(
                      ticket,
                      isAvailable: true,
                      isTeamActive: false,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _ActionTileButton(
                    icon: Icons.handyman_rounded,
                    label: isExpired ? 'Hangus (24j)' : 'Klaim Tiket',
                    height: 44,
                    isPrimary: true,
                    isLoading: busy,
                    onPressed: busy || isExpired ? null : () => _claim(ticket),
                  ),
                ),
              ],
            )
          else if (isTeamActive)
            Row(
              children: [
                Expanded(
                  child: _ActionTileButton(
                    icon: Icons.info_outline_rounded,
                    label: 'Detail',
                    height: 44,
                    onPressed: () => _openTicketDetail(
                      ticket,
                      isAvailable: false,
                      isTeamActive: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _ActionTileButton(
                    icon: Icons.group_add_rounded,
                    label: isExpired ? 'Hangus (24j)' : 'Gabung Tangani',
                    height: 44,
                    isPrimary: true,
                    isLoading: busy,
                    onPressed: busy || isExpired ? null : () => _join(ticket),
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ActionTileButton(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Selesai',
                  height: 44,
                  isPrimary: true,
                  isLoading: busy,
                  onPressed:
                      busy || isExpired ? null : () => _complete(ticket),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _ActionTileButton(
                        icon: Icons.info_outline_rounded,
                        label: 'Detail',
                        height: 40,
                        onPressed: () => _openTicketDetail(
                          ticket,
                          isAvailable: false,
                          isTeamActive: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionTileButton(
                        icon: isPending
                            ? Icons.play_arrow_rounded
                            : Icons.pause_circle_outline_rounded,
                        label: isPending ? 'Lanjutkan' : 'Pending',
                        height: 40,
                        accentColor: isPending
                            ? const Color(0xFF00796B)
                            : const Color(0xFFD97706),
                        isLoading: busy,
                        onPressed: busy || isExpired
                            ? null
                            : () => isPending
                                ? _resume(ticket)
                                : _pending(ticket),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionTileButton(
                        icon: Icons.close_rounded,
                        label: 'Batal',
                        height: 40,
                        accentColor: const Color(0xFFDC2626),
                        isLoading: busy,
                        onPressed:
                            busy || isExpired ? null : () => _cancel(ticket),
                      ),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = _result?.summary ?? const {};
    final assigned = _result?.assigned ?? const [];
    final available = _result?.available ?? const [];
    final mine = _result?.mine ?? const [];
    final teamActive = _result?.teamActive ?? const [];
    final items = switch (_tabIndex) {
      0 => assigned,
      1 => available,
      2 => mine,
      _ => teamActive,
    };

    final content = <Widget>[
      if (widget.embedded)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Antrean Teknisi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Klaim, lihat detail, dan selesaikan komplain IT',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat Ulang',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: DashboardV2Tokens.primaryIcon(context),
                ),
                onPressed: _isLoading ? null : _load,
              ),
            ],
          ),
        ),
      // Grid KPI 2×2 responsif (4-up pada tablet) dengan tabular-nums & aksi pindah tab
      LayoutBuilder(
        builder: (context, constraints) {
          final fourCols = constraints.maxWidth >= 460;
          final cols = fourCols ? 4 : 2;
          const gap = 8.0;
          final tileW = (constraints.maxWidth - gap * (cols - 1)) / cols;
          final metrics = [
            (
              icon: Icons.assignment_ind_outlined,
              label: 'Ditugaskan',
              value: '${summary['assigned'] ?? assigned.length}',
              color: const Color(0xFF0891B2),
              tab: 0,
            ),
            (
              icon: Icons.inbox_outlined,
              label: 'Tersedia',
              value: '${summary['available'] ?? 0}',
              color: const Color(0xFF0284C7),
              tab: 1,
            ),
            (
              icon: Icons.timelapse_rounded,
              label: 'Aktif Saya',
              value: '${summary['active'] ?? 0}',
              color: const Color(0xFF00796B),
              tab: 2,
            ),
            (
              icon: Icons.pause_circle_outline,
              label: 'Pending',
              value: '${summary['pending'] ?? 0}',
              color: const Color(0xFFD97706),
              tab: 2,
            ),
          ];
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: metrics.map((m) {
              final active = _tabIndex == m.tab && m.label != 'Pending';
              return SizedBox(
                width: tileW,
                child: _SummaryChip(
                  icon: m.icon,
                  label: m.label,
                  value: m.value,
                  accentColor: m.color,
                  isSelected: active,
                  onTap: () {
                    LiquidHaptics.selection();
                    setState(() => _tabIndex = m.tab);
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
      const SizedBox(height: 14),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            GlassChip(
              label: 'Ditugaskan (${assigned.length})',
              selected: _tabIndex == 0,
              onSelected: (_) => setState(() => _tabIndex = 0),
            ),
            const SizedBox(width: 6),
            GlassChip(
              label: 'Antrean (${available.length})',
              selected: _tabIndex == 1,
              onSelected: (_) => setState(() => _tabIndex = 1),
            ),
            const SizedBox(width: 6),
            GlassChip(
              label: 'Saya (${mine.length})',
              selected: _tabIndex == 2,
              onSelected: (_) => setState(() => _tabIndex = 2),
            ),
            const SizedBox(width: 6),
            GlassChip(
              label: 'Tim (${teamActive.length})',
              selected: _tabIndex == 3,
              onSelected: (_) => setState(() => _tabIndex = 3),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (_isLoading)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(
              color: DashboardV2Tokens.primaryIcon(context),
            ),
          ),
        )
      else if (_error != null)
        GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Column(
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 36,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              const SizedBox(height: 14),
              GlassButton(
                variant: GlassButtonVariant.glass,
                icon: Icons.refresh_rounded,
                onPressed: _load,
                label: 'Coba Lagi',
              ),
            ],
          ),
        )
      else if (items.isEmpty)
        GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: DashboardV2Tokens.primaryIcon(context)
                      .withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  switch (_tabIndex) {
                    0 => Icons.assignment_turned_in_outlined,
                    1 => Icons.inbox_outlined,
                    2 => Icons.task_alt_rounded,
                    _ => Icons.groups_outlined,
                  },
                  size: 24,
                  color: DashboardV2Tokens.primaryIcon(context),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                switch (_tabIndex) {
                  0 => 'Belum Ada Penugasan Baru',
                  1 => 'Antrean Kosong',
                  2 => 'Tidak Ada Tiket Aktif',
                  _ => 'Tidak Ada Tiket Tim Aktif',
                },
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                switch (_tabIndex) {
                  0 => 'Tidak ada tiket ditugaskan yang menunggu Mulai Proses.',
                  1 => 'Tidak ada tiket menunggu klaim.',
                  2 => 'Belum ada tiket aktif yang sedang Anda proses.',
                  _ => 'Tidak ada tiket tim lain yang dapat diikuti saat ini.',
                },
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              const SizedBox(height: 14),
              GlassButton(
                variant: GlassButtonVariant.glass,
                icon: Icons.refresh_rounded,
                onPressed: _load,
                label: 'Muat Ulang',
              ),
            ],
          ),
        )
      else
        for (int i = 0; i < items.length; i++)
          LiquidStaggeredEntrance(
            index: i.clamp(0, 4),
            child: _buildCard(
              items[i],
              isAssigned: _tabIndex == 0,
              isAvailable: _tabIndex == 1,
              isTeamActive: _tabIndex == 3,
            ),
          ),
    ];

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: content,
      );
    }

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Antrean Teknisi'),
        subtitle: const Text('Klaim, proses, dan selesaikan tiket IT'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _isLoading ? null : _load,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    this.accentColor,
    this.isSelected = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? accentColor;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = accentColor ?? DashboardV2Tokens.primaryIcon(context);
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(16),
      borderColor: isSelected
          ? accent.withValues(alpha: isDark ? 0.55 : 0.45)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: DashboardV2Tokens.subtitleText(context),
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

class _ActionTileButton extends StatelessWidget {
  const _ActionTileButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.height = 42,
    this.isPrimary = false,
    this.isLoading = false,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double height;
  final bool isPrimary;
  final bool isLoading;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTeal = isDark
        ? const Color(0xFF0D9488)
        : const Color(0xFF00695C);
    final semanticColor = accentColor ??
        (isDark ? const Color(0xFF5EEAD4) : const Color(0xFF00695C));

    final child = isLoading
        ? SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: isPrimary ? Colors.white : semanticColor,
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: isPrimary ? 17 : 15),
                const SizedBox(width: 5),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: isPrimary ? 13.5 : 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          );

    if (isPrimary) {
      return SizedBox(
        height: height,
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: primaryTeal,
            foregroundColor: Colors.white,
            disabledBackgroundColor: primaryTeal.withValues(alpha: 0.35),
            disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: child,
        ),
      );
    }

    final bgColor = accentColor != null
        ? semanticColor.withValues(alpha: isDark ? 0.14 : 0.08)
        : (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.88));
    final borderColor = accentColor != null
        ? semanticColor.withValues(alpha: isDark ? 0.38 : 0.28)
        : (isDark
            ? Colors.white.withValues(alpha: 0.16)
            : const Color(0xFFCCE0DC));

    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: semanticColor,
          disabledForegroundColor: semanticColor.withValues(alpha: 0.4),
          side: BorderSide(color: borderColor, width: 1),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: child,
      ),
    );
  }
}

class _NoteInputDialog extends StatefulWidget {
  const _NoteInputDialog({
    required this.title,
    required this.hint,
    required this.label,
    required this.minLength,
  });

  final String title;
  final String hint;
  final String label;
  final int minLength;

  @override
  State<_NoteInputDialog> createState() => _NoteInputDialogState();
}

class _NoteInputDialogState extends State<_NoteInputDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.length < widget.minLength) {
      setState(() {
        _errorText = '${widget.label} minimal ${widget.minLength} karakter.';
      });
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF13222A) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final borderColor =
        isDark ? const Color(0xFF28414C) : const Color(0xFFCBD5E1);
    final primaryTeal =
        isDark ? const Color(0xFF0D9488) : const Color(0xFF00695C);

    return Dialog(
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 3,
              maxLines: 5,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              style: TextStyle(fontSize: 14, color: textPrimary),
              decoration: InputDecoration(
                labelText: widget.label,
                hintText: widget.hint,
                errorText: _errorText,
                labelStyle: TextStyle(color: textMuted),
                hintStyle: TextStyle(color: textMuted.withValues(alpha: 0.7)),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF0B161C)
                    : const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: primaryTeal, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textMuted,
                        side: BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: primaryTeal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        'Kirim',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
