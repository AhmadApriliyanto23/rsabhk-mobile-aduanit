// Domain models untuk fitur Permintaan & Komplain IT (Clean Architecture).

class TicketResult {
  const TicketResult({required this.ticketNo, required this.message});
  final String ticketNo;
  final String message;
}

class DashboardData {
  const DashboardData({required this.raw});
  final Map<String, dynamic> raw;

  dynamic operator [](String key) => raw[key];
}

/// Baris penugasan per-teknisi pada `assign_komplains` (selaras Web RSAB v4).
class AssignRecordItem {
  const AssignRecordItem({
    required this.assignId,
    required this.userId,
    required this.name,
    this.prosesAt,
    this.selesaiAt,
    this.isEnd = 0,
    this.rating,
    this.ulasan,
  });

  final int assignId;
  final int userId;
  final String name;
  final String? prosesAt;
  final String? selesaiAt;
  final int isEnd;
  final int? rating;
  final String? ulasan;

  bool get hasStarted => prosesAt != null && prosesAt!.isNotEmpty;
  bool get isFinished => isEnd == 1;

  factory AssignRecordItem.fromJson(Map<String, dynamic> map) {
    return AssignRecordItem(
      assignId: (map['assign_id'] as num?)?.toInt() ?? 0,
      userId: (map['user_id'] as num?)?.toInt() ?? 0,
      name: map['name']?.toString() ?? 'Teknisi IT',
      prosesAt: map['proses_at']?.toString(),
      selesaiAt: map['selesai_at']?.toString(),
      isEnd: (map['is_end'] as num?)?.toInt() ?? 0,
      rating: (map['rating'] as num?)?.toInt(),
      ulasan: map['ulasan']?.toString(),
    );
  }
}

class KomplainItem {
  const KomplainItem({required this.raw});
  final Map<String, dynamic> raw;

  String get ticketNo => raw['ticket_no']?.toString() ?? '';
  int get statusId => (raw['status_id'] as num?)?.toInt() ?? 1;
  String get status {
    final s = raw['status'];
    if (s is Map) {
      return (s['status'] ?? s['name'] ?? s['nama'] ?? s['nama_status'] ?? '')
          .toString()
          .trim();
    }
    return s?.toString() ?? '';
  }
  String get displayStatus {
    final ds = raw['display_status']?.toString().trim() ?? '';
    return ds.isNotEmpty ? ds : status;
  }

  String get keterangan => raw['keterangan']?.toString() ?? '';
  int? get myAssignId => (raw['my_assign_id'] as num?)?.toInt();
  int? get myIsEnd => (raw['my_is_end'] as num?)?.toInt();
  bool get canStartProcess => raw['can_start_process'] == true;
  bool get canFinishMyAssignment => raw['can_finish_my_assignment'] == true;

  List<AssignRecordItem> get assignRecords {
    final list = raw['assign_records'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => AssignRecordItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  dynamic operator [](String key) => raw[key];
}

class KomplainListResult {
  const KomplainListResult({required this.items, required this.meta});
  final List<KomplainItem> items;
  final Map<String, dynamic> meta;

  int get currentPage => (meta['current_page'] as num?)?.toInt() ?? 1;
  int get lastPage => (meta['last_page'] as num?)?.toInt() ?? 1;
}

class TicketDetail {
  const TicketDetail({required this.detail, required this.history});
  final Map<String, dynamic> detail;
  final List<Map<String, dynamic>> history;
}

class MyTicketsResult {
  const MyTicketsResult({
    required this.tickets,
    required this.summary,
    required this.meta,
  });

  final List<Map<String, dynamic>> tickets;
  final Map<String, dynamic> summary;
  final Map<String, dynamic> meta;

  int get needsRating => (summary['needs_rating'] as num?)?.toInt() ?? 0;
}

class FormOptions {
  const FormOptions({required this.raw});
  final Map<String, dynamic> raw;

  static String _labelOf(dynamic item, List<String> keys) {
    if (item is Map) {
      for (final key in keys) {
        final v = item[key]?.toString().trim() ?? '';
        if (v.isNotEmpty) return v;
      }
      return '';
    }
    return item?.toString().trim() ?? '';
  }

  List<String> get units => (raw['units'] as List? ?? [])
      .map(
        (unit) => _labelOf(
          unit,
          const ['name', 'nama', 'nama_unit', 'unit_kerja', 'unit'],
        ),
      )
      .where((name) => name.isNotEmpty)
      .toList();

  List<String> get tipes =>
      (raw['tipes'] as List? ?? []).map((e) => e.toString()).toList();

  /// Backend v1 mengirim `rooms` (list of {name}); klien lama mengenal `ruangans`.
  List<String> get ruangans {
    final source = raw['ruangans'] ?? raw['rooms'] ?? const [];
    if (source is! List) return const [];
    return source
        .map(
          (e) => _labelOf(
            e,
            const ['name', 'nama', 'nama_ruangan', 'ruangan'],
          ),
        )
        .where((name) => name.isNotEmpty)
        .toList();
  }

  List<Map<String, dynamic>> get statuses => (raw['statuses'] as List? ?? [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  List<Map<String, dynamic>> get teknisi => (raw['teknisi'] as List? ?? [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}
