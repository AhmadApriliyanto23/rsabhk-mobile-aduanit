import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/core/utils/display_name_formatter.dart';
import 'package:req_rsab/services/api_service.dart';

const Color _kAccentTeal = Color(0xFF00796B);
const Color _kKemenkesTurquoise = Color(0xFF00B9AD);
const Color _kNavyText = Color(0xFF041434);

/// Strip aksi cepat keandalan Admin IT (tier: simulated -> 0 BackdropFilter tambahan).
class AdminReliabilityToolsStrip extends StatelessWidget {
  const AdminReliabilityToolsStrip({
    super.key,
    required this.isDark,
    required this.slaAlertCount,
    this.onOpenSlaAlerts,
    this.onOpenExportCsv,
    this.onOpenImportExcel,
    this.onOpenToolsBackdate,
    this.onOpenShiftTeknisi,
    this.onOpenQrPetugas,
    this.onOpenQrRuangan,
    this.onOpenBroadcast,
    this.onOpenAuditLogs,
    this.title = 'Tools & Kendali Cepat',
  });

  final bool isDark;
  final int slaAlertCount;
  final VoidCallback? onOpenSlaAlerts;
  final VoidCallback? onOpenExportCsv;
  final VoidCallback? onOpenImportExcel;
  final VoidCallback? onOpenToolsBackdate;
  final VoidCallback? onOpenShiftTeknisi;
  final VoidCallback? onOpenQrPetugas;
  final VoidCallback? onOpenQrRuangan;
  final VoidCallback? onOpenBroadcast;
  final VoidCallback? onOpenAuditLogs;
  final String title;

