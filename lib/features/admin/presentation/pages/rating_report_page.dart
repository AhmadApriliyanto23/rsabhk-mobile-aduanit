import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';

/// Helpdesk v3 — Laporan Rating Admin IT.
class RatingReportPage extends StatelessWidget {
  const RatingReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _RatingReportView());
  }
}

class _RatingReportView extends ConsumerStatefulWidget {
  const _RatingReportView();

  @override
  ConsumerState<_RatingReportView> createState() => _RatingReportViewState();
}

class _RatingReportViewState extends ConsumerState<_RatingReportView> {
  final TextEditingController _bulanController = TextEditingController(
    text: DateTime.now().toString().substring(0, 7),
  );

  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _report = const {};

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _bulanController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final report = await ref
          .read(apiServiceProvider)
          .getRatingReport(bulan: _bulanController.text.trim());
      if (!mounted) return;
      setState(() {
        _report = report;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat laporan rating: $e';
        _isLoading = false;
      });
    }
  }

  String _num(dynamic value) =>
      value == null ? '-' : (value is num ? value.toString() : value.toString());

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final distribution = _asMap(_report['distribution']);
    final totalRated = (_report['total_rated'] as num?)?.toDouble() ?? 0;
    final perTeknisi = (_report['per_teknisi'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final categories = _asMap(_report['categories']);
    final recent = (_report['recent'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Laporan Rating'),
        subtitle: Text('Penilaian pelapor terhadap layanan IT'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                GlassSurface(
                  variant: GlassSurfaceVariant.frosted,
                  tier: GlassSurfaceTier.simulated,
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: GlassTextFormField(
                          controller: _bulanController,
                          decoration: const InputDecoration(
                            labelText: 'Bulan (YYYY-MM)',
                            prefixIcon: Icon(Icons.calendar_month_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GlassButton(
                        variant: GlassButtonVariant.primary,
                        onPressed: _load,
                        label: 'Muat',
                      ),
                    ],
                  ),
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
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Rata-rata',
                          value: _num(_report['average_rating']),
                          icon: Icons.star_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          label: 'Total ulasan',
                          value: _num(_report['total_rated']),
                          icon: Icons.rate_review_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Distribusi Rating',
                    children: [
                      for (var star = 5; star >= 1; star--)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 58,
                                child: Text(
                                  '$star bintang',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: DashboardV2Tokens.subtitleText(context),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: totalRated > 0
                                      ? ((distribution[star.toString()] as num?)
                                                  ?.toDouble() ??
                                              0) /
                                          totalRated
                                      : 0,
                                  minHeight: 6,
                                  backgroundColor: DashboardV2Tokens
                                      .primaryIcon(context)
                                      .withValues(alpha: 0.12),
                                  color: DashboardV2Tokens.primaryIcon(context),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${distribution[star.toString()] ?? 0}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Penilaian per Teknisi',
                    children: perTeknisi.isEmpty
                        ? [
                            Text(
                              'Belum ada ulasan pada bulan ini.',
                              style: TextStyle(
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ]
                        : perTeknisi
                            .map(
                              (row) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    const Icon(Icons.person_outline_rounded, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        row['name']?.toString() ?? '-',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${_num(row['average_rating'])} / 5 '
                                      '(${_num(row['count'])})',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: DashboardV2Tokens.subtitleText(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Kategori Ulasan',
                    children: categories.isEmpty
                        ? [
                            Text(
                              'Belum ada kategori tercatat.',
                              style: TextStyle(
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ]
                        : categories.entries
                            .map(
                              (entry) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: Text(entry.key.toString())),
                                    Text(
                                      '${entry.value}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Ulasan Terbaru',
                    children: recent.isEmpty
                        ? [
                            Text(
                              'Belum ada ulasan.',
                              style: TextStyle(
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ]
                        : recent
                            .map(
                              (row) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '#${row['ticket_no']} • ${row['rating']}/5 • '
                                      '${row['ulasan_kategori'] ?? '-'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      (row['teknisi'] as List? ?? []).join(', '),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: DashboardV2Tokens.subtitleText(context),
                                      ),
                                    ),
                                    if ((row['ulasan']?.toString() ?? '').isNotEmpty)
                                      Text(
                                        row['ulasan'].toString(),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: DashboardV2Tokens.subtitleText(context),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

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
          Icon(icon, color: DashboardV2Tokens.primaryIcon(context), size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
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
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
