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
  }) async {
    final query = <String, String>{};
    if (startDate != null) query['start_date'] = startDate;
    if (endDate != null) query['end_date'] = endDate;
    final res = await _api.get(
      'admin/serenic/unsent-encounters',
      query: query.isEmpty ? null : query,
    );
    return (res['data'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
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

  Future<List<Map<String, dynamic>>> getAplikasi() async {
    final res = await _api.get('admin/aplikasi');
    return (res['data'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createAplikasi({
    required String namaAplikasi,
    required String url,
    String? keterangan,
  }) async {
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
  }) async {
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