  @override
  Widget build(BuildContext context) {
    final items = [
      if (onOpenSlaAlerts != null)
        (
          label: 'SLA Alert',
          sub: slaAlertCount > 0 ? '$slaAlertCount Mendesak' : 'Aman (<4j)',
          icon: Icons.warning_amber_rounded,
          color: slaAlertCount > 0
              ? const Color(0xFFDC2626)
              : const Color(0xFF00796B),
          badge: slaAlertCount > 0 ? '$slaAlertCount' : null,
          onTap: onOpenSlaAlerts!,
        ),
      if (onOpenQrPetugas != null)
        (
          label: 'QR Saya',
          sub: 'Petugas On-Duty',
          icon: Icons.qr_code_2_rounded,
          color: const Color(0xFF006B64),
          badge: null,
          onTap: onOpenQrPetugas!,
        ),
      if (onOpenQrRuangan != null)
        (
          label: 'QR Ruangan',
          sub: 'Stiker Unit RS',
          icon: Icons.qr_code_scanner_rounded,
          color: const Color(0xFF0E7490),
          badge: null,
          onTap: onOpenQrRuangan!,
        ),
      if (onOpenExportCsv != null)
        (
          label: 'Export Excel',
          sub: 'Rekap Bulanan',
          icon: Icons.file_download_outlined,
          color: const Color(0xFF0284C7),
          badge: null,
          onTap: onOpenExportCsv!,
        ),
      if (onOpenImportExcel != null)
        (
          label: 'Import Excel',
          sub: 'Upload Komplain',
          icon: Icons.upload_file_rounded,
          color: const Color(0xFF0D9488),
          badge: null,
          onTap: onOpenImportExcel!,
        ),
      if (onOpenToolsBackdate != null)
        (
          label: 'Tools Selesai',
          sub: 'Backdate Tiket',
          icon: Icons.build_circle_outlined,
          color: const Color(0xFF0E7490),
          badge: null,
          onTap: onOpenToolsBackdate!,
        ),
      if (onOpenShiftTeknisi != null)
        (
          label: 'Shift Teknisi',
          sub: 'Atur On-Duty',
          icon: Icons.manage_accounts_outlined,
          color: const Color(0xFF0E7490),
          badge: null,
          onTap: onOpenShiftTeknisi!,
        ),
      if (onOpenBroadcast != null)
        (
          label: 'Broadcast',
          sub: 'Info Gangguan',
          icon: Icons.campaign_outlined,
          color: const Color(0xFFD97706),
          badge: null,
          onTap: onOpenBroadcast!,
        ),
      if (onOpenAuditLogs != null)
        (
          label: 'Audit Trail',
          sub: 'Log Aktivitas',
          icon: Icons.history_edu_rounded,
          color: const Color(0xFF0F766E),
          badge: null,
          onTap: onOpenAuditLogs!,
        ),
    ];

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int idx = 0; idx < items.length; idx++) ...[
                if (idx > 0) const SizedBox(width: 10),
                SizedBox(
                  width: 142,
                  child: GlassSurface(
                    variant: GlassSurfaceVariant.frosted,
                    tier: GlassSurfaceTier.simulated,
                    borderRadius: BorderRadius.circular(18),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    onTap: items[idx].onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: items[idx].color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                items[idx].icon,
                                size: 17,
                                color: items[idx].color,
                              ),
                            ),
                            if (items[idx].badge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  items[idx].badge!,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          items[idx].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[idx].sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: items[idx].color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Shell modal bottom sheet solid & responsif (kontras tinggi, aman di keyboard).
Widget _buildSolidSheetShell({
  required BuildContext context,
  required IconData icon,
  required Color iconColor,
  required String title,
  required String subtitle,
  required Widget body,
  Widget? footer,
}) {
  final media = MediaQuery.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final surface = isDark ? const Color(0xFF0F1E2E) : Colors.white;
  final textPrimary = isDark ? Colors.white : _kNavyText;
  final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  return Padding(
    padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
    child: Align(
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: iconColor, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: textMuted),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: border),
              Flexible(child: body),
              if (footer != null) ...[
                Divider(height: 1, color: border),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: footer,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

InputDecoration _solidInputDecoration({
  required bool isDark,
  required String hint,
  IconData? prefixIcon,
}) {
  final fill = isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
  final border = isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
  final muted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 13.5, color: muted),
    prefixIcon:
        prefixIcon != null ? Icon(prefixIcon, size: 19, color: _kAccentTeal) : null,
    filled: true,
    fillColor: fill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: border, width: 1.2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: border, width: 1.2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _kKemenkesTurquoise, width: 1.8),
    ),
  );
}

// =========================================================================
// 1. EXPORT LAPORAN BULANAN CSV
// =========================================================================
Future<void> showExportMonthlyReportSheet(
  BuildContext context, {
  required ApiService api,
  required String bulan,
  required String bulanLabel,
  String? kategori,
}) async {
  late final report = api.exportAdminMonthlyReport(bulan: bulan, kategori: kategori);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return FutureBuilder<Map<String, dynamic>>(
        future: report,
        builder: (sheetCtx, snap) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final textPrimary = isDark ? Colors.white : _kNavyText;
          final textMuted =
              isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

          if (snap.connectionState == ConnectionState.waiting) {
            return _buildSolidSheetShell(
              context: sheetCtx,
              icon: Icons.file_download_outlined,
              iconColor: const Color(0xFF0284C7),
              title: 'Export Laporan Bulanan',
              subtitle: 'Periode $bulanLabel ($bulan)',
              body: const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          }

          if (snap.hasError) {
            return _buildSolidSheetShell(
              context: sheetCtx,
              icon: Icons.error_outline_rounded,
              iconColor: LiquidGlassTokens.accentRed,
              title: 'Gagal Memuat Rekap',
              subtitle: 'Periode $bulanLabel',
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${snap.error}',
                  style: TextStyle(color: textPrimary, fontSize: 13.5),
                ),
              ),
            );
          }

          final data = snap.data ?? const {};
          final excel = data['excel'];
          if (excel is Uint8List) {
            final name = data['filename'].toString();
            return _buildSolidSheetShell(
              context: sheetCtx,
              icon: Icons.file_download_outlined,
              iconColor: const Color(0xFF0284C7),
              title: 'Export Excel Komplain',
              subtitle: bulanLabel,
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: FilledButton.icon(
                  icon: const Icon(Icons.save_alt),
                  label: Text('Simpan $name'),
                  onPressed: () async {
                    try {
                      final saved = await FilePicker.platform.saveFile(
                        dialogTitle: 'Simpan laporan komplain',
                        fileName: name,
                        bytes: excel,
                      );
                      if (saved != null && sheetCtx.mounted) {
                        showGlassSnackBar(sheetCtx, message: 'Laporan berhasil disimpan.');
                      }
                    } catch (_) {
                      if (sheetCtx.mounted) {
                        showGlassSnackBar(sheetCtx, message: 'Gagal menyimpan laporan.');
                      }
                    }
                  },
                ),
              ),
            );
          }
          final csv = data['csv_content']?.toString() ?? '';
          final filename = data['filename']?.toString() ?? 'laporan-$bulan.csv';
          final total = data['total_tickets'] ?? 0;
          final selesai = data['selesai_count'] ?? 0;
          final hangus = data['hangus_count'] ?? 0;
          final avgRating = data['avg_rating'] ?? 0;

