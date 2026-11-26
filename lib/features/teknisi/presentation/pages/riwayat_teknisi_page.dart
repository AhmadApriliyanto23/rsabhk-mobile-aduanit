import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/services/api_service.dart';

/// Riwayat tiket yang pernah ditangani teknisi beserta rating yang diterima.
class RiwayatTeknisiPage extends StatelessWidget {
  const RiwayatTeknisiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _RiwayatTeknisiView());
  }
}

class _RiwayatTeknisiView extends ConsumerStatefulWidget {
  const _RiwayatTeknisiView();

  @override
  ConsumerState<_RiwayatTeknisiView> createState() =>
      _RiwayatTeknisiViewState();
}

class _RiwayatTeknisiViewState extends ConsumerState<_RiwayatTeknisiView> {
  bool _isLoading = true;
  String? _error;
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = _result?.summary ?? const <String, dynamic>{};
    final tickets = _result?.tickets ?? const <Map<String, dynamic>>[];

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Riwayat Teknisi'),
        subtitle: const Text('Tiket selesai dan penilaian yang Anda terima'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _SummaryChip(
                      icon: Icons.task_alt_rounded,
                      label: 'Selesai',
                      value: '${summary['selesai'] ?? 0}',
                    ),
                    _SummaryChip(
                      icon: Icons.timer_off_outlined,
                      label: 'Hangus',
                      value: '${summary['hangus'] ?? 0}',
                    ),
                    _SummaryChip(
                      icon: Icons.star_rounded,
                      label: 'Dinilai',
                      value: '${summary['rated'] ?? 0}',
                    ),
                    _SummaryChip(
                      icon: Icons.grade_outlined,
                      label: 'Rata-rata',
                      value: summary['average_rating'] == null
                          ? '-'
                          : '${summary['average_rating']}/5',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 56),
                    child: Text(
                      'Belum ada tiket selesai yang Anda tangani.',
                      textAlign: TextAlign.center,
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

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final no = ticket['ticket_no']?.toString() ?? '-';
    final status = ticket['status']?.toString() ?? '-';
    final rating = ticket['my_rating'];
    final kategori = ticket['my_ulasan_kategori']?.toString() ?? '';
    final ulasan = ticket['my_ulasan']?.toString() ?? '';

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
              Expanded(
                child: Text(
                  '#$no',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GlassChip(label: status, selected: false),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            (ticket['kerusakan'] ?? ticket['permintaan'] ?? 'Tiket IT')
                .toString(),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '${ticket['unit_kerja'] ?? '-'} • ${ticket['created_at'] ?? '-'}',
            style: TextStyle(
              fontSize: 12,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          if (rating != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 18, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  'Penilaian Anda: $rating/5${kategori.isEmpty ? '' : ' • $kategori'}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (ulasan.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Ulasan: $ulasan', style: const TextStyle(fontSize: 12)),
            ],
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Belum dinilai pelapor.',
                style: TextStyle(
                  fontSize: 12,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
            ),
        ],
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
    return SizedBox(
      width: 92,
      child: GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.simulated,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: DashboardV2Tokens.primaryIcon(context)),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
