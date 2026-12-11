import '../../../core/network/api_client.dart';

class TechnicianQueueResult {
  const TechnicianQueueResult({
    this.assigned = const [],
    required this.available,
    required this.mine,
    this.teamActive = const [],
    required this.summary,
    required this.meta,
  });

  final List<Map<String, dynamic>> assigned;
  final List<Map<String, dynamic>> available;
  final List<Map<String, dynamic>> mine;
  final List<Map<String, dynamic>> teamActive;
  final Map<String, dynamic> summary;
  final Map<String, dynamic> meta;

  int get assignedCount => (summary['assigned'] as num?)?.toInt() ?? assigned.length;
  int get availableCount => (summary['available'] as num?)?.toInt() ?? 0;
  int get activeCount => (summary['active'] as num?)?.toInt() ?? 0;
  int get teamActiveCount => (summary['team_active'] as num?)?.toInt() ?? 0;
  int get pendingCount => (summary['pending'] as num?)?.toInt() ?? 0;
  int get nearExpiredCount => (summary['near_expired'] as num?)?.toInt() ?? 0;
}

class TechnicianHistoryResult {
  const TechnicianHistoryResult({
    required this.tickets,
    required this.summary,
    required this.meta,
  });

  final List<Map<String, dynamic>> tickets;
  final Map<String, dynamic> summary;
  final Map<String, dynamic> meta;

  int get total => (summary['total'] as num?)?.toInt() ?? 0;
  int get rated => (summary['rated'] as num?)?.toInt() ?? 0;
  double? get averageRating => (summary['average_rating'] as num?)?.toDouble();
}

/// Repository domain Teknisi IT (Antrean, Riwayat, Klaim, Gabung Tim, Pending,
/// Lanjutkan, Selesai TL, & Batal).
class TechnicianRepository {
  TechnicianRepository(this._api);

  final MobileApiClient _api;

  Future<TechnicianQueueResult> getQueue({int? limit}) async {
    final query = <String, dynamic>{};
    if (limit != null) query['limit'] = limit;

    final res = await _api.get('teknisi/antrean', query: query);
    final data = res['data'] as Map<String, dynamic>? ?? {};

    List<Map<String, dynamic>> normalize(String key) =>
        (data[key] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

    return TechnicianQueueResult(
      assigned: normalize('assigned'),
      available: normalize('available'),
      mine: normalize('mine'),
      teamActive: normalize('team_active'),
      summary: Map<String, dynamic>.from(data['summary'] as Map? ?? {}),
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  Future<TechnicianHistoryResult> getHistory({int? limit}) async {
    final query = <String, dynamic>{};
    if (limit != null) query['per_page'] = limit;

    final res = await _api.get('teknisi/riwayat', query: query);
    final data = res['data'] as Map<String, dynamic>? ?? {};

    return TechnicianHistoryResult(
      tickets: (data['tickets'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      summary: Map<String, dynamic>.from(data['summary'] as Map? ?? {}),
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  /// Mulai proses tiket yang Ditugaskan (mengisi `assign_komplains.proses_at` untuk KPI < 15 menit).
  Future<Map<String, dynamic>> startProcessKomplain(
    String ticketNo, {
    int? assignId,
    String? catatan,
  }) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/mulai-proses',
      {
        if (assignId != null && assignId > 0) 'assign_id': assignId,
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan': catatan.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> claimKomplain(String ticketNo) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/klaim',
      const <String, dynamic>{},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> joinKomplain(String ticketNo) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/join',
      const <String, dynamic>{},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> resumeKomplain(
    String ticketNo, {
    String? catatan,
  }) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/lanjutkan',
      {
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan': catatan.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> cancelKomplain(
    String ticketNo, {
    required String alasan,
  }) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/batal',
      {'alasan': alasan.trim()},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> completeKomplain({
    required String ticketNo,
    String? catatan,
  }) async {
    final res = await _api.postJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}/complete',
      {
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan': catatan.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> submitPendingNote({
    required String ticketNo,
    required String catatan,
  }) async {
    final res = await _api.postJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}/pending-note',
      {'catatan': catatan.trim()},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }
}
