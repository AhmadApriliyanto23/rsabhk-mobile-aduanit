import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../../../../core/utils/display_name_formatter.dart';
import '../../data/admin_repository.dart';

class TechnicianRankingCard extends StatefulWidget {
  const TechnicianRankingCard({
    super.key,
    required this.month,
    required this.monthLabel,
    required this.dashboard,
  });
  final DateTime month;
  final String monthLabel;
  final AdminDashboardKomplainData? dashboard;

  @override
  State<TechnicianRankingCard> createState() => _TechnicianRankingCardState();
}

class _TechnicianRankingCardState extends State<TechnicianRankingCard> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.dashboard;
    final month = widget.month;
    final period = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final current = data != null && data.bulan == period;
    final rows = <_Rank>[];
    if (current) {
      final performance = data.teknisiPerforma;
      final source = data.teknisiRanking;
      for (final row
          in (source == null || source.isEmpty ? performance : source)) {
        final id = row['id'] ?? row['user_id'];
        final name = cleanDisplayName(row['name']?.toString());
        final match = performance.where((p) {
          final other = p['id'] ?? p['user_id'];
          if (id != null && other != null) return '$id' == '$other';
          return name.isNotEmpty &&
              name == cleanDisplayName(p['name']?.toString());
        }).firstOrNull;
        rows.add(_Rank(row, match, rows.length));
      }
      // Same order as the web dashboard; keep server order for equal counts.
      rows.sort(
        (a, b) => a.total == b.total
            ? a.index.compareTo(b.index)
            : b.total.compareTo(a.total),
      );
    }
    final accent = DashboardV2Tokens.primaryIcon(context);
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_outlined, color: accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ranking Teknisi',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.monthLabel} · Tiket selesai terbanyak',
            style: TextStyle(
              fontSize: 12,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                current
                    ? 'Belum ada tiket selesai pada bulan ini.'
                    : 'Data peringkat bulan ini belum tersedia.',
              ),
            )
          else
            for (final (i, row)
                in rows.take(expanded ? rows.length : 3).indexed) ...[
              if (i > 0) const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: _entry(context, i + 1, row, accent),
              ),
            ],
          if (rows.length > 3)
            TextButton.icon(
              onPressed: () => setState(() => expanded = !expanded),
              icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
              label: Text(
                expanded
                    ? 'Tampilkan 3 teratas'
                    : 'Lihat semua teknisi (${rows.length})',
              ),
            ),
        ],
      ),
    );
  }

  Widget _entry(BuildContext context, int rank, _Rank row, Color accent) {
    final color = switch (rank) {
      1 => const Color(0xfff6ce67),
      2 => const Color(0xffced9e8),
      3 => const Color(0xffebb18a),
      _ => const Color(0xffd1ece8),
    };
    final rate = row.rating;
    final percent = row.percent;
    final style = TextStyle(
      fontSize: 12,
      color: DashboardV2Tokens.subtitleText(context),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: color,
          foregroundColor: const Color(0xff19293d),
          child: Text(
            '$rank',
            semanticsLabel: 'Peringkat $rank',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.name,
                style: TextStyle(
                  color: DashboardV2Tokens.primaryText(context),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text('${row.total} tiket selesai', style: style),
                  Text(
                    rate == null
                        ? 'Belum ada rating'
                        : '★ ${rate.toStringAsFixed(2)} / 5',
                    style: style,
                  ),
                ],
              ),
              if (percent != null) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (percent / 100).clamp(0.0, 1.0).toDouble(),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                  color: percent >= 100 ? const Color(0xff149875) : accent,
                  backgroundColor: accent.withValues(alpha: 0.13),
                ),
                const SizedBox(height: 4),
                Text(
                  '${percent.toStringAsFixed(1)}% dari target${row.target > 0 ? " ${row.target} tiket" : ""}',
                  style: style,
                ),
              ],
              if (row.timed > 0)
                Text(
                  '${row.fast} dari ${row.timed} selesai < 30 menit',
                  style: style,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Rank {
  _Rank(this.row, this.performance, this.index);
  final Map<String, dynamic> row;
  final Map<String, dynamic>? performance;
  final int index;
  dynamic field(String key) => row[key] ?? performance?[key];
  int count(String key) => int.tryParse('${field(key)}') ?? 0;
  String get name => cleanDisplayName(field('name')?.toString() ?? 'Teknisi');
  int get total => count('total_komplain');
  int get target => count('target');
  int get fast => count('proses_kurang_30_menit');
  int get timed => fast + count('proses_lebih_30_menit');
  double? get rating => double.tryParse('${field("rating_rata_rata")}');
  double? get percent =>
      double.tryParse('${field("persentase")}') ??
      (target > 0 ? 100 * total / target : null);
}
