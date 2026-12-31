import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/ui/components/components.dart';
import '../../../../core/ui/tokens/liquid_glass_tokens.dart';
import 'admin_request_list.dart' show requestDay;

class ComplaintReportApi {
  const ComplaintReportApi(this.client);
  final MobileApiClient client;

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<Map> summary({DateTimeRange? dates}) async {
    final query = dates == null
        ? null
        : {
            'tanggal_awal': _isoDate(dates.start),
            'tanggal_akhir': _isoDate(dates.end),
          };
    final response = await client.dio.get(
      'admin/laporan-komplain/rekap',
      queryParameters: query,
    );
    final body = response.data;
    if (body is! Map || body['success'] == false || body['status'] == false) {
      throw const FormatException();
    }
    final data = body['data'] ?? body;
    if (data is! Map) throw const FormatException();
    final result = data['rekap'] ?? data;
    if (result is! Map ||
        !metrics.values.expand((v) => v).any(result.containsKey)) {
      throw const FormatException();
    }
    return result;
  }

  static const metrics = {
    'Hari ini': ['hari', 'hari_ini', 'today'],
    'Minggu ini': ['minggu', 'minggu_ini', 'this_week'],
    'Bulan ini': ['bulan', 'bulan_ini', 'this_month'],
    'Selesai < 15 menit': ['kurang_15', 'kurang_15_menit', 'selesai_15'],
    'Selesai < 30 menit': ['kurang_30', 'kurang_30_menit', 'selesai_30'],
    'Rata-rata': ['rata_rata', 'average'],
  };

  Future<({Uint8List bytes, String extension})> excel() async {
    final response = await client.dio.get<List<int>>(
      'admin/komplain/export',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = Uint8List.fromList(response.data ?? []);
    if (bytes.length >= 4 &&
        ByteData.sublistView(bytes).getUint32(0) == 0x504b0304) {
      return (bytes: bytes, extension: 'xlsx');
    }
    if (bytes.length >= 8 &&
        ByteData.sublistView(bytes).getUint32(0) == 0xd0cf11e0) {
      return (bytes: bytes, extension: 'xls');
    }
    throw const FormatException('Respons server bukan file Excel.');
  }
}

class ComplaintReport extends ConsumerStatefulWidget {
  const ComplaintReport({
    super.key,
    this.showHeader = true,
    this.inModalSheet = false,
    this.onClose,
  });

  final bool showHeader;
  final bool inModalSheet;
  final VoidCallback? onClose;

  @override
  ConsumerState<ComplaintReport> createState() => _ComplaintReportState();
}

class _ComplaintReportState extends ConsumerState<ComplaintReport> {
  late final api = ComplaintReportApi(ref.read(apiClientProvider));
  late Future<Map> summary;
  final rows = <Map<String, dynamic>>[];
  final filters = <String, String>{};
  DateTimeRange? dates;
  bool exporting = false, loading = false, failed = false;
  int page = 0, lastPage = 1;
  String? message;

  @override
  void initState() {
    super.initState();
    summary = api.summary();
    loadPage();
  }

