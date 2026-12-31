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

/// Repository domain Teknisi IT (selaras OpenAPI server `8002`:
/// `/admin/komplain/tugas/baru`, `/admin/komplain/tugas/proses`,
/// dan `PUT /admin/komplain/{id}/status`).
class TechnicianRepository {
  TechnicianRepository(this._api);

  final MobileApiClient _api;

  List<Map<String, dynamic>> _extractRows(dynamic data) {
    if (data is Map) {
      data = data['data'] ?? data['items'] ?? data['tickets'];
    }
    if (data is! List) return const [];
    return data.whereType<Map>().map((raw) {
      final row = Map<String, dynamic>.from(raw);
      final nested = row['komplain'];
      if (nested is Map) {
        final ticket = Map<String, dynamic>.from(nested);
        return {
          ...ticket,
          'komplain_id':
              row['komplain_id'] ?? ticket['komplain_id'] ?? ticket['id'],
          'my_assign_id': row['assign_id'] ?? row['id'] ?? ticket['my_assign_id'],
        };
      }
      return row;
    }).toList();
  }

  Future<int> _resolveKomplainId(String ticketNo, int? komplainId) async {
    if (komplainId != null && komplainId > 0) return komplainId;
    final numeric = int.tryParse(ticketNo.trim());
    if (numeric != null && numeric > 0) return numeric;
    final res = await _api.get(
      'komplain/status/${Uri.encodeComponent(ticketNo)}',
    );
    final data = res['data'];
    final detail = data is Map
        ? Map<String, dynamic>.from(data['detail'] as Map? ?? data)
        : const <String, dynamic>{};
    final resolved = int.tryParse('${detail['komplain_id'] ?? detail['id']}');
    if (resolved == null || resolved <= 0) {
      throw const ApiException(0, 'ID komplain tidak tersedia dari server.');
    }
    return resolved;
  }

  Future<Map<String, dynamic>> _updateStatus({
    required String ticketNo,
    int? komplainId,
    required int statusId,
    int? assignId,
    List<int>? assignTo,
    String? noteField,
    String? noteValue,
  }) async {
    final id = await _resolveKomplainId(ticketNo, komplainId);
    final payload = <String, dynamic>{
      'status_id': statusId.toString(),
      if (assignId != null && assignId > 0) 'assign_id': assignId,
      if (assignTo != null && assignTo.isNotEmpty) 'assign_to': assignTo,
      if (noteField != null &&
          noteValue != null &&
          noteValue.trim().isNotEmpty)
        noteField: noteValue.trim(),
    };
    final res = await _api.putJson('admin/komplain/$id/status', payload);
    return res['data'] is Map ? Map<String, dynamic>.from(res['data']) : {};
  }

  Future<TechnicianQueueResult> getQueue({int? limit}) async {
    Future<List<Map<String, dynamic>>> fetchSafe(String path) async {
      try {
        final res = await _api.get(path);
        return _extractRows(res['data']);
      } catch (_) {
        return const [];
      }
    }

    final results = await Future.wait<List<Map<String, dynamic>>>([
      fetchSafe('admin/komplain/tugas/baru'),
      fetchSafe('admin/komplain/tugas/proses'),
      fetchSafe('admin/komplain'),
    ]);

    final assigned = results[0];
    final mine = results[1];
    final all = results[2];

    final available = all.where((row) {
      final sid = int.tryParse('${row['status_id']}') ?? 0;
      return sid == 1;
    }).toList();

    final mineIds = mine
        .map((r) => '${r['komplain_id'] ?? r['id'] ?? r['ticket_no']}')
        .toSet();
    final teamActive = all.where((row) {
      final sid = int.tryParse('${row['status_id']}') ?? 0;
      final key = '${row['komplain_id'] ?? row['id'] ?? row['ticket_no']}';
      return (sid == 2 || sid == 3) && !mineIds.contains(key);
    }).toList();

    final pendingCount = mine.where((row) {
      final sid = int.tryParse('${row['status_id']}') ?? 0;
      return sid == 3;
    }).length;

    return TechnicianQueueResult(
      assigned: assigned,
      available: available,
      mine: mine,
      teamActive: teamActive,
      summary: {
        'assigned': assigned.length,
        'available': available.length,
        'active': mine.length,
        'team_active': teamActive.length,
        'pending': pendingCount,
        'near_expired': 0,
      },
      meta: const {},
    );
  }

