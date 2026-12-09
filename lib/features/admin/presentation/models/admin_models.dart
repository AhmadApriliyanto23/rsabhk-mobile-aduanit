import 'package:file_picker/file_picker.dart';

/// Model presentasi terstruktur untuk modul Admin IT.
enum AdminSection {
  dashboardKomplain,
  listPermintaan,
  laporanRating,
  monitoringSmart,
  monitoringSerenic,
  laporanKomplain,
  masterUser,
  masterAplikasi,
}

class AdminLogEntry {
  const AdminLogEntry({
    required this.status,
    required this.teknisi,
    required this.catatan,
    required this.waktu,
  });

  final String status;
  final String teknisi;
  final String catatan;
  final String waktu;
}

class AdminTicket {
  AdminTicket({
    required this.ticketNo,
    required this.jenis,
    required this.unitKerja,
    required this.pelapor,
    required this.noTelepon,
    required this.judul,
    required this.keterangan,
    required this.tanggal,
    required this.status,
    DateTime? periodMonth,
    this.teknisi,
    this.assignedTeknisiIds = const [],
    this.statusId = 1,
    this.displayStatus,
    this.kategori = '',
    this.myAssignId,
    this.canStartProcess = false,
    this.canFinishMyAssignment = false,
    this.completedBy,
    this.selesaiAt,
    this.pendingNote,
    this.pendingNoteBy,
    this.pendingAt,
    this.expiresAt,
    this.remainingSeconds = 0,
    this.isExpired = false,
    this.ratingTeknisi = const [],
    this.prioritas = 'Normal',
    this.rating,
    this.processMinutes = 10,
    this.resolveMinutes = 22,
    List<AdminLogEntry>? logs,
  })  : periodMonth = periodMonth ?? DateTime(2026, 11),
        logs = logs ?? [];

  final String ticketNo;
  final String jenis; // 'Permintaan' atau 'Komplain'
  final String unitKerja;
  final String pelapor;
  final String noTelepon;
  final String judul;
  final String keterangan;
  final String tanggal;
  final DateTime periodMonth;
  String status;
  int statusId;
  String? displayStatus;
  String kategori;
  int? myAssignId;
  bool canStartProcess;
  bool canFinishMyAssignment;
  String? teknisi;
  List<int> assignedTeknisiIds;
  String? completedBy;
  String? selesaiAt;
  String? pendingNote;
  String? pendingNoteBy;
  String? pendingAt;
  DateTime? expiresAt;
  int remainingSeconds;
  bool isExpired;
  List<Map<String, dynamic>> ratingTeknisi;
  String prioritas;
  double? rating;
  int processMinutes;
  int resolveMinutes;
  final List<AdminLogEntry> logs;

  String get effectiveStatus =>
      (displayStatus != null && displayStatus!.trim().isNotEmpty)
          ? displayStatus!.trim()
          : status;

  bool get isClosedOrExpired {
    if (canFinishMyAssignment) return false;
    final st = status.toLowerCase();
    return isExpired ||
        st == 'selesai' ||
        st == 'selesai tl' ||
        st == 'selesai by user' ||
        st == 'batal' ||
        st == 'ditolak' ||
        st.contains('hangus') ||
        st.contains('expired');
  }
}

class TechnicianPerfRow {
  const TechnicianPerfRow({
    required this.namaTeknisi,
    required this.totalSelesai,
    required this.ratingRataRata,
    required this.jumlahUlasan,
    required this.prosesUnder15,
    required this.prosesOverEq15,
    required this.selesaiUnder30,
    required this.selesaiOverEq30,
  });

  final String namaTeknisi;
  final int totalSelesai;
  final double? ratingRataRata;
  final int jumlahUlasan;
  final int prosesUnder15;
  final int prosesOverEq15;
  final int selesaiUnder30;
  final int selesaiOverEq30;
}

class TindakLanjutResult {
  const TindakLanjutResult({
    required this.status,
    required this.teknisi,
    this.teknisiList = const [],
    required this.prioritas,
    required this.catatan,
    this.tanggalEstimasi,
    this.resultFiles = const [],
  });

  final String status;
  final String? teknisi;
  final List<String> teknisiList;
  final String prioritas;
  final String catatan;
  final String? tanggalEstimasi;
  final List<PlatformFile> resultFiles;
}
