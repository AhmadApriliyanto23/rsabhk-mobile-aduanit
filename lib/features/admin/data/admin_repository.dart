import '../../../core/network/api_client.dart';

class AdminDashboardKomplainData {
  const AdminDashboardKomplainData({
    required this.bulan,
    required this.dibuat,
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
}
