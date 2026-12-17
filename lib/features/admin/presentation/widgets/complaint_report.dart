import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/network/api_client.dart';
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
  const ComplaintReport({super.key});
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
      if (date == null || date.isBefore(range.start) || date.isAfter(range.end))
        return false;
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

  Widget filter(String label, List<String> keys) {
    final choices = rows.expand((r) => values(r, keys)).toSet().toList()
      ..sort();
    return PopupMenuButton<String>(
      onSelected: (v) => setState(() {
        if (v.isEmpty) {
          filters.remove(label);
        } else {
          filters[label] = v;
        }
      }),
      itemBuilder: (_) => [
        PopupMenuItem(value: '', child: Text('Semua $label')),
        for (final s in choices) PopupMenuItem(value: s, child: Text(s)),
      ],
      child: Chip(
        label: Text(filters[label] ?? label, overflow: TextOverflow.ellipsis),
        avatar: const Icon(Icons.expand_more, size: 18),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final short = MaterialLocalizations.of(context).formatShortDate;
    final shown = rows.where(matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Laporan Komplain',
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang laporan',
              onPressed: loading ? null : () => loadPage(reset: true),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        FutureBuilder<Map>(
          future: summary,
          builder: (context, snapshot) {
            if (snapshot.hasError)
              return const Text(
                'Rekap belum tersedia. Coba muat ulang laporan.',
              );
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final data = snapshot.data!;
            return LayoutBuilder(
              builder: (_, box) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final metric in ComplaintReportApi.metrics.entries)
                    SizedBox(
                      width: box.maxWidth >= 300
                          ? (box.maxWidth - 8) / 2
                          : box.maxWidth,
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                metric.key,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium,
                              ),
                              Text(
                                '${metric.value.map((k) => data[k]).whereType<Object>().firstOrNull ?? '—'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: exporting ? null : export,
          icon: const Icon(Icons.download_rounded),
          label: Text(exporting ? 'Mengunduh…' : 'Export Excel'),
        ),
        if (message != null) Text(message!),
        const SizedBox(height: 12),
        Text(
          'Filter hanya berlaku pada daftar yang sudah dimuat. Rekap dan Excel mengikuti data server.',
          style: theme.textTheme.bodySmall,
        ),
        Wrap(
          spacing: 6,
          children: [
            ActionChip(
              onPressed: selectDates,
              avatar: const Icon(Icons.date_range, size: 17),
              label: Text(
                dates == null
                    ? 'Tanggal'
                    : '${short(dates!.start)} – ${short(dates!.end)}',
              ),
            ),
            for (final e in fields.entries) filter(e.key, e.value),
            if (dates != null || filters.isNotEmpty)
              TextButton(
                onPressed: () => setState(() {
                  dates = null;
                  filters.clear();
                  summary = api.summary();
                }),
                child: const Text('Reset filter'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Daftar komplain (${shown.length})',
          style: theme.textTheme.titleMedium,
        ),
        if (shown.isEmpty && !loading && !failed)
          const Text('Tidak ada komplain yang sesuai.'),
        for (final row in shown)
          Card(
            child: ExpansionTile(
              title: Text(
                textOf(row, ['kerusakan', 'judul_kerusakan', 'judul']),
              ),
              subtitle: Text(
                '${textOf(row, ['ticket_no', 'no_tiket', 'ticketNo'])} · ${textOf(row, fields['Status']!)}',
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(dateOf(row)),
                Text(
                  'Unit: ${textOf(row, ['unit_kerja_internal', 'unit_kerja', 'lokasi_external'])}',
                ),
                for (final f in fields.entries.skip(1))
                  Text('${f.key}: ${textOf(row, f.value)}'),
                if (row['proses_at'] != null)
                  Text('Diproses: ${row['proses_at']}'),
                if (row['selesai_at'] != null)
                  Text('Selesai: ${row['selesai_at']}'),
                if (row['keterangan'] != null) Text('${row['keterangan']}'),
              ],
            ),
          ),
        if (loading)
          const LinearProgressIndicator()
        else if (failed || page < lastPage)
          TextButton(
            onPressed: () => loadPage(),
            child: Text(
              failed ? 'Gagal memuat daftar. Coba lagi' : 'Muat lebih banyak',
            ),
          ),
      ],
    );
  }
}
