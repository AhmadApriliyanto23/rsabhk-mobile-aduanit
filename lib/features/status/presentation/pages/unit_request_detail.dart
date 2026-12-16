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
  });
  final String code;
  final TicketDetail result;
  final Map<String, dynamic> summary;

  String read(Map data, List<String> keys) {
    for (final key in keys) {
      final value = data[key]?.toString().trim();
      if (value != null && value.isNotEmpty && value != '-') return value;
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
          Text('Riwayat Permintaan', style: title),
          if (result.history.isEmpty)
            const Text('Belum ada riwayat yang tersedia.'),
          for (final item in result.history) _history(item, context),
        ],
      ),
    );
  }

  Widget _history(Map item, BuildContext context) {
    final files = attachments(item['file_urls']);
    final status = read(item, ['status_name', 'nama_status', 'status']);
    final meta = [
      read(item, ['created_at', 'tanggal']),
      read(item, ['user_name']),
    ].where((s) => s.isNotEmpty).join(' · ');
    final note = read(item, ['keterangan', 'catatan']);
    final eta = read(item, ['eta_form', 'tanggal_estimasi', 'eta']);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            status.isEmpty ? 'Pembaruan' : status,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          if (meta.isNotEmpty)
            Text(meta, style: Theme.of(context).textTheme.bodySmall),
          if (note.isNotEmpty) Text(note),
          if (eta.isNotEmpty) Text('Estimasi selesai: $eta'),
          if (files.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Lampiran Hasil IT'),
            ...files,
          ],
        ],
      ),
    );
  }
}
