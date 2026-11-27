import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/qr/presentation/pages/qr_petugas_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/riwayat_teknisi_page.dart';
import 'package:req_rsab/services/api_service.dart';

/// Helpdesk v3 Tahap 3 — Antrean & tiket aktif Teknisi IT.
class AntreanTeknisiPage extends StatelessWidget {
  const AntreanTeknisiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _AntreanTeknisiView());
  }
}

class _AntreanTeknisiView extends ConsumerStatefulWidget {
  const _AntreanTeknisiView();

  @override
  ConsumerState<_AntreanTeknisiView> createState() =>
      _AntreanTeknisiViewState();
}

class _AntreanTeknisiViewState extends ConsumerState<_AntreanTeknisiView> {
  int _tabIndex = 0; // 0: Antrean tersedia, 1: Tiket saya (aktif), 2: Tim aktif (join)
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
      setState(() {
        _result = result;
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
      showGlassSnackBar(
        context,
        message: 'Aksi gagal: $e',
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
  }) async {
    final controller = TextEditingController();
    final result = await showGlassDialog<String>(
      context: context,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassTextFormField(
            controller: controller,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(labelText: label, hintText: hint),
          ),
        ],
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () {
              final text = controller.text.trim();
              if (text.length < minLength) {
                showGlassSnackBar(
                  context,
                  message: '$label minimal $minLength karakter.',
                  icon: Icons.error_outline_rounded,
                );
                return;
              }
              Navigator.pop(context, text);
            },
            label: 'Kirim',
          ),
        ),
      ],
    );
    controller.dispose();
    return result;
  }

  Future<void> _claim(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no berhasil diklaim.',
      action: () =>
          ref.read(apiServiceProvider).claimKomplain(no).then((_) {}),
    );
  }

  Future<void> _join(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    await _runAction(
      key: _ticketKey(ticket),
      successMessage:
          'Anda bergabung menangani tiket #$no (tercatat untuk evaluasi rating 10 menit).',
      action: () =>
          ref.read(apiServiceProvider).joinKomplain(no).then((_) {}),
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
    await _runAction(
      key: _ticketKey(ticket),
      successMessage: 'Tiket #$no dibatalkan.',
      action: () => ref
          .read(apiServiceProvider)
          .cancelKomplain(no, alasan: reason)
          .then((_) {}),
    );
  }

  Widget _buildCard(
    Map<String, dynamic> ticket, {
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

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAvailable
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: DashboardV2Tokens.primaryIcon(context)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  ticket['status']?.toString() ?? '-',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryIcon(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            (ticket['kerusakan'] ?? ticket['permintaan'] ?? 'Tiket IT').toString(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Unit: ${ticket['unit_kerja'] ?? '-'}',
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
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _viewPendingNoteTxt(ticket),
                  icon: const Icon(Icons.description_outlined, size: 15),
                  label: const Text('.txt', style: TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (isAvailable)
            GlassButton(
              variant: GlassButtonVariant.primary,
              isLoading: busy,
              onPressed: busy || isExpired ? null : () => _claim(ticket),
              label: isExpired ? 'Hangus (24j)' : 'Klaim Tiket',
            )
          else if (isTeamActive)
            GlassButton(
              variant: GlassButtonVariant.primary,
              icon: Icons.group_add_rounded,
              isLoading: busy,
              onPressed: busy || isExpired ? null : () => _join(ticket),
              label: isExpired ? 'Hangus (24j)' : 'Gabung Tangani',
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (isPending)
                  SizedBox(
                    width: 130,
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      isLoading: busy,
                      onPressed: busy || isExpired ? null : () => _resume(ticket),
                      label: 'Lanjutkan',
                    ),
                  ),
                SizedBox(
                  width: 120,
                  child: GlassButton(
                    variant: GlassButtonVariant.glass,
                    isLoading: busy,
                    onPressed: busy || isExpired ? null : () => _cancel(ticket),
                    label: 'Batal',
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: GlassButton(
                    variant: GlassButtonVariant.primary,
                    isLoading: busy,
                    onPressed: busy || isExpired ? null : () => _complete(ticket),
                    label: 'Selesai TL',
                  ),
                ),
                if (!isPending)
                  SizedBox(
                    width: 120,
                    child: GlassButton(
                      variant: GlassButtonVariant.glass,
                      isLoading: busy,
                      onPressed: busy || isExpired ? null : () => _pending(ticket),
                      label: 'Pending',
                    ),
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
    final available = _result?.available ?? const [];
    final mine = _result?.mine ?? const [];
    final teamActive = _result?.teamActive ?? const [];
    final items = _tabIndex == 0
        ? available
        : _tabIndex == 1
            ? mine
            : teamActive;

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Antrean Teknisi'),
        subtitle: const Text('Klaim, proses, dan selesaikan tiket IT'),
        actions: [
          IconButton(
            tooltip: 'QR Saya (Teknisi)',
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QrPetugasPage()),
              ).then((_) => _load());
            },
          ),
          IconButton(
            tooltip: 'Riwayat Teknisi',
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiwayatTeknisiPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'Beranda Teknisi',
            icon: const Icon(Icons.dashboard_outlined),
            onPressed: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.go(AppRoutes.home);
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HomePage()),
              );
            },
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              final confirmed = await showLogoutConfirmDialog(context);
              if (!confirmed || !context.mounted) return;
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                ref.read(authSessionProvider.notifier).signOut();
                router.go(AppRoutes.login);
                return;
              }
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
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
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SummaryChip(
                        icon: Icons.inbox_outlined,
                        label: 'Tersedia',
                        value: '${summary['available'] ?? 0}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryChip(
                        icon: Icons.timelapse_rounded,
                        label: 'Aktif saya',
                        value: '${summary['active'] ?? 0}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryChip(
                        icon: Icons.pause_circle_outline,
                        label: 'Pending',
                        value: '${summary['pending'] ?? 0}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GlassSurface(
                  variant: GlassSurfaceVariant.frosted,
                  tier: GlassSurfaceTier.simulated,
                  borderRadius: BorderRadius.circular(16),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: GlassButton(
                          variant: _tabIndex == 0
                              ? GlassButtonVariant.primary
                              : GlassButtonVariant.ghost,
                          onPressed: () => setState(() => _tabIndex = 0),
                          label: 'Antrean (${available.length})',
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: GlassButton(
                          variant: _tabIndex == 1
                              ? GlassButtonVariant.primary
                              : GlassButtonVariant.ghost,
                          onPressed: () => setState(() => _tabIndex = 1),
                          label: 'Tiket Saya (${mine.length})',
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: GlassButton(
                          variant: _tabIndex == 2
                              ? GlassButtonVariant.primary
                              : GlassButtonVariant.ghost,
                          onPressed: () => setState(() => _tabIndex = 2),
                          label: 'Tim (${teamActive.length})',
                        ),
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
                  Column(
                    children: [
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassButton(
                        variant: GlassButtonVariant.glass,
                        onPressed: _load,
                        label: 'Coba Lagi',
                      ),
                    ],
                  )
                else if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      _tabIndex == 0
                          ? 'Tidak ada tiket menunggu klaim.'
                          : _tabIndex == 1
                              ? 'Belum ada tiket aktif yang Anda klaim.'
                              : 'Tidak ada tiket tim lain yang dapat diikuti saat ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  )
                else
                  ...items.map(
                    (ticket) => _buildCard(
                      ticket,
                      isAvailable: _tabIndex == 0,
                      isTeamActive: _tabIndex == 2,
                    ),
                  ),
              ],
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
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(14),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Icon(icon, size: 18, color: DashboardV2Tokens.primaryIcon(context)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : DashboardV2Tokens.textPrimary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
        ],
      ),
    );
  }
}
