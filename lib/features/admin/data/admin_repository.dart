import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../komplain/data/ticket_models.dart';

import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';

class AdminDashboardKomplainData {
  const AdminDashboardKomplainData({
    required this.bulan,
    required this.dibuat,
    this.ditugaskan = 0,
    required this.proses,
    required this.pending,
    required this.menungguUlasan,
    required this.selesai,
    required this.total,
    required this.teknisiPerforma,
    this.teknisiRanking,
    required this.teknisiList,
    required this.statuses,
  });

  final String bulan;
  final int dibuat;
  final int ditugaskan;
  final int proses;
  final int pending;
  final int menungguUlasan;
  final int selesai;
  final int total;
  final List<Map<String, dynamic>> teknisiPerforma;
  final List<Map<String, dynamic>>? teknisiRanking;
  final List<Map<String, dynamic>> teknisiList;
  final List<Map<String, dynamic>> statuses;
}

class AdminRepository {
  AdminRepository(this._api);

  final MobileApiClient _api;

  Future<AdminDashboardKomplainData> getDashboardKomplain({
    required String bulan,
  }) async {
    final res = await _api.get('$_base/dashboard', query: {'bulan': bulan});
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    final summary = Map<String, dynamic>.from(data['summary'] as Map? ?? data);
    int count(String key) => int.tryParse('${summary[key]}') ?? 0;
    final perfRaw = (data['teknisi_performa'] as List? ?? []);
    final techRaw = (data['teknisi_list'] as List? ?? []);
    final statusRaw = (data['statuses'] as List? ?? []);

    return AdminDashboardKomplainData(
      bulan: data['bulan']?.toString() ?? bulan,
      dibuat: count('dibuat'),
      ditugaskan: count('ditugaskan'),
      proses: count('proses'),
      pending: count('pending'),
      menungguUlasan: count('menunggu_ulasan'),
      selesai: count('selesai'),
      total: count('total'),
      teknisiRanking: data['teknisi_ranking'] is List
          ? (data['teknisi_ranking'] as List)
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
          : null,
      teknisiPerforma: perfRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      teknisiList: techRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      statuses: statusRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  static const _base = 'admin/komplain';

  List<Map<String, dynamic>> _rows(dynamic data) {
    if (data is Map) data = data['data'] ?? data['items'] ?? data['tickets'];
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  Future<KomplainListResult> complaints({
    int page = 1,
    int perPage = 50,
    String? tab,
  }) async {
    final res = await _api.get(
      _base,
      query: {'page': page, 'per_page': perPage, if (tab != null) 'tab': tab},
    );
    final data = res['data'];
    if (data is! List &&
        !(data is Map &&
            (data['data'] ?? data['items'] ?? data['tickets']) is List)) {
      throw const ApiException(0, 'Format daftar komplain tidak dikenali.');
    }
    final meta = res['meta'] ?? (data is Map ? data : const {});
    return KomplainListResult(
      items: _rows(data).map((row) => KomplainItem(raw: row)).toList(),
      meta: {
        'current_page': int.tryParse('${meta['current_page']}') ?? page,
        'last_page': int.tryParse('${meta['last_page']}') ?? page,
      },
    );
  }

  Future<int?> complaintCount({bool assigned = false}) async {
    final res = await _api.get(
      assigned ? '$_base/total-tugas' : '$_base/total',
    );
    final data = res['data'] ?? res;
    final value = data is Map
        ? data[assigned ? 'total_tugas' : 'total_komplain'] ??
              data['total'] ??
              data['count']
        : data;
    return int.tryParse('$value');
  }

  Future<List<KomplainItem>> myTasks({required bool processing}) async {
    final res = await _api.get(
      processing ? '$_base/tugas/proses' : '$_base/tugas/baru',
    );
    return _rows(res['data']).map((row) {
      final nested = row['komplain'];
      final ticket = nested is Map ? Map<String, dynamic>.from(nested) : row;
      final assignment =
          row['assign_id'] ??
          row['my_assign_id'] ??
          (nested is Map || row['komplain_id'] != null ? row['id'] : null);
      return KomplainItem(
        raw: {
          ...ticket,
          'komplain_id':
              row['komplain_id'] ?? ticket['komplain_id'] ?? ticket['id'],
          'my_assign_id': assignment ?? ticket['my_assign_id'],
          'status_id': ticket['status_id'] ?? (processing ? 2 : 8),
          if (processing)
            'can_finish_my_assignment': row['can_finish_my_assignment'] ?? true,
          if (!processing)
            'can_start_process': row['can_start_process'] ?? true,
        },
      );
    }).toList();
  }

  int _requireId(int? id) {
    if (id == null || id <= 0) {
      throw const ApiException(
        0,
        'ID komplain tidak tersedia. Muat ulang daftar tiket.',
      );
    }
    return id;
  }

  Future<TicketDetail> complaintDetail(int? id) async {
    final path = '$_base/${_requireId(id)}';
    Future<dynamic> extra(String suffix) async {
      try {
        return (await _api.get('$path/$suffix'))['data'];
      } on ApiException {
        return null;
      }
    }

    final results = await Future.wait<dynamic>([
      _api.get(path),
      extra('assign'),
      extra('keterangan'),
    ]);
    final data = results[0]['data'] as Map? ?? const {};
    final detail = Map<String, dynamic>.from(data['detail'] ?? data);
    final assignments = results[1];
    final records = _rows(
      assignments is Map
          ? assignments['assign_records'] ??
                assignments['teknisi'] ??
                assignments
          : assignments,
    );
    for (final row in records) {
      final user = row['user'];
      row['name'] ??=
          row['nama_teknisi'] ?? (user is Map ? user['name'] : null);
    }
    if (records.isNotEmpty) detail['assign_records'] = records;
    final note = results[2];
    final text = note is Map ? note['keterangan'] : note;
    if (text is String && text.trim().isNotEmpty) detail['keterangan'] = text;
    return TicketDetail(detail: detail, history: _rows(data['history']));
  }

  Future<Map<String, dynamic>> submitTindakLanjut({
    required String ticketNo,
    int? komplainId,
    int? assignId,
    required int statusId,
    List<int>? teknisiIds,
    String? catatan,
  }) async {
    final field = const {
      2: 'keterangan_proses',
      3: 'keterangan_pending',
      4: 'keterangan_selesai',
      5: 'keterangan_batal',
    }[statusId];
    if (statusId == 8 && (teknisiIds == null || teknisiIds.isEmpty)) {
      throw const ApiException(
        0,
        'ID teknisi belum tersedia. Pilih teknisi kembali.',
      );
    }
    final res = await _api.putJson('$_base/${_requireId(komplainId)}/status', {
      'status_id': statusId.toString(),
      if (teknisiIds != null && teknisiIds.isNotEmpty) 'assign_to': teknisiIds,
      if (assignId != null && assignId > 0) 'assign_id': assignId,
      if (field != null && catatan != null) field: catatan.trim(),
    });
    return res['data'] is Map ? Map<String, dynamic>.from(res['data']) : {};
  }

  static const _requests = 'admin/permintaan';

  int _requestId(int? id) {
    if (id == null || id <= 0) {
      throw const ApiException(
        0,
        'ID permintaan tidak tersedia. Muat ulang daftar.',
      );
    }
    return id;
  }

  Future<List<Map<String, dynamic>>> _requestRows(
    String path,
    String key,
  ) async {
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final response = await _api.get(
        path,
        query: page == 1 ? null : {'page': page},
      );
      final data = response['data'];
      final body = data is Map
          ? data[key] ?? data['data'] ?? data['items']
          : data;
      if (body is! List) {
        throw const ApiException(0, 'Format daftar permintaan tidak dikenali.');
      }
      rows.addAll(_rows(body));
      final meta = response['meta'] ?? (data is Map ? data : null);
      if (meta is! Map || body.isEmpty) break;
      final last = int.tryParse('${meta['last_page']}') ?? page;
      final current = int.tryParse('${meta['current_page']}') ?? page;
      if (current != page || page >= last) break;
      page++;
    }
    return rows;
  }

  Future<List<Map<String, dynamic>>> getPermintaanList() =>
      _requestRows(_requests, 'permintaan');

  Future<TicketDetail> getPermintaanDetail(int? id) async {
    final path = '$_requests/${_requestId(id)}';
    final res = await _api.get(path);
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(0, 'Detail permintaan tidak tersedia.');
    }
    final detail = Map<String, dynamic>.from(data['detail'] ?? data);
    List<Map<String, dynamic>> history;
    try {
      history = await _requestRows('$path/history', 'history');
    } on ApiException {
      history = _rows(data['history']);
    }
    return TicketDetail(detail: detail, history: history);
  }

  Future<Map<String, dynamic>> updatePermintaanStatus({
    required String ticketNo,
    int? permintaanId,
    Object? assignTo,
    required String status,
    String? tanggalEstimasi,
    String? keterangan,
    bool sendEmail = true,
    List<PlatformFile> files = const [],
  }) async {
    final id = _requestId(permintaanId);
    final code = switch (status.trim().toLowerCase()) {
      'proses' || '2' => '2',
      'selesai' || '3' => '3',
      'ditolak' || '4' => '4',
      'batal' || '5' => '5',
      _ => throw const ApiException(0, 'Status permintaan tidak dikenali.'),
    };
    final fields = <String, dynamic>{
      'status_form': code,
      'keterangan': keterangan?.trim() ?? '',
      if (tanggalEstimasi?.trim().isNotEmpty == true)
        'eta_form': tanggalEstimasi!.trim().split('-').first.length == 4
            ? tanggalEstimasi.trim().split('-').reversed.join('-')
            : tanggalEstimasi.trim(),
      if (assignTo is List && assignTo.isNotEmpty)
        'assign_to[]': assignTo.map((id) => id.toString()).toList()
      else if (assignTo != null &&
          assignTo is! List &&
          assignTo.toString().trim().isNotEmpty)
        'assign_to': assignTo.toString().trim(),
    };
    final uploads = <MapEntry<String, MultipartFile>>[];
    for (final f in files) {
      final MultipartFile file;
      if (f.bytes != null) {
        file = MultipartFile.fromBytes(f.bytes!, filename: f.name);
      } else if (f.path != null) {
        file = await MultipartFile.fromFile(f.path!, filename: f.name);
      } else {
        throw const ApiException(0, 'Lampiran hasil tidak dapat dibaca.');
      }
      uploads.add(MapEntry('file_upload_form[]', file));
    }
    final res = await _api.postMultipart(
      '$_requests/$id/status',
      fields: fields,
      files: uploads,
    );
    final data = <String, dynamic>{
      if (res['data'] is Map) ...Map<String, dynamic>.from(res['data']),
      'message': (res['msg'] ?? res['message'])?.toString() ?? '',
    };
    final historyId = int.tryParse(
      '${data['history_id'] ?? res['history_id']}',
    );
    final sent =
        data['is_send_email'] ?? data['email_sent'] ?? res['email_sent'];
    if (sendEmail &&
        historyId != null &&
        historyId > 0 &&
        !const [true, 1, '1', 'true'].contains(sent)) {
      try {
        final message = await sendHistoryEmail(historyId);
        data['message'] = 'Status tersimpan. $message';
      } on ApiException {
        data['message'] = 'Status tersimpan. Pengiriman email belum terkonfirmasi. Periksa riwayat.';
      }
    }
    return data;
  }

  /// Import data komplain massal dari file Excel/CSV (setara Web `/upload_komplain`).
  Future<Map<String, dynamic>> importKomplainExcel(PlatformFile file) async {
    MultipartFile mp;
    if (file.path != null) {
      mp = await MultipartFile.fromFile(file.path!, filename: file.name);
    } else if (file.bytes != null) {
      mp = MultipartFile.fromBytes(file.bytes!, filename: file.name);
    } else {
      throw const ApiException(0, 'Data file tidak dapat dibaca.');
    }
    final res = await _api.postMultipart(
      'admin/komplain/import',
      fields: const {},
      files: [MapEntry('file', mp)],
    );
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? 'Import selesai.';
    return data;
  }

  Future<String> sendHistoryEmail(int historyId) async {
    if (historyId <= 0) throw ArgumentError.value(historyId, 'historyId');
    final response = await _api.postJson(
      '$_requests/history/$historyId/send-email',
      const {},
    );
    return response['msg']?.toString() ??
        response['message']?.toString() ??
        'Email berhasil terkirim';
  }

  Future<Map<String, dynamic>> resendPermintaanEmail({
    required String ticketNo,
  }) async {
    final res = await _api.postJson(
      'admin/permintaan/${Uri.encodeComponent(ticketNo)}/send-email',
      const {},
    );
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? '';
    return data;
  }

  static const _assignKomplain = 'admin/assign-komplain';

  ({String? tanggalAwal, String? tanggalAkhir}) _monthDateBounds(String? bulan) {
    final trimmed = bulan?.trim() ?? '';
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(trimmed);
    if (match == null) return (tanggalAwal: null, tanggalAkhir: null);
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final lastDay = DateTime(year, month + 1, 0).day;
    final mm = month.toString().padLeft(2, '0');
    final dd = lastDay.toString().padLeft(2, '0');
    return (tanggalAwal: '$year-$mm-01', tanggalAkhir: '$year-$mm-$dd');
  }

  /// List penugasan & rating (`GET /admin/assign-komplain` — `v1.admin.assign-komplain.index`).
  Future<List<Map<String, dynamic>>> getAssignKomplainList({
    int? teknisi,
    int? rating,
    bool? sudahRating,
    bool? isEnd,
    String? tanggalAwal,
    String? tanggalAkhir,
    String? search,
    int page = 1,
    int? perPage,
  }) async {
    final query = <String, dynamic>{
      if (teknisi != null && teknisi > 0) 'teknisi': teknisi,
      if (rating != null && rating >= 1 && rating <= 5) 'rating': rating,
      if (sudahRating != null) 'sudah_rating': sudahRating.toString(),
      if (isEnd != null) 'is_end': isEnd.toString(),
      if (tanggalAwal != null && tanggalAwal.trim().isNotEmpty)
        'tanggal_awal': tanggalAwal.trim(),
      if (tanggalAkhir != null && tanggalAkhir.trim().isNotEmpty)
        'tanggal_akhir': tanggalAkhir.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (page > 1) 'page': page,
      if (perPage != null && perPage > 0) 'per_page': perPage,
    };
    final res = await _api.get(
      _assignKomplain,
      query: query.isEmpty ? null : query,
    );
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    }
    if (data is Map) {
      final nested = data['data'] ?? data['items'];
      if (nested is List) {
        return nested
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
      }
      return data.values
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    }
    return const [];
  }

