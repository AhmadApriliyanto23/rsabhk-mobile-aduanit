import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';

/// Repository untuk modul Monitoring Smart, Monitoring Serenic,
/// serta Master User & Aplikasi SIMRS.
class AdminMonitoringRepository {
  AdminMonitoringRepository(this._api);

  final MobileApiClient _api;

  Future<Map<String, dynamic>> getMonitoringSmart() async {
    final res = await _api.get('admin/monitoring-smart');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> cancelMonitoringSmartQuery({
    required String mode,
  }) async {
    final res = await _api.postJson('admin/monitoring-smart/cancel', {
      'mode': mode,
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<List<Map<String, dynamic>>> getSerenicUnsentEncounters({
    String? startDate,
    String? endDate,
    String? search,
  }) async {
    final query = <String, String>{};
    if (startDate != null) query['start_date'] = startDate;
    if (endDate != null) query['end_date'] = endDate;
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final res = await _api.get(
      'admin/serenic/unsent-encounters',
      query: query.isEmpty ? null : query,
    );
    return (res['data'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getSerenicDetail({
    required String service,
    required String date,
    String? search,
    int page = 1,
  }) async {
    final query = <String, String>{
      'service': service,
      'date': date,
      'page': page.toString(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final res = await _api.get('admin/serenic/detail', query: query);
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> sendSerenicAction(String action) async {
    final res = await _api.postJson(
      'admin/serenic/send/${Uri.encodeComponent(action)}',
      const {},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> postSerenicEncounter(
    List<String> noregistrasi,
  ) async {
    final res = await _api.postJson('admin/serenic/post-encounter', {
      'noregistrasi': noregistrasi,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? '';
    return data;
  }

  Future<Map<String, dynamic>> updateSerenicEncounter(
    List<String> noregistrasi,
  ) async {
    final res = await _api.postJson('admin/serenic/update-encounter', {
      'noregistrasi': noregistrasi,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? '';
    return data;
  }

  Future<List<Map<String, dynamic>>> getUsers() async {
    final res = await _api.get('admin/users');
    return (res['data'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> toggleUserActive(int id) async {
    final res = await _api.patchJson('admin/users/$id/toggle-active');
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = res['message']?.toString() ?? '';
    return data;
  }

  Future<List<Map<String, dynamic>>> getAplikasi() async {
    final res = await _api.get('admin/aplikasi');
    return (res['data'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<MultipartFile?> _toMultipart(PlatformFile? file) async {
    if (file == null) return null;
    if (file.bytes != null) {
      return MultipartFile.fromBytes(file.bytes!, filename: file.name);
    }
    if (file.path != null && file.path!.isNotEmpty) {
      return MultipartFile.fromFile(file.path!, filename: file.name);
    }
    return null;
  }

  Future<Map<String, dynamic>> createAplikasi({
    required String namaAplikasi,
    required String url,
    String? keterangan,
    PlatformFile? gambarFile,
    PlatformFile? juknisFile,
  }) async {
    final img = await _toMultipart(gambarFile);
    final juk = await _toMultipart(juknisFile);
    if (img != null || juk != null) {
      final files = <MapEntry<String, MultipartFile>>[
        if (img != null) MapEntry('gambar', img),
        if (juk != null) MapEntry('file_juknis', juk),
      ];
      final res = await _api.postMultipart(
        'admin/aplikasi',
        fields: {
          'nama_aplikasi': namaAplikasi.trim(),
          'url': url.trim(),
          if (keterangan != null && keterangan.trim().isNotEmpty)
            'keterangan': keterangan.trim(),
        },
        files: files,
      );
      return Map<String, dynamic>.from(res['data'] as Map? ?? {});
    }
    final res = await _api.postJson('admin/aplikasi', {
      'nama_aplikasi': namaAplikasi.trim(),
      'url': url.trim(),
      if (keterangan != null && keterangan.trim().isNotEmpty)
        'keterangan': keterangan.trim(),
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> updateAplikasi({
    required int id,
    required String namaAplikasi,
    required String url,
    String? keterangan,
    PlatformFile? gambarFile,
    PlatformFile? juknisFile,
  }) async {
    final img = await _toMultipart(gambarFile);
    final juk = await _toMultipart(juknisFile);
    if (img != null || juk != null) {
      final files = <MapEntry<String, MultipartFile>>[
        if (img != null) MapEntry('gambar', img),
        if (juk != null) MapEntry('file_juknis', juk),
      ];
      final res = await _api.postMultipart(
        'admin/aplikasi/$id',
        fields: {
          'nama_aplikasi': namaAplikasi.trim(),
          'url': url.trim(),
          'keterangan': keterangan?.trim() ?? '',
        },
        files: files,
      );
      return Map<String, dynamic>.from(res['data'] as Map? ?? {});
    }
    final res = await _api.putJson('admin/aplikasi/$id', {
      'nama_aplikasi': namaAplikasi.trim(),
      'url': url.trim(),
      'keterangan': keterangan?.trim() ?? '',
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<void> deleteAplikasi(int id) async {
    await _api.deleteJson('admin/aplikasi/$id');
  }
}
