import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/teknisi/presentation/widgets/teknisi_ticket_detail_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

/// Riwayat tiket yang pernah ditangani teknisi beserta rating & ulasan pelapor.
class RiwayatTeknisiPage extends StatelessWidget {
  const RiwayatTeknisiPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(child: _RiwayatTeknisiView(embedded: embedded));
  }
}

class _RiwayatTeknisiView extends ConsumerStatefulWidget {
  const _RiwayatTeknisiView({required this.embedded});

  final bool embedded;

  @override
  ConsumerState<_RiwayatTeknisiView> createState() =>
      _RiwayatTeknisiViewState();
}

class _RiwayatTeknisiViewState extends ConsumerState<_RiwayatTeknisiView> {
  static const List<String> _filters = ['Semua', 'Selesai', 'Dinilai', 'Hangus'];

  bool _isLoading = true;
  String? _error;
  String _selectedFilter = 'Semua';
  TechnicianHistoryResult? _result;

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
      final result = await ref.read(apiServiceProvider).getTechnicianHistory();
      if (!mounted) return;
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat riwayat: $e';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredTickets {
    final all = _result?.tickets ?? const <Map<String, dynamic>>[];
    return switch (_selectedFilter) {
      'Selesai' => all.where((t) {
          final st = (t['status']?.toString() ?? '').toLowerCase();
          return st.contains('selesai');
        }).toList(),
      'Dinilai' => all.where((t) => t['my_rating'] != null).toList(),
      'Hangus' => all.where((t) {
          final st = (t['status']?.toString() ?? '').toLowerCase();
          return st.contains('hangus') || st.contains('expired');
        }).toList(),
      _ => all,
    };
  }

  (Color bg, Color fg) _statusColors(String status, bool isDark) {
    final s = status.toLowerCase();
    if (s.contains('selesai')) {
      return (
        const Color(0xFFDCFCE7).withValues(alpha: isDark ? 0.20 : 1.0),
        isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D),
      );
    }
    if (s.contains('hangus') || s.contains('expired') || s.contains('batal')) {
      return (
        const Color(0xFFFEE2E2).withValues(alpha: isDark ? 0.20 : 1.0),
        isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
      );
    }
    return (
      const Color(0xFFE0F2FE).withValues(alpha: isDark ? 0.20 : 1.0),
      isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = _result?.summary ?? const <String, dynamic>{};
    final tickets = _filteredTickets;
    final avgRating = summary['average_rating'];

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
                      'Riwayat Teknisi',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Rekam jejak tiket selesai & penilaian Anda',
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
      // Grid KPI 2x2 yang proporsional & lega
      Row(
                  children: [
                    Expanded(
                      child: _HistoryStatTile(
                        icon: Icons.task_alt_rounded,
                        label: 'Tiket Selesai',
                        value: '${summary['selesai'] ?? 0}',
                        accent: LiquidGlassTokens.accentGreenAccessible,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HistoryStatTile(
                        icon: Icons.star_rounded,
                        label: 'Rata-rata Rating',
                        value: avgRating == null ? '-' : '$avgRating / 5',
                        accent: const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _HistoryStatTile(
                        icon: Icons.reviews_outlined,
                        label: 'Sudah Dinilai',
                        value: '${summary['rated'] ?? 0}',
                        accent: DashboardV2Tokens.primaryIcon(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HistoryStatTile(
                        icon: Icons.timer_off_outlined,
                        label: 'Hangus (24j)',
                        value: '${summary['hangus'] ?? 0}',
                        accent: LiquidGlassTokens.accentRed,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Filter chip status riwayat
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((f) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GlassChip(
                          label: f,
                          selected: _selectedFilter == f,
                          onSelected: (_) =>
                              setState(() => _selectedFilter = f),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),

                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 56),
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
                    padding: const EdgeInsets.all(20),
                    child: Column(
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
                    ),
                  )
                else if (tickets.isEmpty)
                  GlassSurface(
                    variant: GlassSurfaceVariant.frosted,
                    tier: GlassSurfaceTier.simulated,
                    borderRadius: BorderRadius.circular(22),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 36,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history_toggle_off_rounded,
                          size: 40,
                          color: DashboardV2Tokens.primaryIcon(context),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _selectedFilter == 'Semua'
                              ? 'Belum ada tiket selesai yang Anda tangani.'
                              : 'Tidak ada riwayat untuk filter "$_selectedFilter".',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...tickets.map(_buildTicketCard),
              ];

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: content,
      );
    }

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Riwayat Teknisi'),
        subtitle: const Text('Rekam jejak tiket selesai & penilaian Anda'),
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

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final no = ticket['ticket_no']?.toString() ?? '-';
    final status = ticket['status']?.toString() ?? '-';
    final (stBg, stFg) = _statusColors(status, isDark);
    final rating = (ticket['my_rating'] as num?)?.toInt();
    final kategori = ticket['my_ulasan_kategori']?.toString() ?? '';
    final ulasan = ticket['my_ulasan']?.toString() ?? '';

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => showTeknisiTicketDetailSheet(context, ticket: ticket),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#$no',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: stBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: stFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            (ticket['kerusakan'] ?? ticket['permintaan'] ?? 'Tiket IT')
                .toString(),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.apartment_rounded,
                size: 14,
                color: DashboardV2Tokens.subtitleText(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${ticket['unit_kerja'] ?? '-'} • ${ticket['created_at'] ?? '-'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (rating != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7)
                    .withValues(alpha: isDark ? 0.16 : 0.72),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ...List.generate(
                        5,
                        (i) => Icon(
                          i < rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 16,
                          color: const Color(0xFFD97706),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Penilaian Anda: $rating/5${kategori.isEmpty ? '' : ' • $kategori'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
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
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else if (ticket['rating'] != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Rating tiket hanya diberikan ke teknisi yang gabung ≤ 10 menit awal.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Belum dinilai pelapor.',
              style: TextStyle(
                fontSize: 12,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryStatTile extends StatelessWidget {
  const _HistoryStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : accent,
                    height: 1.1,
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