  Future<TechnicianHistoryResult> getHistory({int? limit}) async {
    final query = <String, dynamic>{};
    if (limit != null) query['per_page'] = limit;

    final res = await _api.get(
      'admin/komplain',
      query: query.isEmpty ? null : query,
    );
    final all = _extractRows(res['data']);
    final completed = all.where((row) {
      final sid = int.tryParse('${row['status_id']}') ?? 0;
      return sid == 4 || sid == 7;
    }).toList();

    final ratings = completed
        .map((row) => num.tryParse('${row['rating']}'))
        .whereType<num>()
        .where((r) => r > 0)
        .toList();
    final avgRating = ratings.isEmpty
        ? null
        : ratings.reduce((a, b) => a + b) / ratings.length;

    return TechnicianHistoryResult(
      tickets: completed,
      summary: {
        'total': completed.length,
        'rated': ratings.length,
        if (avgRating != null) 'average_rating': avgRating,
      },
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  /// Mulai proses tiket yang Ditugaskan (`PUT /admin/komplain/{id}/status`, status 2).
  Future<Map<String, dynamic>> startProcessKomplain(
    String ticketNo, {
    int? komplainId,
    int? assignId,
    String? catatan,
  }) =>
      _updateStatus(
        ticketNo: ticketNo,
        komplainId: komplainId,
        statusId: 2,
        assignId: assignId,
        noteField: 'keterangan_proses',
        noteValue: catatan,
      );

  Future<Map<String, dynamic>> claimKomplain(
    String ticketNo, {
    int? komplainId,
    int? userId,
  }) =>
      _updateStatus(
        ticketNo: ticketNo,
        komplainId: komplainId,
        statusId: userId != null && userId > 0 ? 8 : 2,
        assignTo: userId != null && userId > 0 ? [userId] : null,
      );

  Future<Map<String, dynamic>> joinKomplain(
    String ticketNo, {
    int? komplainId,
    int? userId,
    int? currentStatusId,
    List<int>? existingAssignIds,
  }) {
    if (currentStatusId == 2 || currentStatusId == 3) {
      throw const ApiException(
        400,
        'Tiket sudah berstatus Proses/Pending. Saat ini server hanya mengizinkan gabung teknisi pada tiket berstatus Ditugaskan (sebelum mulai diproses).',
      );
    }
    final mergedAssignTo = <int>{
      ...?existingAssignIds?.where((id) => id > 0),
      if (userId != null && userId > 0) userId,
    }.toList();
    return _updateStatus(
      ticketNo: ticketNo,
      komplainId: komplainId,
      statusId: mergedAssignTo.isNotEmpty ? 8 : 2,
      assignTo: mergedAssignTo.isNotEmpty ? mergedAssignTo : null,
    );
  }

  Future<Map<String, dynamic>> resumeKomplain(
    String ticketNo, {
    int? komplainId,
    int? assignId,
    String? catatan,
  }) =>
      _updateStatus(
        ticketNo: ticketNo,
        komplainId: komplainId,
        statusId: 2,
        assignId: assignId,
        noteField: 'keterangan_proses',
        noteValue: catatan,
      );

  Future<Map<String, dynamic>> cancelKomplain(
    String ticketNo, {
    int? komplainId,
    int? assignId,
    required String alasan,
  }) =>
      _updateStatus(
        ticketNo: ticketNo,
        komplainId: komplainId,
        statusId: 5,
        assignId: assignId,
        noteField: 'keterangan_batal',
        noteValue: alasan,
      );

  Future<Map<String, dynamic>> completeKomplain({
    required String ticketNo,
    int? komplainId,
    int? assignId,
    String? catatan,
  }) =>
      _updateStatus(
        ticketNo: ticketNo,
        komplainId: komplainId,
        statusId: 4,
        assignId: assignId,
        noteField: 'keterangan_selesai',
        noteValue: catatan,
      );

  Future<Map<String, dynamic>> submitPendingNote({
    required String ticketNo,
    int? komplainId,
    int? assignId,
    required String catatan,
  }) =>
      _updateStatus(
        ticketNo: ticketNo,
        komplainId: komplainId,
        statusId: 3,
        assignId: assignId,
        noteField: 'keterangan_pending',
        noteValue: catatan,
      );
}
