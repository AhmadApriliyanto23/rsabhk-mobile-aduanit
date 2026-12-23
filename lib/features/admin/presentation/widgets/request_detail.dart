import 'dart:convert';

import 'package:flutter/material.dart';
import '../../../../core/ui/components/ticket_attachment.dart';
import '../../../../core/ui/components/ticket_status_badge.dart';
import '../../../../services/api_service.dart';
import '../models/admin_models.dart';
import 'history_email_button.dart';

class RequestDetail extends StatelessWidget {
  const RequestDetail({
    super.key,
    required this.ticket,
    required this.future,
    required this.row,
  });
  final AdminTicket ticket;
  final Future<TicketDetail?> future;
  final Widget Function(String, String) row;

  @override
  Widget build(BuildContext context) => FutureBuilder<TicketDetail?>(
    future: future,
    builder: (context, snapshot) {
      final data = snapshot.data?.detail ?? {};
      final history = snapshot.data?.history ?? [];
      final loaded = snapshot.connectionState == ConnectionState.done;
      final heading = Theme.of(context).textTheme.titleSmall;
      String field(List<String> keys, String fallback) {
        for (final key in keys) {
          final text = data[key]?.toString().trim();
          if (text != null && text.isNotEmpty) return text;
        }
        return fallback;
      }

      final kind = field(
        ['jenis_permintaan', 'jenis_form'],
        switch (ticket.ticketNo.split('').firstOrNull) {
          'A' => 'Pembuatan aplikasi baru',
          'R' => 'Pengembangan aplikasi',
          'D' => 'Permintaan data',
          _ => 'Permintaan aplikasi/data',
        },
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row('Pemohon', field(['pic', 'nama_pengusul'], ticket.pelapor)),
          row('Unit Kerja', field(['unit_kerja'], ticket.unitKerja)),
          row('Email', field(['email', 'email_pemohon', 'email_pic'], '-')),
          row(
            'No. Telepon',
            field(['telephone', 'no_telepon', 'no_telpon'], ticket.noTelepon),
          ),
          row('Tanggal Dibuat', ticket.tanggal),
          row('Jenis Permintaan', kind),
          row('Judul Permintaan', field(['judul', 'permintaan'], ticket.judul)),
          row('Keterangan', field(['keterangan'], ticket.keterangan)),
          if (data['eta_form'] != null || data['tanggal_estimasi'] != null)
            row(
              'Estimasi selesai',
              '${data['eta_form'] ?? data['tanggal_estimasi']}',
            ),
          const Divider(height: 22),
          if (!loaded)
            const LinearProgressIndicator()
          else if (snapshot.data == null)
            const Text(
              'Detail dan lampiran belum berhasil dimuat. Buka kembali tiket untuk mencoba lagi.',
            )
          else ...[
            Text('Lampiran Pemohon', style: heading),
            _files(
              data['file_dukung_urls'] ??
                  data['file_dukung'] ??
                  data['file_upload'],
              empty: 'Tidak ada lampiran pemohon.',
            ),
            const Divider(height: 22),
            Text('Riwayat Permintaan', style: heading),
            if (history.isEmpty) const Text('Belum ada riwayat yang tersedia.'),
            for (final item in history)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    row(
                      '${item['created_at'] ?? item['tanggal'] ?? ''}',
                      extractStatusLabel(
                        item['status_name'] ??
                            item['nama_status'] ??
                            item['status'],
                        fallback: 'Perubahan status',
                      ),
                    ),
                    if (item['user_name'] != null || item['user_input'] != null)
                      Text('${item['user_name'] ?? item['user_input']}'),
                    if (item['keterangan'] != null || item['catatan'] != null)
                      Text('${item['keterangan'] ?? item['catatan']}'),
                    _files(item['file_urls'] ?? item['file']),
                    HistoryEmailButton(
                      key: ValueKey(item['history_id'] ?? item['id'] ?? item),
                      history: item,
                      ticketNo: ticket.ticketNo,
                    ),
                  ],
                ),
              ),
          ],
        ],
      );
    },
  );

  List<dynamic> _normalizeFileEntries(dynamic raw) {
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
          return _normalizeFileEntries(jsonDecode(trimmed));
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

  Widget _files(dynamic raw, {String? empty}) {
    final files = _normalizeFileEntries(raw);
    if (files.isEmpty) {
      return empty == null ? const SizedBox.shrink() : Text(empty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in files)
          TicketAttachment(
            file: entry is Map
                ? entry
                : {
                    'url': entry.toString(),
                    'name': entry.toString().split('/').last,
                  },
          ),
      ],
    );
  }
}
