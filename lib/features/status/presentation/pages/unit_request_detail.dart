import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/components/ticket_attachment.dart';
import 'package:req_rsab/services/api_service.dart';

Future<void> showUnitRequest(
  BuildContext context,
  ApiService api,
  Map<String, dynamic> ticket,
) async {
  final code = (ticket['ticket_no'] ?? ticket['no_tiket'] ?? '')
      .toString()
      .trim();
  if (code.isEmpty) {
    showGlassSnackBar(context, message: 'Nomor tiket tidak tersedia.');
    return;
  }
  late final future = api.getPermintaanStatus(code);
  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(
        children: [
          ListTile(
            title: const Text('Detail Permintaan'),
            trailing: IconButton(
              tooltip: 'Tutup',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              child: FutureBuilder<TicketDetail>(
                future: future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData) {
                    return const Text(
                      'Detail belum berhasil dimuat. Tutup dan buka lagi tiket untuk mencoba kembali.',
                    );
                  }
                  return UnitRequestDetail(
                    code: code,
                    result: snapshot.requireData,
                    summary: ticket,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class UnitRequestDetail extends StatelessWidget {
  const UnitRequestDetail({
    super.key,
    required this.code,
    required this.result,
    this.summary = const {},
    this.onCancel,
  });
  final String code;
  final TicketDetail result;
  final Map<String, dynamic> summary;
  final VoidCallback? onCancel;

  String read(Map data, List<String> keys) {
    for (final key in keys) {
      final raw = data[key];
      if (raw == null) continue;
      final value = raw is Map
          ? extractStatusLabel(raw)
          : raw.toString().trim();
      if (value.isNotEmpty && value != '-' && value.toLowerCase() != 'null') {
        return value;
      }
    }
    return '';
  }

  List<dynamic> _normalizeFiles(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw.where((e) => e != null && '$e'.trim().isNotEmpty).toList();
    }
    if (raw is Map) return [raw];
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty || trimmed == 'null' || trimmed == '[]') {
        return const [];
      }
      if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
        try {
          return _normalizeFiles(jsonDecode(trimmed));
        } catch (_) {}
      }
      if (trimmed.contains(',') && !trimmed.contains('://')) {
        return trimmed
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return [trimmed];
    }
    return const [];
  }

  List<Widget> attachments(dynamic value) {
    final list = _normalizeFiles(value);
    return [
      for (final item in list)
        if (item is Map && (item['url'] != null || item['path'] != null))
          TicketAttachment(file: item)
        else if (item is String && item.trim().isNotEmpty)
          TicketAttachment(
            file: {'url': item, 'name': item.split('/').last},
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final data = {...summary, ...result.detail};
    final status = read(data, [
      'status_name',
      'nama_status',
      'display_status',
      'status',
    ]);
    final files = attachments(
      data['file_dukung_urls'] ?? data['file_dukung'] ?? data['file_upload'],
    );
    final outputs = attachments(data['file_urls'] ?? data['file']);
    final title = Theme.of(context).textTheme.titleMedium;
    final label = Theme.of(context).textTheme.bodySmall;
    final seconds = int.tryParse('${data['remaining_seconds']}') ?? 0;
    final info = {
      if (seconds > 0 && data['is_expired'] != true)
        'Sisa Waktu Sesi 24 Jam':
            '${seconds ~/ 3600} jam ${seconds % 3600 ~/ 60} menit',
      'Catatan Kendala': read(data, ['pending_note']),
      'Tanggal Pengajuan': read(data, [
        'created_at',
        'tanggal',
        'tanggal_pengajuan',
      ]),
      'Pemohon': read(data, ['pic', 'nama_pengusul', 'pemohon']),
      'Unit Kerja': read(data, [
        'unit_kerja',
        'unit_kerja_internal',
        'ruangan',
      ]),
      'Jenis Permintaan': read(data, ['jenis_permintaan', 'jenis_form']),
      'Judul Permintaan': read(data, ['judul', 'permintaan']),
      'Keterangan': read(data, ['keterangan', 'deskripsi']),
      'Estimasi selesai': read(data, ['eta_form', 'tanggal_estimasi', 'eta']),
      'Diselesaikan oleh': read(data, ['completed_by']),
      'Tanggal selesai': read(data, ['selesai_at']),
    };
    return GlassCard(
      quality: GlassQuality.fallback,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Status Permintaan', style: label),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text('#$code', style: title),
              TicketStatusBadge(
                status: status.isEmpty ? 'Status tidak tersedia' : status,
                compact: true,
              ),
            ],
          ),
          if (data['is_expired'] == true)
            const Text('Permintaan telah kedaluwarsa.'),
          for (final field in info.entries)
            if (field.value.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(field.key, style: label),
              Text(field.value),
            ],
          if (onCancel != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.cancel_outlined, size: 19),
                label: const Text(
                  'Batalkan Permintaan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: const Color(0xFFDC2626),
                  backgroundColor: const Color(0xFFDC2626).withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.16
                        : 0.08,
                  ),
                  side: const BorderSide(
                    color: Color(0xFFDC2626),
                    width: 1.4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          const Divider(height: 28),
          Text('Lampiran Saya', style: title),
          if (files.isEmpty)
            const Text('Tidak ada lampiran yang tersedia.')
          else
            ...files,
          if (outputs.isNotEmpty) ...[
            Text('Lampiran Hasil IT', style: title),
            ...outputs,
          ],
          const Divider(height: 28),
          Row(
            children: [
              Icon(
                Icons.history_rounded,
                size: 18,
                color: DashboardV2Tokens.primaryIcon(context),
              ),
              const SizedBox(width: 8),
              Text(
                'Histori Tiket',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (result.history.isEmpty)
            Text(
              'Belum ada riwayat yang tersedia.',
              style: TextStyle(
                fontSize: 12.5,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          for (final item in result.history) _history(item, context),
        ],
      ),
    );
  }

  Widget _history(Map item, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final files = attachments(item['file_urls'] ?? item['file']);
    final status = read(item, ['status_name', 'nama_status', 'status']);
    final date = read(item, ['created_at', 'tanggal']);
    final author = read(item, ['user_name']);
    final note = read(item, ['keterangan', 'catatan']);
    final eta = read(item, ['eta_form', 'tanggal_estimasi', 'eta']);
    final displayStatus = status.isEmpty ? 'Pembaruan' : status;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.90),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5, right: 10),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        author.isNotEmpty
                            ? '$displayStatus • $author'
                            : displayStatus,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                    ),
                    if (date.isNotEmpty)
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: DashboardV2Tokens.chevronColor(context),
                        ),
                      ),
                  ],
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 12,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ],
                if (eta.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Estimasi selesai: $eta',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
                if (files.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Lampiran Hasil IT',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                  ...files,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
