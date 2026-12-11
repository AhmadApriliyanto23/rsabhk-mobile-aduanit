import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../models/admin_models.dart';

/// Kartu Tabel Performa Teknisi (9 kolom SLA & rating) + empty state.
class AdminTechnicianPerformanceCard extends StatelessWidget {
  const AdminTechnicianPerformanceCard({
    super.key,
    required this.isDark,
    required this.bulanLabel,
    required this.rows,
  });

  final bool isDark;
  final String bulanLabel;
  final List<TechnicianPerfRow> rows;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart_rounded, color: accent, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Performa Teknisi - $bulanLabel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'Data berdasarkan komplain dengan status Selesai',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 36,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada data komplain selesai pada bulan ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 46,
                dataRowMinHeight: 46,
                dataRowMaxHeight: 56,
                columnSpacing: 18,
                horizontalMargin: 8,
                headingTextStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
                dataTextStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: DashboardV2Tokens.primaryText(context),
                ),
                columns: const [
                  DataColumn(label: Text('No')),
                  DataColumn(label: Text('Nama Teknisi')),
                  DataColumn(label: Text('Total Selesai'), numeric: true),
                  DataColumn(label: Text('Rating Rata-rata'), numeric: true),
                  DataColumn(label: Text('Jumlah Ulasan'), numeric: true),
                  DataColumn(label: Text('Proses < 15 Menit'), numeric: true),
                  DataColumn(label: Text('Proses ≥ 15 Menit'), numeric: true),
                  DataColumn(label: Text('Selesai < 30 Menit'), numeric: true),
                  DataColumn(label: Text('Selesai ≥ 30 Menit'), numeric: true),
                ],
                rows: List.generate(rows.length, (index) {
                  final row = rows[index];
                  return DataRow(
                    cells: [
                      DataCell(Text('${index + 1}')),
                      DataCell(
                        Text(
                          row.namaTeknisi,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text('${row.totalSelesai}')),
                      DataCell(
                        Text(
                          row.ratingRataRata == null
                              ? '-'
                              : row.ratingRataRata!.toStringAsFixed(1),
                        ),
                      ),
                      DataCell(Text('${row.jumlahUlasan}')),
                      DataCell(Text('${row.prosesUnder15}')),
                      DataCell(Text('${row.prosesOverEq15}')),
                      DataCell(Text('${row.selesaiUnder30}')),
                      DataCell(Text('${row.selesaiOverEq30}')),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