  Future<void> loadPage({bool reset = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      failed = false;
      if (reset) {
        page = 0;
        rows.clear();
        summary = api.summary(dates: dates);
      }
    });
    try {
      final result = await ref
          .read(adminRepositoryProvider)
          .complaints(page: page + 1, perPage: 50);
      if (!mounted) return;
      rows.addAll(result.items.map((item) => item.raw));
      page++;
      lastPage = result.items.isEmpty ? page : result.lastPage;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> export() async {
    if (exporting) return;
    setState(() {
      exporting = true;
      message = null;
    });
    try {
      final file = await api.excel();
      if (!mounted) return;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final saved = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan laporan komplain',
        fileName: 'laporan-komplain-$today.${file.extension}',
        bytes: file.bytes,
      );
      if (saved != null) message = 'Laporan berhasil disimpan.';
    } on FormatException {
      message = 'Server tidak mengirim file Excel. Coba lagi.';
    } catch (_) {
      message = 'Gagal mengunduh atau menyimpan laporan. Coba lagi.';
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  static const fields = {
    'Status': ['status_name', 'status', 'nama_status'],
    'Kategori': ['kategori', 'permintaan_komplain', 'permintaan'],
    'Ruangan': ['ruangan', 'nama_ruangan', 'ruangan_internal'],
    'Teknisi': ['teknisi', 'nama_teknisi'],
  };

  List<String> values(Map row, List<String> keys) {
    final raw = keys
        .map((k) => row[k])
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .firstOrNull;
    return (raw is List ? raw : [raw])
        .map((v) => v is Map ? v['name'] ?? v['nama'] : v)
        .whereType<Object>()
        .map((v) => v.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  String textOf(Map row, List<String> keys) {
    final names = values(row, keys);
    return names.isEmpty ? '—' : names.join(', ');
  }

  String dateOf(Map row) =>
      textOf(row, ['created_at', 'tanggal', 'tanggal_dibuat']);
  bool matches(Map row) {
    final range = dates;
    if (range != null) {
      final date = requestDay(dateOf(row));
      if (date == null || date.isBefore(range.start) || date.isAfter(range.end)) {
        return false;
      }
    }
    return filters.entries.every(
      (e) => values(row, fields[e.key]!).contains(e.value),
    );
  }

  Future<void> selectDates() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: dates,
      helpText: 'Tanggal komplain',
      saveText: 'Terapkan',
    );
    if (mounted && picked != null) {
      setState(() {
        dates = picked;
        summary = api.summary(dates: picked);
      });
    }
  }

  static IconData _fieldIcon(String label) => switch (label) {
        'Status' => Icons.flag_outlined,
        'Kategori' => Icons.category_outlined,
        'Ruangan' => Icons.meeting_room_outlined,
        'Teknisi' => Icons.engineering_outlined,
        _ => Icons.filter_list_rounded,
      };

  static IconData _metricIcon(String label) => switch (label) {
        'Hari ini' => Icons.today_rounded,
        'Minggu ini' => Icons.date_range_rounded,
        'Bulan ini' => Icons.calendar_month_rounded,
        'Selesai < 15 menit' => Icons.bolt_rounded,
        'Selesai < 30 menit' => Icons.timer_outlined,
        'Rata-rata' => Icons.analytics_outlined,
        _ => Icons.insert_chart_outlined_rounded,
      };

  Widget _buildFilterDropdown(String label, List<String> keys) {
    final allLabel = 'Semua $label';
    final choices = rows.expand((r) => values(r, keys)).toSet().toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final items = <String>[allLabel, ...choices];
    final current = filters[label];
    final safeValue = (current != null && items.contains(current))
        ? current
        : allLabel;

    return GlassDropdownField<String>(
      fieldKey: ValueKey('report-filter-${label.toLowerCase()}'),
      value: safeValue,
      items: items,
      hintText: label,
      prefixIcon: _fieldIcon(label),
      isActive: safeValue != allLabel,
      menuMaxHeight: 300,
      onChanged: (v) => setState(() {
        if (v == null || v == allLabel) {
          filters.remove(label);
        } else {
          filters[label] = v;
        }
      }),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: DashboardV2Tokens.primaryText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final primaryText = DashboardV2Tokens.primaryText(context);
    final subtitleText = DashboardV2Tokens.subtitleText(context);
    final short = MaterialLocalizations.of(context).formatShortDate;
    final shown = rows.where(matches).toList();
    final hasActiveFilter = dates != null || filters.isNotEmpty;

    final header = widget.showHeader
        ? Padding(
            padding: widget.inModalSheet
                ? const EdgeInsets.fromLTRB(20, 4, 10, 8)
                : EdgeInsets.zero,
            child: Row(
              children: [
                if (widget.inModalSheet) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.assessment_outlined,
                      size: 19,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    'Laporan Komplain',
                    style: TextStyle(
                      fontSize: widget.inModalSheet ? 18 : 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: primaryText,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang laporan',
                  onPressed: loading ? null : () => loadPage(reset: true),
                  icon: Icon(Icons.refresh_rounded, color: accent, size: 22),
                ),
                if (widget.onClose != null)
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: widget.onClose,
                    icon: Icon(Icons.close_rounded, color: primaryText, size: 22),
                  ),
              ],
            ),
          )
        : null;

    final bodyContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Ringkasan Rekap (grid 2 kolom sama tinggi)
        FutureBuilder<Map>(
          future: summary,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return GlassSurface(
                variant: GlassSurfaceVariant.frosted,
                tier: GlassSurfaceTier.simulated,
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 18,
                      color: subtitleText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rekap belum tersedia. Coba muat ulang laporan.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: subtitleText,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            if (!snapshot.hasData) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.14),
                  ),
                ),
              );
            }
            final data = snapshot.data!;
            final entries = ComplaintReportApi.metrics.entries.toList();

