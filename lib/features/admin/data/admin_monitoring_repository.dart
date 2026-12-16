import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';

/// Repository untuk modul Monitoring Smart, Monitoring Serenic,
/// serta Master User & Aplikasi SIMRS.
class AdminMonitoringRepository {
  AdminMonitoringRepository(this._api);

  final MobileApiClient _api;

  Future<Map<String, dynamic>> getMonitoringHealth() async {
    final res = await _api.get('admin/monitoring/health');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> getMonitoringQueries() async {
    final res = await _api.get('admin/monitoring/queries');
    final data = res['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is List) return {'queries': data};
    return {};
  }

  /// Gabungkan `GET /admin/monitoring/health` & `GET /admin/monitoring/queries`
  /// agar sesuai OpenAPI server sekaligus kompatibel dengan UI monitoring.
  Future<Map<String, dynamic>> getMonitoringSmart() async {
    final results = await Future.wait<Map<String, dynamic>>([
      getMonitoringHealth().catchError((_) => <String, dynamic>{}),
      getMonitoringQueries().catchError((_) => <String, dynamic>{}),
    ]);
    final health = results[0];
    final queriesData = results[1];
    final queries = queriesData['queries'] ?? queriesData['data'] ?? const [];
    return {
      ...queriesData,
      'health': health,
      'queries': queries,
    };
  }

  Future<Map<String, dynamic>> cancelMonitoringSmartQuery({
    required String mode,
    int? pid,
  }) async {
    final String path;
    if (pid != null && pid > 0) {
      path = 'admin/monitoring/queries/$pid/cancel';
    } else if (mode.trim().toLowerCase() == 'all') {
      path = 'admin/monitoring/queries/cancel-all';
    } else {
      path = 'admin/monitoring/queries/cancel-long';
    }
    final res = await _api.postJson(path, const {});
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = (res['msg'] ?? res['message'])?.toString() ?? '';
    return data;
  }

  Future<List<Map<String, dynamic>>> getSerenicLogs({
    String? startDate,
    String? endDate,
  }) async {
    final query = <String, String>{};
    if (startDate != null && startDate.trim().isNotEmpty) {
      query['start_date'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      query['end_date'] = endDate.trim();
    }
    final res = await _api.get(
      'admin/serenic/logs',
      query: query.isEmpty ? null : query,
    );
    final raw = res['data'];
    final list = raw is List
        ? raw
        : (raw is Map ? (raw['logs'] ?? raw['data'] ?? const []) : const []);
    return (list as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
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
    final res = await _api.get('admin/serenic/logs/detail', query: query);
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> sendSerenicAction(String action) async {
    final res = await _api.postJson(
      'admin/serenic/send/${Uri.encodeComponent(action)}',
      const {},
    );
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = (res['msg'] ?? res['message'])?.toString() ?? '';
    return data;
  }

  Future<Map<String, dynamic>> postSerenicEncounter(
    List<String> noregistrasi,
  ) async {
    final res = await _api.postJson('admin/serenic/encounters', {
      'noregistrasi': noregistrasi,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = (res['msg'] ?? res['message'])?.toString() ?? '';
    return data;
  }

  Future<Map<String, dynamic>> updateSerenicEncounterById({
    required String encounter,
    String? noteRujukan,
  }) async {
    final res = await _api.postJson('admin/serenic/encounters/update', {
      'encounter': encounter.trim(),
      if (noteRujukan != null && noteRujukan.trim().isNotEmpty)
        'note_rujukan': noteRujukan.trim(),
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    data['message'] = (res['msg'] ?? res['message'])?.toString() ?? '';
    return data;
  }

  Future<Map<String, dynamic>> updateSerenicEncounter(
    List<String> noregistrasi, {
    String? noteRujukan,
  }) async {
    if (noregistrasi.isEmpty) {
      throw const ApiException(422, 'Pilih minimal 1 encounter.');
    }
    Map<String, dynamic> last = {};
    for (final enc in noregistrasi) {
      if (enc.trim().isEmpty) continue;
      last = await updateSerenicEncounterById(
        encounter: enc,
        noteRujukan: noteRujukan,
      );
    }
    return last;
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
    data['message'] = (res['msg'] ?? res['message'])?.toString() ?? '';
    return data;
  }

  Future<List<Map<String, dynamic>>> getAplikasi() async {
    final res = await _api.get('aplikasi');
    return (res['data'] as List? ?? []).whereType<Map>().map((e) {
      final row = Map<String, dynamic>.from(e);
      final name = (row['name'] ?? row['nama_aplikasi'])?.toString() ?? '';
      row['name'] = name;
      row['nama_aplikasi'] = name;
      return row;
    }).toList();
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
          'name': namaAplikasi.trim(),
          'url': url.trim(),
          if (keterangan != null && keterangan.trim().isNotEmpty)
            'keterangan': keterangan.trim(),
        },
        files: files,
      );
      return Map<String, dynamic>.from(res['data'] as Map? ?? {});
    }
    final res = await _api.postJson('admin/aplikasi', {
      'name': namaAplikasi.trim(),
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
          '_method': 'PUT',
          'name': namaAplikasi.trim(),
          'url': url.trim(),
          'keterangan': keterangan?.trim() ?? '',
        },
        files: files,
      );
      return Map<String, dynamic>.from(res['data'] as Map? ?? {});
    }
    final res = await _api.putJson('admin/aplikasi/$id', {
      'name': namaAplikasi.trim(),
      'url': url.trim(),
      'keterangan': keterangan?.trim() ?? '',
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<void> deleteAplikasi(int id) async {
    await _api.deleteJson('admin/aplikasi/$id');
  }
}
