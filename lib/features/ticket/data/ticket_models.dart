// Model data tiket (permintaan & komplain) yang dipakai lintas fitur.
//
// Catatan: model di sini masih membungkus Map mentah dari API agar
// kompatibel dengan halaman yang ada. Langkah berikutnya adalah
// menggantinya dengan model bertipe penuh (fromJson per field).

// ------------------------------------------------------------------
// MODEL — hasil tiket setelah submit permintaan / komplain
// ------------------------------------------------------------------
class TicketResult {
  const TicketResult({required this.ticketNo, required this.message});
  final String ticketNo;
  final String message;
}

// ------------------------------------------------------------------
// MODEL — data dashboard (ringkasan)
// ------------------------------------------------------------------
class DashboardData {
  const DashboardData({required this.raw});
  final Map<String, dynamic> raw;

  // Helper akses langsung
  dynamic operator [](String key) => raw[key];
}

// ------------------------------------------------------------------
// MODEL — item komplain di halaman daftar
// ------------------------------------------------------------------
class KomplainItem {
  const KomplainItem({required this.raw});
  final Map<String, dynamic> raw;

  String get ticketNo => raw['ticket_no']?.toString() ?? '';
  String get status => raw['status']?.toString() ?? '';
  String get keterangan => raw['keterangan']?.toString() ?? '';
  dynamic operator [](String key) => raw[key];
}

// ------------------------------------------------------------------
// MODEL — hasil paginasi daftar komplain
// ------------------------------------------------------------------
class KomplainListResult {
  const KomplainListResult({required this.items, required this.meta});
  final List<KomplainItem> items;
  final Map<String, dynamic> meta; // current_page, last_page, total, dll.
}

// ------------------------------------------------------------------
// MODEL — detail tiket (permintaan atau komplain)
// ------------------------------------------------------------------
class TicketDetail {
  const TicketDetail({required this.detail, required this.history});
  final Map<String, dynamic> detail;
  final List<Map<String, dynamic>> history;
}

// ------------------------------------------------------------------
// MODEL — pilihan form dari GET options
// ------------------------------------------------------------------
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

  List<String> get ruangans =>
      (raw['ruangans'] as List? ?? []).map((e) => e.toString()).toList();

  List<Map<String, dynamic>> get statuses => (raw['statuses'] as List? ?? [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
}
