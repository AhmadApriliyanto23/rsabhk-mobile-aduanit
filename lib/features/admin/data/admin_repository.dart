import 'package:dio/dio.dart';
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
  final List<Map<String, dynamic>> teknisiList;
  final List<Map<String, dynamic>> statuses;
}

class AdminRepository {
  AdminRepository(this._api);

  final MobileApiClient _api;

  Future<AdminDashboardKomplainData> getDashboardKomplain({
    required String bulan,
  }) async {
    final res = await _api.get(
      'admin/dashboard-komplain',
      query: {'bulan': bulan},
    );
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    final summary = Map<String, dynamic>.from(data['summary'] as Map? ?? {});
    final perfRaw = (data['teknisi_performa'] as List? ?? []);
    final techRaw = (data['teknisi_list'] as List? ?? []);
    final statusRaw = (data['statuses'] as List? ?? []);

    return AdminDashboardKomplainData(
      bulan: data['bulan']?.toString() ?? bulan,
      dibuat: (summary['dibuat'] as num?)?.toInt() ?? 0,
      ditugaskan: (summary['ditugaskan'] as num?)?.toInt() ?? 0,
      proses: (summary['proses'] as num?)?.toInt() ?? 0,
      pending: (summary['pending'] as num?)?.toInt() ?? 0,
      menungguUlasan: (summary['menunggu_ulasan'] as num?)?.toInt() ?? 0,
      selesai: (summary['selesai'] as num?)?.toInt() ?? 0,
      total: (summary['total'] as num?)?.toInt() ?? 0,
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

  Future<Map<String, dynamic>> submitTindakLanjut({
    required String ticketNo,
    required int statusId,
    List<int>? teknisiIds,
    String? catatan,
  }) async {
    final payload = <String, dynamic>{
      'status_id': statusId,
      if (teknisiIds != null && teknisiIds.isNotEmpty)
        'teknisi_ids': teknisiIds,
      if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
    };
    final res = await _api.postJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}/tindak-lanjut',
      payload,
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// Workflow Permintaan IT sesuai Web RSAB:
  /// Admin ubah status ke Proses / Selesai / Batal (+ opsional upload file hasil) -> otomatis kirim email ke pemohon.
  Future<Map<String, dynamic>> updatePermintaanStatus({
    required String ticketNo,
    required String status,
    String? tanggalEstimasi,
    String? keterangan,
    bool sendEmail = true,
    List<PlatformFile> files = const [],
  }) async {
    final fields = <String, dynamic>{
      'status': status,
      'send_email': sendEmail ? 1 : 0,
    };
    if (tanggalEstimasi != null && tanggalEstimasi.trim().isNotEmpty) {
      fields['tanggal_estimasi'] = tanggalEstimasi.trim();
    }
    if (keterangan != null && keterangan.trim().isNotEmpty) {
      fields['keterangan'] = keterangan.trim();
    }

    Map<String, dynamic> res;
    final endpoint =
        'admin/permintaan/${Uri.encodeComponent(ticketNo)}/status';
    if (files.isNotEmpty) {
      final multipartFiles = <MapEntry<String, MultipartFile>>[];
      for (final f in files) {
        if (f.path != null) {
          multipartFiles.add(
            MapEntry(
              'file_upload[]',
              await MultipartFile.fromFile(f.path!, filename: f.name),
            ),
          );
        } else if (f.bytes != null) {
          multipartFiles.add(
            MapEntry(
              'file_upload[]',
              MultipartFile.fromBytes(f.bytes!, filename: f.name),
            ),
          );
        }
      }
      res = await _api.postMultipart(
        endpoint,
        fields: fields,
        files: multipartFiles,
      );
    } else {
      res = await _api.postJson(endpoint, {
        ...fields,
        'send_email': sendEmail,
      });
    }

    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? '';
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
      'admin/permintaan/history/$historyId/send-email',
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

  /// Laporan rating admin (ringkasan, distribusi & per teknisi).
  Future<Map<String, dynamic>> getRatingReport({String? bulan}) async {
    final query = <String, dynamic>{};
    if (bulan != null && bulan.isNotEmpty) query['bulan'] = bulan;
    final res = await _api.get('admin/laporan-rating', query: query);
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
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
    final res = await _api.get(
      'admin/reports/export',
      query: query,
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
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
      'admin/tools/unclosed-assignments',
      query: query.isEmpty ? null : query,
    );
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Tools Admin: selesaikan penugasan backdate (`is_end = 1`).
  Future<Map<String, dynamic>> finishBackdateAssignment({
    required int komplainId,
    required int assignId,
  }) async {
    final res = await _api.postJson('admin/tools/finish-backdate', {
      'komplain_id': komplainId,
      'assign_id': assignId,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? 'Penugasan berhasil ditutup.';
    return data;
  }

  Future<List<Map<String, dynamic>>> getAuditLogs({int limit = 50}) async {
    final res = await _api.get(
      'admin/audit-logs',
      query: {'limit': limit},
    );
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> resetUserPassword({
    required int userId,
    required String newPassword,
  }) async {
    final res = await _api.postJson(
      'admin/users/$userId/reset-password',
      {'new_password': newPassword},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }
}
