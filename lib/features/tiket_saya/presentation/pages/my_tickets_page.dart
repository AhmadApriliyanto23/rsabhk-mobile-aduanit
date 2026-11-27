import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/services/api_service.dart';

/// Helpdesk v3 — halaman "Tiket Saya".
/// Menampilkan tiket milik pengguna yang login beserta banner rating
/// (Selesai TL) dan aksi "Belum tuntas" untuk membuka ulang tiket.
class MyTicketsPage extends StatelessWidget {
  const MyTicketsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _MyTicketsView());
  }
}

class _MyTicketsView extends ConsumerStatefulWidget {
  const _MyTicketsView();

  @override
  ConsumerState<_MyTicketsView> createState() => _MyTicketsViewState();
}

class _MyTicketsViewState extends ConsumerState<_MyTicketsView> {
  static const List<String> ratingCategories = [
    'Cepat & Tuntas',
    'Responsif',
    'Ramah & Profesional',
    'Sesuai Estimasi',
    'Perlu Peningkatan',
  ];

  bool _isLoading = true;
  String? _error;
  MyTicketsResult? _result;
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
      final result = await ref.read(apiServiceProvider).getMyTickets();
      if (!mounted) return;
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat tiket: $e';
        _isLoading = false;
      });
    }
  }

  List<String> _technicianNames(Map<String, dynamic> ticket) {
    final raw = ticket['rating_teknisi'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => e['name']?.toString().trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '-';
    final text = raw.toString();
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text;
    final local = parsed.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _showRatingDialog(Map<String, dynamic> ticket) async {
    final ticketNo = ticket['ticket_no']?.toString() ?? '';
    final technicians = _technicianNames(ticket);
    int selectedStars = 0;
    String selectedCategory = '';
    final commentController = TextEditingController();
    bool isSubmitting = false;

    final saved = await showGlassDialog<bool>(
      context: context,
      title: Text('Nilai Tiket #$ticketNo'),
      content: StatefulBuilder(
        builder: (ctx, setModalState) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Teknisi yang dinilai',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.subtitleText(ctx),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  technicians.isEmpty
                      ? 'Tim Helpdesk IT RSAB'
                      : technicians.join(', '),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryIcon(ctx),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final star = index + 1;
                    return IconButton(
                      tooltip: '$star bintang',
                      onPressed: () =>
                          setModalState(() => selectedStars = star),
                      icon: Icon(
                        star <= selectedStars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: const Color(0xFFF59E0B),
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ratingCategories.map((category) {
                    return GlassChip(
                      label: category,
                      selected: selectedCategory == category,
                      onSelected: (_) =>
                          setModalState(() => selectedCategory = category),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                GlassTextFormField(
                  controller: commentController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Komentar tambahan (opsional)...',
                  ),
                ),
              ],
            ),
          );
        },
      ),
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
          child: StatefulBuilder(
            builder: (ctx, setBtnState) => GlassButton(
              variant: GlassButtonVariant.primary,
              isLoading: isSubmitting,
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (selectedStars == 0) {
                        showGlassSnackBar(
                          context,
                          message: 'Pilih jumlah bintang terlebih dahulu.',
                          icon: Icons.error_outline_rounded,
                        );
                        return;
                      }
                      if (selectedCategory.isEmpty) {
                        showGlassSnackBar(
                          context,
                          message: 'Pilih kategori penilaian terlebih dahulu.',
                          icon: Icons.error_outline_rounded,
                        );
                        return;
                      }
                      setBtnState(() => isSubmitting = true);
                      try {
                        await ref.read(apiServiceProvider).submitUlasan(
                              ticketNo: ticketNo,
                              rating: selectedStars,
                              ulasanKategori: selectedCategory,
                              ulasan: commentController.text.trim(),
                            );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setBtnState(() => isSubmitting = false);
                        if (mounted) {
                          showGlassSnackBar(
                            context,
                            message: 'Gagal mengirim ulasan: $e',
                            icon: Icons.error_outline_rounded,
                          );
                        }
                      }
                    },
              label: 'Kirim Ulasan',
            ),
          ),
        ),
      ],
    );
    commentController.dispose();

    if (saved == true && mounted) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Terima kasih, ulasan Anda berhasil disimpan.',
        icon: Icons.check_circle_rounded,
      );
      await _load();
    }
  }

  Future<void> _showReopenDialog(Map<String, dynamic> ticket) async {
    final ticketNo = ticket['ticket_no']?.toString() ?? '';
    final alasanController = TextEditingController();
    bool isSubmitting = false;

    final saved = await showGlassDialog<bool>(
      context: context,
      title: Text('Belum Tuntas #$ticketNo'),
      content: StatefulBuilder(
        builder: (ctx, setModalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jelaskan kendala yang masih berlanjut. Tiket akan kembali '
                'ke status Proses untuk ditindaklanjuti teknisi.',
                style: TextStyle(
                  fontSize: 13,
                  color: DashboardV2Tokens.subtitleText(ctx),
                ),
              ),
              const SizedBox(height: 12),
              GlassTextFormField(
                controller: alasanController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Printer masih macet setelah dibersihkan...',
                ),
              ),
            ],
          );
        },
      ),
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
          child: StatefulBuilder(
            builder: (ctx, setBtnState) => GlassButton(
              variant: GlassButtonVariant.primary,
              isLoading: isSubmitting,
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final alasan = alasanController.text.trim();
                      if (alasan.length < 5) {
                        showGlassSnackBar(
                          ctx,
                          message: 'Alasan minimal 5 karakter.',
                          icon: Icons.error_outline_rounded,
                        );
                        return;
                      }
                      setBtnState(() => isSubmitting = true);
                      try {
                        await ref.read(apiServiceProvider).reopenKomplain(
                              ticketNo: ticketNo,
                              alasan: alasan,
                            );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setBtnState(() => isSubmitting = false);
                        if (mounted) {
                          showGlassSnackBar(
                            context,
                            message: 'Gagal membuka ulang tiket: $e',
                            icon: Icons.error_outline_rounded,
                          );
                        }
                      }
                    },
              label: 'Buka Ulang',
            ),
          ),
        ),
      ],
    );
    alasanController.dispose();

    if (saved == true && mounted) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Tiket dibuka ulang. Teknisi akan menindaklanjuti.',
        icon: Icons.check_circle_rounded,
      );
      await _load();
    }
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
        message: 'Gagal memuat file catatan teks: $e',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canReview = ticket['can_review'] == true;
    final canReopen = ticket['can_reopen'] == true;
    final key = ticket['key']?.toString() ??
        '${ticket['jenis']}-${ticket['ticket_no']}';
    final busy = _busyKey == key;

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
                ticket['jenis'] == 'Permintaan'
                    ? Icons.description_outlined
                    : Icons.build_outlined,
                size: 18,
                color: DashboardV2Tokens.primaryIcon(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '#${ticket['ticket_no']}',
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
                  color: DashboardV2Tokens.primaryIcon(context).withValues(alpha: 0.12),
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
          const SizedBox(height: 4),
          Text(
            'Dibuat: ${_formatDate(ticket['created_at'])}  •  Unit: '
            '${ticket['unit_kerja'] ?? '-'}',
            style: TextStyle(
              fontSize: 12,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          if (ticket['is_expired'] == true ||
              ((ticket['remaining_seconds'] as num?)?.toInt() ?? 0) > 0) ...[
            const SizedBox(height: 8),
            TicketCountdownBadge(
              remainingSeconds:
                  (ticket['remaining_seconds'] as num?)?.toInt() ?? 0,
              isExpired: ticket['is_expired'] == true,
              isPaused: ticket['is_timer_paused'] == true,
            ),
          ],
          if ((ticket['pending_note']?.toString().trim() ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7)
                    .withValues(alpha: isDark ? 0.16 : 0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catatan Kendala (${ticket['pending_note_by'] ?? 'Teknisi'}): ${ticket['pending_note']}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => _viewPendingNoteTxt(ticket),
                      icon: const Icon(Icons.description_outlined, size: 15),
                      label: const Text(
                        'Lihat Catatan (.txt)',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if ((ticket['completed_by']?.toString().trim() ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Diselesaikan oleh: ${ticket['completed_by']}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFF15803D),
              ),
            ),
          ],
          if (ticket['rating'] != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 16),
                const SizedBox(width: 4),
                Text(
                  'Penilaian Anda: ${ticket['rating']}/5',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ],
            ),
          ],
          if (canReview || canReopen) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                canReview
                    ? 'Tiket selesai ditindaklanjuti. Beri penilaian Anda '
                        'atau nyatakan belum tuntas.'
                    : 'Tiket ditutup otomatis tanpa ulasan. Anda masih dapat '
                        'membuka ulang jika belum tuntas.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (canReview)
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      isLoading: busy,
                      onPressed: busy ? null : () => _showRatingDialog(ticket),
                      label: 'Beri Rating',
                    ),
                  ),
                if (canReview && canReopen) const SizedBox(width: 8),
                if (canReopen)
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.glass,
                      isLoading: busy,
                      onPressed: busy ? null : () => _showReopenDialog(ticket),
                      label: 'Belum Tuntas',
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = _result?.summary ?? const {};
    final needsRating = (summary['needs_rating'] as num?)?.toInt() ?? 0;
    final inProgress = (summary['in_progress'] as num?)?.toInt() ?? 0;
    final tickets = _result?.tickets ?? const [];

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Tiket Saya'),
        subtitle: const Text('Pantau status & beri penilaian layanan'),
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
                        icon: Icons.star_rate_rounded,
                        label: 'Perlu dinilai',
                        value: '$needsRating',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryChip(
                        icon: Icons.timelapse_rounded,
                        label: 'Sedang diproses',
                        value: '$inProgress',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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
                else if (tickets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      'Belum ada tiket yang dibuat dengan akun ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  )
                else
                  ...tickets.map(_buildTicketCard),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: DashboardV2Tokens.primaryIcon(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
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