            Widget buildMetricCard(MapEntry<String, List<String>> metric) {
              final valueText =
                  '${metric.value.map((k) => data[k]).whereType<Object>().firstOrNull ?? '—'}';
              return GlassSurface(
                variant: GlassSurfaceVariant.frosted,
                tier: GlassSurfaceTier.simulated,
                borderRadius: BorderRadius.circular(18),
                borderColor: LiquidGlassTokens.kemenkesTurquoise
                    .withValues(alpha: isDark ? 0.24 : 0.18),
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            metric.key,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: subtitleText,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          _metricIcon(metric.key),
                          size: 16,
                          color: accent.withValues(alpha: 0.85),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: accent,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              );
            }

            return LayoutBuilder(
              builder: (_, box) {
                if (box.maxWidth < 280) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < entries.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        buildMetricCard(entries[i]),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (int i = 0; i < entries.length; i += 2) ...[
                      if (i > 0) const SizedBox(height: 10),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: buildMetricCard(entries[i])),
                            const SizedBox(width: 10),
                            Expanded(
                              child: i + 1 < entries.length
                                  ? buildMetricCard(entries[i + 1])
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),

        const SizedBox(height: 14),

        // 2. Aksi Export Excel
        GlassButton(
          variant: GlassButtonVariant.primary,
          isLoading: exporting,
          onPressed: exporting ? null : export,
          icon: Icons.file_download_outlined,
          label: exporting ? 'Mengunduh…' : 'Export Excel',
        ),
        if (message != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: (message!.startsWith('Laporan berhasil')
                      ? LiquidGlassTokens.accentGreenAccessible
                      : LiquidGlassTokens.accentRed)
                  .withValues(alpha: isDark ? 0.18 : 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  message!.startsWith('Laporan berhasil')
                      ? Icons.check_circle_outline_rounded
                      : Icons.error_outline_rounded,
                  size: 16,
                  color: message!.startsWith('Laporan berhasil')
                      ? LiquidGlassTokens.accentGreenAccessible
                      : LiquidGlassTokens.accentRed,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: message!.startsWith('Laporan berhasil')
                          ? LiquidGlassTokens.accentGreenAccessible
                          : LiquidGlassTokens.accentRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        // 3. Card Filter Terpadu (selaras dengan Daftar Tiket)
        GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filter Laporan',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),
                  if (hasActiveFilter)
                    TextButton.icon(
                      onPressed: () => setState(() {
                        dates = null;
                        filters.clear();
                        summary = api.summary();
                      }),
                      style: TextButton.styleFrom(
                        foregroundColor: accent,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                      ),
                      icon: const Icon(Icons.restart_alt_rounded, size: 15),
                      label: const Text(
                        'Reset Filter',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              GlassDropdownTrigger(
                label: dates == null
                    ? 'Semua Tanggal'
                    : '${short(dates!.start)} – ${short(dates!.end)}',
                prefixIcon: Icons.date_range_rounded,
                isActive: dates != null,
                semanticLabel: 'Filter Rentang Tanggal',
                onTap: selectDates,
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, box) {
                  final entries = fields.entries.toList();
                  if (box.maxWidth < 380) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < entries.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _buildFilterDropdown(entries[i].key, entries[i].value),
                        ],
                      ],
                    );
                  }
                  return Column(
                    children: [
                      for (int i = 0; i < entries.length; i += 2) ...[
                        if (i > 0) const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildFilterDropdown(
                                entries[i].key,
                                entries[i].value,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: i + 1 < entries.length
                                  ? _buildFilterDropdown(
                                      entries[i + 1].key,
                                      entries[i + 1].value,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Filter berlaku pada daftar yang sudah dimuat. Rekap & Excel mengikuti data server.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: subtitleText,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // 4. Daftar Komplain
        Text(
          'Daftar Komplain (${shown.length})',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: primaryText,
          ),
        ),
        const SizedBox(height: 10),
        if (shown.isEmpty && !loading && !failed)
          GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.simulated,
            borderRadius: BorderRadius.circular(18),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, size: 32, color: accent),
                const SizedBox(height: 8),
                Text(
                  'Tidak ada komplain yang sesuai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: subtitleText,
                  ),
                ),
              ],
            ),
          ),
        for (final row in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassSurface(
              variant: GlassSurfaceVariant.frosted,
              tier: GlassSurfaceTier.simulated,
              borderRadius: BorderRadius.circular(18),
              borderColor: LiquidGlassTokens.kemenkesTurquoise
                  .withValues(alpha: isDark ? 0.22 : 0.16),
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                child: Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    iconColor: accent,
                    collapsedIconColor: subtitleText,
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '#${textOf(row, ['ticket_no', 'no_tiket', 'ticketNo'])}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: primaryText,
                              ),
                            ),
                            TicketStatusBadge(
                              status: textOf(row, fields['Status']!),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          textOf(row, ['kerusakan', 'judul_kerusakan', 'judul']),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        dateOf(row),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: subtitleText,
                        ),
                      ),
                    ),
                    children: [
                      Divider(
                        height: 12,
                        color: primaryText.withValues(alpha: 0.08),
                      ),
                      _buildDetailRow(
                        context,
                        label: 'Unit Kerja',
                        value: textOf(
                          row,
                          ['unit_kerja_internal', 'unit_kerja', 'lokasi_external'],
                        ),
                      ),
                      for (final f in fields.entries.skip(1))
                        _buildDetailRow(
                          context,
                          label: f.key,
                          value: textOf(row, f.value),
                        ),
                      if (row['proses_at'] != null)
                        _buildDetailRow(
                          context,
                          label: 'Diproses',
                          value: '${row['proses_at']}',
                        ),
                      if (row['selesai_at'] != null)
                        _buildDetailRow(
                          context,
                          label: 'Selesai',
                          value: '${row['selesai_at']}',
                        ),
                      if (row['keterangan'] != null)
                        _buildDetailRow(
                          context,
                          label: 'Keterangan',
                          value: '${row['keterangan']}',
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                minHeight: 5,
                color: accent,
                backgroundColor: accent.withValues(alpha: 0.14),
              ),
            ),
          )
        else if (failed || page < lastPage)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: GlassButton(
              variant: GlassButtonVariant.glass,
              icon: failed ? Icons.refresh_rounded : Icons.expand_more_rounded,
              onPressed: () => loadPage(),
              label: failed
                  ? 'Gagal memuat daftar. Coba lagi'
                  : 'Muat lebih banyak',
            ),
          ),
      ],
    );

    if (widget.inModalSheet) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?header,
          Divider(height: 1, color: primaryText.withValues(alpha: 0.08)),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              child: bodyContent,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null) ...[
          header,
          const SizedBox(height: 10),
        ],
        bodyContent,
      ],
    );
  }
}