  /// Detail 1 penugasan & rating (`GET /admin/assign-komplain/{id}` — `v1.admin.assign-komplain.show`).
  Future<Map<String, dynamic>> getAssignKomplainDetail(int id) async {
    if (id <= 0) {
      throw const ApiException(0, 'ID penugasan tidak valid.');
    }
    final res = await _api.get('$_assignKomplain/$id');
    return Map<String, dynamic>.from(res['data'] as Map? ?? const {});
  }

  /// Laporan rating admin menggunakan endpoint resmi server `8002`:
  /// - `GET /admin/assign-komplain/rekap-rating` (`v1.admin.assign-komplain.rekap-rating`)
  /// - `GET /admin/assign-komplain` (`v1.admin.assign-komplain.index`)
  /// - Detail ulasan per item: `GET /admin/assign-komplain/{id}` (`v1.admin.assign-komplain.show`)
  Future<Map<String, dynamic>> getRatingReport({
    String? bulan,
    int? teknisi,
  }) async {
    final bounds = _monthDateBounds(bulan);
    final rekapQuery = <String, dynamic>{
      if (bounds.tanggalAwal != null) 'tanggal_awal': bounds.tanggalAwal,
      if (bounds.tanggalAkhir != null) 'tanggal_akhir': bounds.tanggalAkhir,
      if (teknisi != null && teknisi > 0) 'teknisi': teknisi,
    };

    final results = await Future.wait<dynamic>([
      _api.get(
        '$_assignKomplain/rekap-rating',
        query: rekapQuery.isEmpty ? null : rekapQuery,
      ),
      getAssignKomplainList(
        teknisi: teknisi,
        sudahRating: true,
        tanggalAwal: bounds.tanggalAwal,
        tanggalAkhir: bounds.tanggalAkhir,
      ).catchError((_) => <Map<String, dynamic>>[]),
    ]);

    final rekapRes = results[0] as Map<String, dynamic>;
    final rekap = Map<String, dynamic>.from(rekapRes['data'] as Map? ?? {});
    final ratedRows = results[1] as List<Map<String, dynamic>>;

    final distribution = <String, int>{
      '5': 0,
      '4': 0,
      '3': 0,
      '2': 0,
      '1': 0,
    };
    final rawSebaran = rekap['sebaran'];
    if (rawSebaran is Map) {
      for (final entry in rawSebaran.entries) {
        final key = entry.key.toString().trim();
        if (distribution.containsKey(key)) {
          distribution[key] = int.tryParse('${entry.value}') ?? 0;
        }
      }
    } else if (rawSebaran is List) {
      for (var i = 0; i < rawSebaran.length; i++) {
        final item = rawSebaran[i];
        if (item is Map) {
          final star = '${item['rating'] ?? item['bintang'] ?? (i + 1)}';
          if (distribution.containsKey(star)) {
            distribution[star] =
                int.tryParse('${item['total'] ?? item['jumlah'] ?? item['count']}') ??
                    0;
          }
        } else {
          final star = '${i + 1}';
          if (distribution.containsKey(star)) {
            distribution[star] = int.tryParse('$item') ?? 0;
          }
        }
      }
    }

    final perTeknisiRaw = (rekap['per_teknisi'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final perTeknisi = perTeknisiRaw.map((row) {
      return <String, dynamic>{
        'user_id': row['user_id'],
        'name': (row['nama'] ?? row['name'] ?? '-').toString(),
        'count': int.tryParse('${row['jumlah_rating'] ?? row['count']}') ?? 0,
        'average_rating':
            num.tryParse('${row['rata_rata'] ?? row['average_rating']}') ?? 0,
        'terendah': row['terendah'],
        'tertinggi': row['tertinggi'],
      };
    }).toList();

    final categories = <String, int>{};
    final recent = <Map<String, dynamic>>[];
    for (final row in ratedRows) {
      final cat = (row['ulasan_kategori'] ?? '').toString().trim();
      if (cat.isNotEmpty) {
        categories[cat] = (categories[cat] ?? 0) + 1;
      }
      final komplain = row['komplain'] is Map
          ? Map<String, dynamic>.from(row['komplain'] as Map)
          : const <String, dynamic>{};
      final tech = row['teknisi'] is Map
          ? Map<String, dynamic>.from(row['teknisi'] as Map)
          : const <String, dynamic>{};
      final techId = int.tryParse('${tech['id'] ?? tech['user_id'] ?? ''}');
      final techName = (tech['nama'] ?? tech['name'] ?? '').toString().trim();
      final ulasanText =
          (row['ulasan_isi'] ?? row['ulasan'] ?? '').toString().trim();
      recent.add({
        'assign_id': int.tryParse('${row['id']}'),
        'ticket_no': komplain['ticket_no'] ?? row['ticket_no'] ?? '-',
        'rating': int.tryParse('${row['rating']}') ?? 0,
        'ulasan_kategori': cat.isEmpty ? '-' : cat,
        'ulasan': ulasanText,
        'teknisi': techName.isEmpty ? const <String>[] : <String>[techName],
        'teknisi_ids':
            techId != null && techId > 0 ? <int>[techId] : const <int>[],
        'ulasan_at': row['ulasan_at'],
        'durasi_menit': row['durasi_menit'],
      });
    }

    return {
      'bulan': bulan?.trim() ?? '',
      'average_rating': rekap['rata_rata'] ?? 0,
      'total_rated': int.tryParse('${rekap['total_rating']}') ?? ratedRows.length,
      'belum_rating': int.tryParse('${rekap['belum_rating']}') ?? 0,
      'distribution': distribution,
      'per_teknisi': perTeknisi,
      'categories': categories,
      'recent': recent,
    };
  }

  /// Hak penuh Admin IT untuk mengedit seluruh data laporan komplain.
  Future<Map<String, dynamic>> updateKomplain({
    required String ticketNo,
    required String unitKerja,
    required String pic,
    String? noTelepon,
    required String kerusakan,
    required String keterangan,
    String? alasanEdit,
  }) async {
    final res = await _api.putJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}',
      {
        'unit_kerja': unitKerja.trim(),
        'pic': pic.trim(),
        if (noTelepon != null && noTelepon.trim().isNotEmpty)
          'no_telepon': noTelepon.trim(),
        'kerusakan': kerusakan.trim(),
        'keterangan': keterangan.trim(),
        if (alasanEdit != null && alasanEdit.trim().isNotEmpty)
          'alasan_edit': alasanEdit.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<List<Map<String, dynamic>>> getAnnouncements() async {
    final res = await _api.get('admin/announcements');
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> createAnnouncement({
    required String title,
    required String message,
    String severity = 'warning',
    int? durationHours,
  }) async {
    final res = await _api.postJson('admin/announcements', {
      'title': title.trim(),
      'message': message.trim(),
      'severity': severity,
      if (durationHours != null) 'duration_hours': durationHours,
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> toggleAnnouncement(int id) async {
    final res = await _api.patchJson('admin/announcements/$id/toggle');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<void> deleteAnnouncement(int id) async {
    await _api.deleteJson('admin/announcements/$id');
  }

  Future<Map<String, dynamic>> getSlaAlerts({
    int thresholdMinutes = 240,
  }) async {
    final res = await _api.get(
      'admin/sla-alerts',
      query: {'threshold_minutes': thresholdMinutes},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> getTeknisiShift() async {
    final res = await _api.get('admin/teknisi-shift');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> exportMonthlyReport({
    required String bulan,
    String? kategori,
  }) async {
    final query = <String, dynamic>{'bulan': bulan};
    if (kategori != null && kategori.trim().isNotEmpty) {
      query['kategori'] = kategori.trim();
    }
    final Response<List<int>> response;
    try {
      response = await _api.dio.get<List<int>>(
        '$_base/export',
        queryParameters: query,
        options: Options(responseType: ResponseType.bytes),
      );
    } on DioException catch (e) {
      throw _api.mapDioException(e);
    }
    final bytes = Uint8List.fromList(response.data ?? const []);
    if (bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4b &&
        bytes[2] == 3 &&
        bytes[3] == 4) {
      return {'excel': bytes, 'filename': 'komplain-$bulan.xlsx'};
    }
    if (bytes.length >= 4 && bytes[0] == 0xd0 && bytes[1] == 0xcf) {
      return {'excel': bytes, 'filename': 'komplain-$bulan.xls'};
    }
    try {
      final result = jsonDecode(utf8.decode(bytes));
      if (result is Map) {
        if (result['data'] is Map && result['data']['csv_content'] != null) {
          return Map<String, dynamic>.from(result['data']);
        }
        final msg = (result['msg'] ?? result['message'])?.toString().trim();
        if (msg != null && msg.isNotEmpty) {
          throw ApiException(response.statusCode ?? 0, msg);
        }
      }
    } on FormatException {
      // Abaikan bila bukan JSON; jatuh ke pesan standar di bawah.
    }
    throw const ApiException(0, 'Server tidak mengembalikan file Excel.');
  }

  /// Tools Admin: daftar penugasan teknisi (`is_end = 0`) yang belum ditutup.
  Future<List<Map<String, dynamic>>> getUnclosedAssignments({
    String? search,
  }) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final res = await _api.get(
      '$_base/tugas/belum-selesai',
      query: query.isEmpty ? null : query,
    );
    return _rows(res['data']).map((row) {
      final ticket = row['komplain'];
      return <String, dynamic>{
        if (ticket is Map) ...Map<String, dynamic>.from(ticket),
        ...row,
        'komplain_id': int.tryParse(
          '${row['komplain_id'] ?? (ticket is Map ? ticket['id'] : null)}',
        ),
        'assign_id': int.tryParse('${row['assign_id'] ?? row['id']}'),
      };
    }).toList();
  }

  /// Tools Admin: selesaikan penugasan backdate (`is_end = 1`).
  Future<Map<String, dynamic>> finishBackdateAssignment({
    required int komplainId,
    required int assignId,
  }) async {
    if (komplainId <= 0 || assignId <= 0) {
      throw const ApiException(0, 'ID komplain atau penugasan tidak tersedia.');
    }
    final res = await _api.postJson('$_base/selesai-backdate', {
      'komplain_id': komplainId,
      'assign_id': assignId,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] =
        (res['msg'] ?? res['message'])?.toString() ??
        'Penugasan berhasil ditutup.';
    return data;
  }

  Future<List<Map<String, dynamic>>> getAuditLogs({int limit = 50}) async {
    final res = await _api.get('admin/audit-logs', query: {'limit': limit});
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> resetUserPassword({
    required int userId,
    required String newPassword,
  }) async {
    final res = await _api.postJson('admin/users/$userId/reset-password', {
      'new_password': newPassword,
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }
}
