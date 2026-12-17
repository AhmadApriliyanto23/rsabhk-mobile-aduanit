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
    this.komplainId,
    this.permintaanId,
    this.assignTo,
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
    this.myIsEnd,
    this.canStartProcess = false,
    this.canFinishMyAssignment = false,
    this.canJoin = false,
    this.assignRecords = const [],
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
  final int? komplainId;
  final int? permintaanId;
  final Object? assignTo;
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
  int? myIsEnd;
  bool canStartProcess;
  bool canFinishMyAssignment;
  bool canJoin;
  List<Map<String, dynamic>> assignRecords;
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

  bool get canFollowUp => !isExpired &&
      (jenis != 'Permintaan' || ((statusId == 1 || statusId == 2) && !isClosedOrExpired));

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

  bool isAssignedToUser(int userId) {
    if (myAssignId != null) return true;
    if (userId > 0 && assignedTeknisiIds.contains(userId)) return true;
    if (userId > 0) {
      for (final rec in assignRecords) {
        final uid = int.tryParse(rec['user_id']?.toString() ?? '') ?? 0;
        if (uid == userId) return true;
      }
    }
    return false;
  }

  bool get isHistoryStatus {
    if (canFinishMyAssignment) return false;
    if (myIsEnd == 0 && statusId == 4) return false;
    final st = status.toLowerCase();
    return isExpired ||
        [4, 5, 6, 7].contains(statusId) ||
        st == 'selesai' ||
        st == 'selesai tl' ||
        st == 'selesai by user' ||
        st == 'batal' ||
        st == 'ditolak' ||
        st.contains('hangus') ||
        st.contains('expired');
  }

  /// Daftar nama lengkap seluruh teknisi yang tercatat mengerjakan tiket.
  List<String> get assignedTeknisiNames {
    final names = <String>[];
    for (final rec in assignRecords) {
      final n = rec['name']?.toString().trim() ?? '';
      if (n.isNotEmpty && !names.contains(n)) {
        names.add(n);
      }
    }
    if (names.isEmpty && teknisi != null && teknisi!.trim().isNotEmpty) {
      for (final part in teknisi!.split(',')) {
        final clean = part.trim();
        if (clean.isNotEmpty && clean != '-' && !names.contains(clean)) {
          names.add(clean);
        }
      }
    }
    return names;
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
