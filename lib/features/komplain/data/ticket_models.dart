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

class KomplainItem {
  const KomplainItem({required this.raw});
  final Map<String, dynamic> raw;

  String get ticketNo => raw['ticket_no']?.toString() ?? '';
  String get status => raw['status']?.toString() ?? '';
  String get keterangan => raw['keterangan']?.toString() ?? '';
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

  List<String> get units => (raw['units'] as List? ?? [])
      .map((unit) {
        final name = unit is Map ? unit['name'] : unit;
        return name?.toString().trim() ?? '';
      })
      .where((name) => name.isNotEmpty)
      .toList();

  List<String> get tipes =>
      (raw['tipes'] as List? ?? []).map((e) => e.toString()).toList();

  /// Backend v1 mengirim `rooms` (list of {name}); klien lama mengenal `ruangans`.
  List<String> get ruangans {
    final source = raw['ruangans'] ?? raw['rooms'] ?? const [];
    if (source is! List) return const [];
    return source
        .map((e) => e is Map ? (e['name']?.toString() ?? '') : e.toString())
        .where((name) => name.isNotEmpty)
        .toList();
  }

  List<Map<String, dynamic>> get statuses => (raw['statuses'] as List? ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
}