          Widget statTile(String label, String val, Color color) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      val,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              );

          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.file_download_outlined,
            iconColor: const Color(0xFF0284C7),
            title: 'Export Laporan CSV',
            subtitle: '$bulanLabel • $filename',
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: statTile(
                          'Total Tiket',
                          '$total',
                          const Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: statTile(
                          'Selesai',
                          '$selesai',
                          const Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: statTile(
                          'Hangus (24j)',
                          '$hangus',
                          const Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: statTile(
                          'Rata-rata Rating',
                          '$avgRating / 5',
                          const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pratinjau CSV (Siap Tempel ke Excel / Google Sheets)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 170),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF172B3F)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        csv.trim(),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          color: textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            footer: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetCtx),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Tutup'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: csv));
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      if (context.mounted) {
                        showGlassSnackBar(
                          context,
                          message:
                              'CSV $filename berhasil disalin ke clipboard.',
                          backgroundColor:
                              LiquidGlassTokens.accentGreenAccessible,
                          icon: Icons.check_circle_rounded,
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: _kAccentTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.copy_all_rounded, size: 19),
                    label: const Text(
                      'Salin CSV',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

// =========================================================================
// 2. SLA ALERT & ESKALASI TIKET (< 4 JAM SEBELUM HANGUS)
// =========================================================================
Future<void> showSlaAlertsSheet(
  BuildContext context, {
  required ApiService api,
  void Function(String ticketNo)? onEscalateTicket,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return FutureBuilder<Map<String, dynamic>>(
        future: api.getAdminSlaAlerts(thresholdMinutes: 240),
        builder: (sheetCtx, snap) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final textPrimary = isDark ? Colors.white : _kNavyText;
          final textMuted =
              isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

          if (snap.connectionState == ConnectionState.waiting) {
            return _buildSolidSheetShell(
              context: sheetCtx,
              icon: Icons.warning_amber_rounded,
              iconColor: const Color(0xFFDC2626),
              title: 'SLA Alert (< 4 Jam)',
              subtitle: 'Memeriksa tiket mendekati batas 24 jam...',
              body: const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          }

          final data = snap.data ?? const {};
          final items = (data['items'] as List? ?? [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();

          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.warning_amber_rounded,
            iconColor: items.isEmpty
                ? const Color(0xFF15803D)
                : const Color(0xFFDC2626),
            title: 'SLA Alert & Eskalasi',
            subtitle: items.isEmpty
                ? 'Semua tiket aktif masih dalam batas SLA aman.'
                : '${items.length} tiket butuh perhatian segera (< 4 jam)',
            body: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 48,
                          color: Color(0xFF15803D),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tidak Ada Tiket Kritis',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Belum ada tiket aktif yang mendekati batas hangus 24 jam.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: textMuted),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final item = items[i];
                      final isCritical = item['level'] == 'critical';
                      final badgeColor = isCritical
                          ? const Color(0xFFDC2626)
                          : const Color(0xFFD97706);
                      final mins = (item['remaining_minutes'] as num?)?.toInt() ?? 0;
                      final hoursStr = mins >= 60
                          ? '${mins ~/ 60}j ${mins % 60}m'
                          : '${mins}m';
                      final ticketNo = item['ticket_no']?.toString() ?? '-';
                      final teknisi = (item['teknisi'] as List? ?? [])
                          .map((e) => e.toString())
                          .join(', ');

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: badgeColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Sisa $hoursStr',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '#$ticketNo • ${item['unit_kerja'] ?? '-'}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item['kerusakan']?.toString() ?? '-',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Status: ${extractStatusLabel(item['status'], fallback: '-')} • Teknisi: ${teknisi.isEmpty ? "Belum di-assign" : teknisi}',
                              style: TextStyle(fontSize: 11.5, color: textMuted),
                            ),
                            if (onEscalateTicket != null) ...[
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.tonalIcon(
                                  onPressed: () {
                                    Navigator.pop(sheetCtx);
                                    onEscalateTicket(ticketNo);
                                  },
                                  icon: const Icon(
                                    Icons.bolt_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Eskalasi / Tindak Lanjut'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      );
    },
  );
}

// =========================================================================
// 3. MANAJEMEN SHIFT & ON-DUTY TEKNISI
// =========================================================================
Future<void> showTeknisiShiftSheet(
  BuildContext context, {
  required ApiService api,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      List<Map<String, dynamic>>? items;
      String? error;
      bool loading = true;
      int? busyId;

      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final textPrimary = isDark ? Colors.white : _kNavyText;
          final textMuted =
              isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
          final cardBg =
              isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
          final border =
              isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

          Future<void> load() async {
            try {
              final data = await api.getAdminTeknisiShift();
              final list = (data['items'] as List? ?? [])
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              if (sheetCtx.mounted) {
                setSheetState(() {
                  items = list;
                  loading = false;
                  error = null;
                });
              }
            } catch (e) {
              if (sheetCtx.mounted) {
                setSheetState(() {
                  error = '$e';
                  loading = false;
                });
              }
            }
          }

          if (loading && items == null && error == null) {
            load();
          }

          final onDutyCount =
              (items ?? []).where((e) => e['is_on_duty'] == true).length;

          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.manage_accounts_outlined,
            iconColor: const Color(0xFF0E7490),
            title: 'Manajemen Shift Teknisi',
            subtitle: items == null
                ? 'Memuat daftar teknisi IT...'
                : '$onDutyCount dari ${items!.length} teknisi sedang On-Duty',
            body: loading
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : error != null
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(error!, style: TextStyle(color: textPrimary)),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: items!.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final tech = items![i];
                          final uid = (tech['id'] as num?)?.toInt() ?? 0;
                          final isOnDuty = tech['is_on_duty'] == true;
                          final activeTickets = tech['active_tickets'] ?? 0;
                          final completedMonth = tech['completed_month'] ?? 0;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isOnDuty
                                    ? _kKemenkesTurquoise
                                    : border,
                                width: isOnDuty ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: isOnDuty
                                      ? _kKemenkesTurquoise.withValues(alpha: 0.16)
                                      : border.withValues(alpha: 0.5),
                                  child: Icon(
                                    Icons.engineering_rounded,
                                    size: 20,
                                    color: isOnDuty ? _kAccentTeal : textMuted,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tech['name']?.toString() ?? '-',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Aktif: $activeTickets tiket • Selesai bulan ini: $completedMonth',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: isOnDuty,
                                  activeThumbColor: _kKemenkesTurquoise,
                                  onChanged: busyId == uid
                                      ? null
                                      : (val) async {
                                          setSheetState(() => busyId = uid);
                                          try {
                                            await api.toggleAdminOnDuty(
                                              isOnDuty: val,
                                              userId: uid,
                                            );
                                            if (sheetCtx.mounted) {
                                              setSheetState(() {
                                                tech['is_on_duty'] = val;
                                                busyId = null;
                                              });
                                            }
                                          } catch (e) {
                                            if (sheetCtx.mounted) {
                                              setSheetState(() => busyId = null);
                                            }
                                            if (context.mounted) {
                                              showGlassSnackBar(
                                                context,
                                                message: 'Gagal ubah shift: $e',
                                                backgroundColor:
                                                    LiquidGlassTokens.accentRed,
                                              );
                                            }
                                          }
                                        },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          );
        },
      );
    },
  );
}

// =========================================================================
// 4. BROADCAST PENGUMUMAN GANGGUAN MASSAL
// =========================================================================
Future<void> showBroadcastManagerSheet(
  BuildContext context, {
  required ApiService api,
}) async {
  final titleCtrl = TextEditingController();
  final msgCtrl = TextEditingController();
  String severity = 'warning';
  bool submitting = false;
  List<Map<String, dynamic>>? list;
  bool loading = true;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final textPrimary = isDark ? Colors.white : _kNavyText;
          final textMuted =
              isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
          final border =
              isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

          Future<void> reload() async {
            try {
              final data = await api.getAdminAnnouncements();
              if (sheetCtx.mounted) {
                setSheetState(() {
                  list = data;
                  loading = false;
                });
              }
            } catch (_) {
              if (sheetCtx.mounted) setSheetState(() => loading = false);
            }
          }

          if (loading && list == null) {
            reload();
          }

          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.campaign_outlined,
            iconColor: const Color(0xFFD97706),
            title: 'Broadcast Gangguan Massal',
            subtitle: 'Tampil otomatis di beranda seluruh user & teknisi',
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Judul Pengumuman *',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: titleCtrl,
                    style: TextStyle(color: textPrimary, fontSize: 14),
                    decoration: _solidInputDecoration(
                      isDark: isDark,
                      hint: 'Misal: Pemeliharaan SIMRS 14.00–14.30 WIB',
                      prefixIcon: Icons.title_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Pesan Detail *',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: msgCtrl,
                    minLines: 2,
                    maxLines: 3,
                    style: TextStyle(color: textPrimary, fontSize: 14),
                    decoration: _solidInputDecoration(
                      isDark: isDark,
                      hint: 'Jelaskan dampak & estimasi normal kembali...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final opt in [
                        ('info', 'Info', const Color(0xFF0284C7)),
                        ('warning', 'Peringatan', const Color(0xFFD97706)),
                        ('critical', 'Kritis', const Color(0xFFDC2626)),
                      ])
                        ChoiceChip(
                          label: Text(opt.$2),
                          selected: severity == opt.$1,
                          selectedColor: opt.$3.withValues(alpha: 0.18),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: severity == opt.$1 ? opt.$3 : textMuted,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => severity = opt.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (titleCtrl.text.trim().isEmpty ||
                                msgCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setSheetState(() => submitting = true);
                            try {
                              await api.createAdminAnnouncement(
                                title: titleCtrl.text,
                                message: msgCtrl.text,
                                severity: severity,
                                durationHours: 24,
                              );
                              titleCtrl.clear();
                              msgCtrl.clear();
                              await reload();
                            } finally {
                              if (sheetCtx.mounted) {
                                setSheetState(() => submitting = false);
                              }
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      backgroundColor: _kAccentTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      submitting ? 'Mengirim...' : 'Publikasikan Broadcast',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Divider(color: border),
                  const SizedBox(height: 10),
                  Text(
                    'Daftar Broadcast (${list?.length ?? 0})',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (list == null || list!.isEmpty)
                    Text(
                      'Belum ada broadcast pengumuman.',
                      style: TextStyle(fontSize: 13, color: textMuted),
                    )
                  else
                    ...list!.map((a) {
                      final id = (a['id'] as num?)?.toInt() ?? 0;
                      final active = a['is_active'] == true;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a['title']?.toString() ?? '-',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    a['message']?.toString() ?? '-',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: active,
                              activeThumbColor: _kKemenkesTurquoise,
                              onChanged: (_) async {
                                await api.toggleAdminAnnouncement(id);
                                await reload();
                              },
                            ),
                            IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFDC2626),
                                size: 20,
                              ),
                              onPressed: () async {
                                await api.deleteAdminAnnouncement(id);
                                await reload();
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  FocusManager.instance.primaryFocus?.unfocus();
  Future<void>.delayed(const Duration(milliseconds: 400), () {
    titleCtrl.dispose();
    msgCtrl.dispose();
  });
}

// =========================================================================
// 5. AUDIT TRAIL VIEWER
// =========================================================================
Future<void> showAuditLogsSheet(
  BuildContext context, {
  required ApiService api,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return FutureBuilder<List<Map<String, dynamic>>>(
        future: api.getAdminAuditLogs(limit: 50),
        builder: (sheetCtx, snap) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final textPrimary = isDark ? Colors.white : _kNavyText;
          final textMuted =
              isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
          final border =
              isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

          if (snap.connectionState == ConnectionState.waiting) {
            return _buildSolidSheetShell(
              context: sheetCtx,
              icon: Icons.history_edu_rounded,
              iconColor: _kAccentTeal,
              title: 'Audit Trail Aktivitas',
              subtitle: 'Memuat riwayat perubahan tiket...',
              body: const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          }

          final logs = snap.data ?? const [];
          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.history_edu_rounded,
            iconColor: _kAccentTeal,
            title: 'Audit Trail Aktivitas',
            subtitle: '${logs.length} entri perubahan terbaru',
            body: logs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Belum ada catatan audit.',
                      style: TextStyle(color: textMuted),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: logs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final log = logs[i];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kAccentTeal.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '#${log['ticket_no'] ?? '-'}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: _kAccentTeal,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${log['actor_name'] ?? 'Sistem'} • ${extractStatusLabel(log['status'], fallback: '-')}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              log['keterangan']?.toString() ?? '-',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: textPrimary,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${log['unit_kerja'] ?? '-'} • ${log['created_at'] ?? ''}',
                              style: TextStyle(fontSize: 11, color: textMuted),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      );
    },
  );
}

// =========================================================================
// 6. RESET PASSWORD USER / TEKNISI (MASTER USER)
// =========================================================================
Future<void> showResetPasswordSheet(
  BuildContext context, {
  required ApiService api,
  required int userId,
  required String userName,
  required String userEmail,
}) async {
  final passCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool obscure = true;
  bool saving = false;

  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          final textPrimary = isDark ? Colors.white : _kNavyText;

          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.lock_reset_rounded,
            iconColor: const Color(0xFF0E7490),
            title: 'Reset Password Akun',
            subtitle: '$userName ($userEmail)',
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Password Baru (Min. 6 karakter) *',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: passCtrl,
                      obscureText: obscure,
                      style: TextStyle(color: textPrimary, fontSize: 14.5),
                      validator: (v) => (v == null || v.trim().length < 6)
                          ? 'Minimal 6 karakter'
                          : null,
                      decoration: _solidInputDecoration(
                        isDark: isDark,
                        hint: 'Masukkan password baru...',
                        prefixIcon: Icons.key_rounded,
                      ).copyWith(
                        suffixIcon: IconButton(
                          tooltip: obscure
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          onPressed: () =>
                              setSheetState(() => obscure = !obscure),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            footer: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        saving ? null : () => Navigator.pop(sheetCtx, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              await api.resetAdminUserPassword(
                                userId: userId,
                                newPassword: passCtrl.text.trim(),
                              );
                              if (sheetCtx.mounted) {
                                Navigator.pop(sheetCtx, true);
                              }
                            } catch (e) {
                              setSheetState(() => saving = false);
                              if (context.mounted) {
                                showGlassSnackBar(
                                  context,
                                  message: 'Gagal reset password: $e',
                                  backgroundColor: LiquidGlassTokens.accentRed,
                                );
                              }
                            }
                          },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: _kAccentTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      saving ? 'Menyimpan...' : 'Simpan Password',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  FocusManager.instance.primaryFocus?.unfocus();
  Future<void>.delayed(const Duration(milliseconds: 400), () {
    passCtrl.dispose();
  });
  if (ok == true && context.mounted) {
    showGlassSnackBar(
      context,
      message: 'Password $userName berhasil direset.',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
    );
  }
}

/// Sheet Import Komplain Massal (Excel / CSV) — selaras dengan Web /upload_komplain.
Future<void> showImportKomplainExcelSheet(
  BuildContext context, {
  required ApiService api,
  required VoidCallback onImported,
}) async {
  PlatformFile? selectedFile;
  bool uploading = false;

  final importedMsg = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
          return _buildSolidSheetShell(
            context: sheetCtx,
            icon: Icons.upload_file_rounded,
            iconColor: const Color(0xFF0D9488),
            title: 'Import Komplain Excel',
            subtitle: 'Upload data komplain massal (.xlsx, .xls, .csv)',
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Unggah file Excel (.xlsx / .xls) atau CSV untuk mengimpor data komplain secara massal, selaras dengan fitur Upload Komplain di Web SIMRS.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: DashboardV2Tokens.subtitleText(sheetCtx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: uploading
                        ? null
                        : () async {
                            final res = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: const ['xlsx', 'xls', 'csv'],
                              withData: true,
                            );
                            if (res != null && res.files.isNotEmpty) {
                              setSheetState(
                                () => selectedFile = res.files.first,
                              );
                            }
                          },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : const Color(0xFFF0FDFA),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _kAccentTeal.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.table_chart_outlined,
                            color: _kAccentTeal,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedFile?.name ??
                                      'Pilih File Excel / CSV (.xlsx, .xls, .csv)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: DashboardV2Tokens.primaryText(
                                      sheetCtx,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  selectedFile != null
                                      ? '${(selectedFile!.size / 1024).toStringAsFixed(1)} KB • Ketuk untuk ganti'
                                      : 'Maksimal 10 MB',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DashboardV2Tokens.subtitleText(
                                      sheetCtx,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.folder_open_rounded,
                            color: _kAccentTeal,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            footer: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: uploading ? null : () => Navigator.pop(sheetCtx),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: uploading || selectedFile == null
                        ? null
                        : () async {
                            setSheetState(() => uploading = true);
                            try {
                              final res = await api
                                  .importAdminKomplainExcel(selectedFile!);
                              final msg = res['message']?.toString() ??
                                  'Import komplain berhasil diproses.';
                              if (sheetCtx.mounted) {
                                Navigator.pop(sheetCtx, msg);
                              }
                            } catch (e) {
                              setSheetState(() => uploading = false);
                              if (context.mounted) {
                                showGlassSnackBar(
                                  context,
                                  message: 'Gagal import Excel: $e',
                                  backgroundColor: LiquidGlassTokens.accentRed,
                                );
                              }
                            }
                          },
                    icon: uploading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: Text(
                      uploading ? 'Mengimpor...' : 'Mulai Import',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: _kAccentTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );

  if (importedMsg != null && context.mounted) {
    onImported();
    showGlassSnackBar(
      context,
      message: importedMsg,
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
    );
  }
}

// =========================================================================
// 8. TOOLS ADMIN: SELESAI TIKET BACKDATE (ASSIGN KOMPLAIN BELUM DITUTUP)
// =========================================================================
Future<void> showToolsFinishBackdateSheet(
  BuildContext context, {
  required ApiService api,
  required VoidCallback onFinished,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ToolsFinishBackdateSheet(
      parentContext: context,
      api: api,
      onFinished: onFinished,
    ),
  );
}

class _ToolsFinishBackdateSheet extends StatefulWidget {
  const _ToolsFinishBackdateSheet({
    required this.parentContext,
    required this.api,
    required this.onFinished,
  });

  final BuildContext parentContext;
  final ApiService api;
  final VoidCallback onFinished;

  @override
  State<_ToolsFinishBackdateSheet> createState() =>
      _ToolsFinishBackdateSheetState();
}

class _ToolsFinishBackdateSheetState extends State<_ToolsFinishBackdateSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>>? _items;
  bool _loading = true;
  String? _error;
  int? _busyAssignId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatAssignTimestamp(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) return 'Belum dimulai';
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text;
    final local = parsed.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd-$mm-${local.year} $hh:$min';
  }

  Future<void> _load({String? search}) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final query = (search ?? _searchCtrl.text).trim();
    try {
      final list = await widget.api.getAdminUnclosedAssignments(
        search: query.isEmpty ? null : query,
      );
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _confirmFinish(Map<String, dynamic> row) async {
    final komplainId = (row['komplain_id'] as num?)?.toInt() ?? 0;
    final assignId = (row['assign_id'] as num?)?.toInt() ?? 0;
    final ticketNo = row['ticket_no']?.toString() ?? '-';
    final techName = cleanDisplayName(
      row['teknisi_name']?.toString() ?? 'Teknisi',
    );
    if (komplainId <= 0 || assignId <= 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Tutup Penugasan (Backdate)?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Penugasan $techName pada tiket #$ticketNo akan ditutup (is_end = 1) sesuai alur Tools Admin Web RSAB. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _kAccentTeal,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Ya, Selesai'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyAssignId = assignId);
    try {
      final res = await widget.api.finishAdminBackdateAssignment(
        komplainId: komplainId,
        assignId: assignId,
      );
      widget.onFinished();
      if (widget.parentContext.mounted) {
        showGlassSnackBar(
          widget.parentContext,
          message: res['message']?.toString() ??
              'Penugasan #$ticketNo berhasil ditutup (backdate).',
          backgroundColor: LiquidGlassTokens.accentGreenAccessible,
          icon: Icons.check_circle_rounded,
        );
      }
      if (!mounted) return;
      setState(() => _busyAssignId = null);
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _busyAssignId = null);
      }
      if (widget.parentContext.mounted) {
        showGlassSnackBar(
          widget.parentContext,
          message: 'Gagal menyelesaikan penugasan: $e',
          backgroundColor: LiquidGlassTokens.accentRed,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : _kNavyText;
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final cardBg =
        isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
    final border =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return _buildSolidSheetShell(
      context: context,
      icon: Icons.build_circle_outlined,
      iconColor: const Color(0xFF0E7490),
      title: 'Tools: Selesai Tiket (Backdate)',
      subtitle: _items == null
          ? 'Memuat penugasan belum ditutup...'
          : '${_items!.length} penugasan teknisi berstatus belum ditutup (is_end = 0)',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    style: TextStyle(color: textPrimary, fontSize: 13.5),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (v) => _load(search: v),
                    decoration: _solidInputDecoration(
                      isDark: isDark,
                      hint: 'Cari no. tiket, unit, atau teknisi...',
                      prefixIcon: Icons.search_rounded,
                    ).copyWith(
                      suffixIcon: _searchCtrl.text.trim().isNotEmpty
                          ? IconButton(
                              tooltip: 'Bersihkan pencarian',
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: textMuted,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                _load(search: '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loading ? null : () => _load(),
                  style: FilledButton.styleFrom(
                    backgroundColor: _kAccentTeal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Cari'),
                ),
              ],
            ),
          ),
          Flexible(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: textPrimary),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => _load(),
                              icon: const Icon(Icons.refresh_rounded, size: 16),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    : (_items ?? const []).isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 46,
                                  color: Color(0xFF15803D),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Semua Penugasan Sudah Tertutup',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tidak ada tiket selesai yang memiliki assign teknisi menggantung.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: textMuted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(
                              16,
                              4,
                              16,
                              16,
                            ),
                            itemCount: _items!.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final row = _items![i];
                              final assignId =
                                  (row['assign_id'] as num?)?.toInt() ?? 0;
                              final busy = _busyAssignId == assignId;
                              final ticketNo =
                                  row['ticket_no']?.toString() ?? '-';
                              final techName = cleanDisplayName(
                                row['teknisi_name']?.toString() ?? '-',
                              );
                              final unit = row['unit_kerja']?.toString() ?? '-';
                              final kerusakan =
                                  row['kerusakan']?.toString() ?? '-';
                              final status = row['status']?.toString() ?? '-';
                              final prosesLabel = _formatAssignTimestamp(
                                row['assign_proses_at'] ?? row['proses_at'],
                              );

                              return Container(
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '#$ticketNo • $unit',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                              color: textPrimary,
                                            ),
                                          ),
                                        ),
                                        TicketStatusBadge(
                                          status: status,
                                          compact: true,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      kerusakan,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Teknisi: $techName\nMulai Proses: $prosesLabel',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: textMuted,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        FilledButton.icon(
                                          onPressed: busy
                                              ? null
                                              : () => _confirmFinish(row),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: _kAccentTeal,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          icon: busy
                                              ? const SizedBox(
                                                  width: 14,
                                                  height: 14,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons
                                                      .check_circle_outline_rounded,
                                                  size: 16,
                                                ),
                                          label: const Text(
                                            'Selesai',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
