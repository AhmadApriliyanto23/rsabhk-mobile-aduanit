// ============================================================
//  api_service.dart
//  Satu file untuk semua komunikasi ke backend Laravel.
//
//  Cara ganti Base URL:
//    Ubah nilai [baseUrl] di bawah sesuai target:
//    - Android Emulator  : http://10.0.2.2:8000/api/v1
//    - iOS Simulator     : http://127.0.0.1:8000/api/v1
//    - Perangkat fisik   : http://<IP-LAN-KOMPUTER>:8000/api/v1
//    - Production        : https://<HOST-PRODUCTION>/api/v1
// ============================================================

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show VoidCallback;

import '../core/network/api_client.dart';
import '../features/admin/data/admin_monitoring_repository.dart';
import '../features/admin/data/admin_repository.dart';
import '../features/auth/data/auth_repository.dart';

export '../core/network/api_client.dart';
export '../features/admin/data/admin_monitoring_repository.dart';
export '../features/admin/data/admin_repository.dart';
export '../features/auth/data/auth_repository.dart';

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
// MODEL — Helpdesk v3 "Tiket Saya" (banner rating & reopen)
// ------------------------------------------------------------------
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

// ------------------------------------------------------------------
// MODEL — Helpdesk v3 antrean teknisi
// ------------------------------------------------------------------
class TechnicianQueueResult {
  const TechnicianQueueResult({
    required this.available,
    required this.mine,
    this.teamActive = const [],
    required this.summary,
    required this.meta,
  });

  final List<Map<String, dynamic>> available;
  final List<Map<String, dynamic>> mine;
  final List<Map<String, dynamic>> teamActive;
  final Map<String, dynamic> summary;
  final Map<String, dynamic> meta;

  int get availableCount => (summary['available'] as num?)?.toInt() ?? 0;
  int get activeCount => (summary['active'] as num?)?.toInt() ?? 0;
  int get teamActiveCount => (summary['team_active'] as num?)?.toInt() ?? 0;
  int get pendingCount => (summary['pending'] as num?)?.toInt() ?? 0;
  int get nearExpiredCount => (summary['near_expired'] as num?)?.toInt() ?? 0;
}

// ------------------------------------------------------------------
// MODEL — Riwayat tiket & rating teknisi
// ------------------------------------------------------------------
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

// ------------------------------------------------------------------
// MODEL — Helpdesk v3 QR ruangan statis (Tahap 4)
// ------------------------------------------------------------------
class RoomSticker {
  const RoomSticker({
    required this.kode,
    required this.ruangan,
    required this.unitKerja,
    required this.qrPayload,
  });

  final String kode;
  final String ruangan;
  final String unitKerja;
  final String qrPayload;

  factory RoomSticker.fromJson(Map<String, dynamic> raw) {
    return RoomSticker(
      kode: raw['kode']?.toString() ?? '',
      ruangan: raw['ruangan']?.toString() ?? '',
      unitKerja: raw['unit_kerja']?.toString() ?? '',
      qrPayload: raw['qr_payload']?.toString() ?? '',
    );
  }
}

class RoomScanResult {
  const RoomScanResult({
    required this.ruangan,
    required this.unitKerja,
    required this.kode,
    required this.officer,
    required this.isOnDuty,
    this.qrPayload,
  });

  final String ruangan;
  final String unitKerja;
  final String? kode;
  final Map<String, dynamic>? officer;
  final bool isOnDuty;
  final String? qrPayload;

  int? get officerId => (officer?['id'] as num?)?.toInt();
  String? get officerName => officer?['name']?.toString();

  factory RoomScanResult.fromJson(Map<String, dynamic> raw, {String? qrPayload}) {
    final officerRaw = raw['officer'];
    return RoomScanResult(
      ruangan: raw['ruangan']?.toString() ?? '',
      unitKerja: raw['unit_kerja']?.toString() ?? '',
      kode: raw['kode']?.toString(),
      officer: officerRaw is Map
          ? Map<String, dynamic>.from(officerRaw)
          : null,
      isOnDuty: raw['is_on_duty'] == true,
      qrPayload: qrPayload ?? raw['qr_payload']?.toString(),
    );
  }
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

// ==================================================================
//  ApiService — Facade terpusat (backwards-compatible) yang mendelegasikan
//  komunikasi ke [MobileApiClient] dan repository per domain.
// ==================================================================
class ApiService {
  ApiService({MobileApiClient? apiClient}) {
    _api = apiClient ??
        MobileApiClient(
          tokenProvider: () => _authToken,
          onUnauthorized: () => onUnauthorized?.call(),
        );
    auth = AuthRepository(_api);
    admin = AdminRepository(_api);
    monitoring = AdminMonitoringRepository(_api);
  }

  static final ApiService instance = ApiService();

  String? _authToken;
  VoidCallback? onUnauthorized;
  FormOptions? _cachedOptions;
  DateTime? _optionsCachedAt;

  static const Duration _optionsCacheTtl = Duration(minutes: 15);

  String? get authToken => _authToken;

  void setAuthToken(String? token) {
    final normalized = token?.trim();
    _authToken = (normalized == null || normalized.isEmpty) ? null : normalized;
  }

  late final MobileApiClient _api;
  late final AuthRepository auth;
  late final AdminRepository admin;
  late final AdminMonitoringRepository monitoring;

  // ----------------------------------------------------------------
  // HEALTH — ping untuk cek koneksi ke backend
  // ----------------------------------------------------------------

  /// Cek apakah server bisa dijangkau.
  /// Lempar [ApiException] jika gagal.
  Future<bool> ping() async {
    await _api.get('ping');
    return true;
  }

  // ----------------------------------------------------------------
  // OPTIONS — data pilihan untuk isi form (unit, tipe, dll.)
  // ----------------------------------------------------------------

  /// Ambil pilihan form: unit kerja, tipe permintaan, ruangan, status.
  /// Menggunakan in-memory cache 15 menit agar tidak mengunduh ulang 16.7 KB
  /// setiap perpindahan halaman/tab.
  Future<FormOptions> getOptions({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedOptions != null &&
        _optionsCachedAt != null &&
        now.difference(_optionsCachedAt!) < _optionsCacheTtl) {
      return _cachedOptions!;
    }
    final res = await _api.get('options');
    final parsed = FormOptions(
      raw: res['data'] as Map<String, dynamic>? ?? {},
    );
    _cachedOptions = parsed;
    _optionsCachedAt = now;
    return parsed;
  }

  // ----------------------------------------------------------------
  // DASHBOARD — ringkasan permintaan dan komplain
  // ----------------------------------------------------------------

  /// Ambil ringkasan dashboard.
  /// [tanggalAwal] dan [tanggalAkhir] format YYYY-MM-DD (opsional).
  Future<DashboardData> getDashboard({
    String? tanggalAwal,
    String? tanggalAkhir,
  }) async {
    final query = <String, String>{};
    if (tanggalAwal != null) query['tanggal_awal'] = tanggalAwal;
    if (tanggalAkhir != null) query['tanggal_akhir'] = tanggalAkhir;

    final res = await _api.get(
      'dashboard',
      query: query.isEmpty ? null : query,
    );
    return DashboardData(raw: res['data'] as Map<String, dynamic>? ?? {});
  }

  // ----------------------------------------------------------------
  // PERMINTAAN — kirim form & cek status tiket
  // ----------------------------------------------------------------

  /// Kirim form permintaan IT (tanpa lampiran).
  ///
  /// - [unitKerja]       : unit kerja pelapor
  /// - [unitKerjaLainnya]: wajib diisi jika [unitKerja] == 'Lainnya'
  /// - [permintaan]      : jenis permintaan (harus ada di GET options)
  /// - [pic]             : nama pengusul
  /// - [email]           : email aktif
  /// - [noTelpon]        : nomor telepon
  /// - [keterangan]      : deskripsi permintaan
  Future<TicketResult> submitPermintaan({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
  }) async {
    final payload = <String, dynamic>{
      'unit_kerja': unitKerja,
      'permintaan': permintaan,
      'pic': pic,
      'email': email,
      'no_telpon': noTelpon,
      'keterangan': keterangan,
    };
    if (unitKerja == 'Lainnya' && unitKerjaLainnya != null) {
      payload['unit_kerja_lainnya'] = unitKerjaLainnya;
    }

    final res = await _api.postJson('permintaan', payload);
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: res['message']?.toString() ?? 'Permintaan berhasil dikirim.',
    );
  }

  /// Kirim form permintaan IT DENGAN lampiran file (multipart).
  ///
  /// Gunakan ini jika user memilih file via FilePicker.
  /// Batas: maks 10 file, 5 MB per file, format JPG/JPEG/PNG/PDF.
  Future<TicketResult> submitPermintaanWithFiles({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
    required List<PlatformFile> files,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    if (files.length > 10) {
      throw const ApiException(0, 'Maksimal 10 file yang dapat dilampirkan.');
    }

    const maxSizeBytes = 5 * 1024 * 1024; // 5 MB
    for (final f in files) {
      if (f.size > maxSizeBytes) {
        throw ApiException(0, 'File "${f.name}" melebihi batas ukuran 5 MB.');
      }
    }

    final fields = <String, dynamic>{
      'unit_kerja': unitKerja,
      'permintaan': permintaan,
      'pic': pic,
      'email': email,
      'no_telpon': noTelpon,
      'keterangan': keterangan,
    };
    if (unitKerja == 'Lainnya' && unitKerjaLainnya != null) {
      fields['unit_kerja_lainnya'] = unitKerjaLainnya;
    }

    final multipartFiles = <MapEntry<String, MultipartFile>>[];
    for (final file in files) {
      final path = file.path;
      final bytes = file.bytes;
      if (path != null) {
        multipartFiles.add(
          MapEntry(
            'file_upload[]',
            await MultipartFile.fromFile(path, filename: file.name),
          ),
        );
      } else if (bytes != null) {
        multipartFiles.add(
          MapEntry(
            'file_upload[]',
            MultipartFile.fromBytes(bytes, filename: file.name),
          ),
        );
      } else {
        throw ApiException(0, 'Data file "${file.name}" tidak tersedia.');
      }
    }

    final decoded = await _api.postMultipart(
      'permintaan',
      fields: fields,
      files: multipartFiles,
      onSendProgress: onSendProgress,
      cancelToken: cancelToken,
    );
    final data = decoded['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: decoded['message']?.toString() ?? 'Permintaan berhasil dikirim.',
    );
  }

  /// Cek status tiket permintaan berdasarkan nomor tiket.
  Future<TicketDetail> getPermintaanStatus(String ticketNo) async {
    final res = await _api.get(
      'permintaan/status/${Uri.encodeComponent(ticketNo)}',
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketDetail(
      detail: Map<String, dynamic>.from(data['detail'] as Map? ?? {}),
      history: (data['history'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  // ----------------------------------------------------------------
  // KOMPLAIN — kirim form & cek status tiket & daftar komplain
  // ----------------------------------------------------------------

  /// Kirim form komplain IT — pelapor INTERNAL.
  ///
  /// - [unitKerjaInternal]: unit kerja pelapor
  /// - [picInternal]      : nama pelapor
  /// - [permintaan]       : kategori (Hardware, Jaringan, Software, dll.)
  /// - [noTelepon]        : nomor telepon
  /// - [kerusakan]        : judul kerusakan singkat
  /// - [keterangan]       : deskripsi detail
  Future<TicketResult> submitKomplainInternal({
    required String unitKerjaInternal,
    required String picInternal,
    required String permintaan,
    required String noTelepon,
    String? extension,
    String? ruangan,
    String? qrPayload,
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'jenis_pelapor': 'internal',
      'unit_kerja_internal': unitKerjaInternal,
      'pic_internal': picInternal,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
      if (extension != null && extension.isNotEmpty) 'extension': extension,
      if (ruangan != null && ruangan.trim().isNotEmpty)
        'ruangan': ruangan.trim(),
      if (qrPayload != null && qrPayload.trim().isNotEmpty)
        'qr_payload': qrPayload.trim(),
      'kerusakan': kerusakan,
      'keterangan': keterangan,
    });
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: res['message']?.toString() ?? 'Komplain berhasil dikirim.',
    );
  }

  /// Kirim form komplain IT — pelapor EKSTERNAL.
  ///
  /// - [lokasiExternal]: lokasi / ruangan pelapor
  /// - [picEksternal]  : nama pelapor
  /// - [permintaan]    : kategori (Hardware, Jaringan, Software, dll.)
  /// - [noTelepon]     : nomor telepon
  /// - [kerusakan]     : judul kerusakan singkat
  /// - [keterangan]    : deskripsi detail
  Future<TicketResult> submitKomplainEksternal({
    required String lokasiExternal,
    required String picEksternal,
    required String permintaan,
    required String noTelepon,
    String? extension,
    String? ruangan,
    String? qrPayload,
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'jenis_pelapor': 'external',
      'lokasi_external': lokasiExternal,
      'pic_eksternal': picEksternal,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
      if (extension != null && extension.isNotEmpty) 'extension': extension,
      if (ruangan != null && ruangan.trim().isNotEmpty)
        'ruangan': ruangan.trim(),
      if (qrPayload != null && qrPayload.trim().isNotEmpty)
        'qr_payload': qrPayload.trim(),
      'kerusakan': kerusakan,
      'keterangan': keterangan,
    });
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message: res['message']?.toString() ?? 'Komplain berhasil dikirim.',
    );
  }

  /// Ambil daftar komplain dengan filter opsional.
  ///
  /// - [search]       : cari berdasarkan kata kunci / nomor tiket
  /// - [statusId]     : filter berdasarkan ID status
  /// - [unitKerja]    : filter berdasarkan unit kerja
  /// - [tanggalAwal]  : format YYYY-MM-DD
  /// - [tanggalAkhir] : format YYYY-MM-DD
  /// - [page]         : halaman (default 1)
  /// - [perPage]      : jumlah per halaman (maks 50)
  Future<KomplainListResult> getKomplainList({
    String? search,
    int? statusId,
    String? unitKerja,
    String? tanggalAwal,
    String? tanggalAkhir,
    int page = 1,
    int perPage = 15,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (statusId != null) query['status_id'] = statusId.toString();
    if (unitKerja != null && unitKerja.isNotEmpty) {
      query['unit_kerja'] = unitKerja;
    }
    if (tanggalAwal != null) query['tanggal_awal'] = tanggalAwal;
    if (tanggalAkhir != null) query['tanggal_akhir'] = tanggalAkhir;

    final res = await _api.get('komplain', query: query);
    final rawList = (res['data'] as List? ?? []);
    return KomplainListResult(
      items: rawList
          .map((e) => KomplainItem(raw: Map<String, dynamic>.from(e as Map)))
          .toList(),
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  /// Cek status tiket komplain berdasarkan nomor tiket.
  Future<TicketDetail> getKomplainStatus(String ticketNo) async {
    final res = await _api.get(
      'komplain/status/${Uri.encodeComponent(ticketNo)}',
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketDetail(
      detail: Map<String, dynamic>.from(data['detail'] as Map? ?? {}),
      history: (data['history'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  /// Kirim rating/ulasan untuk tiket komplain (wajib Bearer token & pemilik tiket).
  ///
  /// Helpdesk v3: banner rating muncul pada status 7 (Selesai TL).
  /// - [rating]         : nilai 1–5
  /// - [ulasanKategori] : kategori ulasan (mis. 'Cepat & Tuntas')
  /// - [ulasan]         : komentar opsional
  Future<bool> submitUlasan({
    required String ticketNo,
    required int rating,
    required String ulasanKategori,
    List<String>? ulasanKategoris,
    String? ulasan,
  }) async {
    final payload = <String, dynamic>{
      'rating': rating,
      'ulasan_kategori': ulasanKategori,
      if (ulasanKategoris != null && ulasanKategoris.isNotEmpty)
        'ulasan_kategoris': ulasanKategoris,
    };
    if (ulasan != null && ulasan.isNotEmpty) payload['ulasan'] = ulasan;

    await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/ulasan',
      payload,
    );
    return true;
  }

  /// v3: daftar tiket milik pengguna yang login, lengkap dengan flag
  /// `can_review` / `can_reopen` untuk banner di halaman Tiket Saya.
  Future<MyTicketsResult> getMyTickets({
    String? statusId,
    int page = 1,
  }) async {
    final query = <String, dynamic>{
      if (page > 1) 'page': page,
    };
    if (statusId != null) query['status_id'] = statusId;

    final res = await _api.get('my/tickets', query: query);
    final data = res['data'] as Map<String, dynamic>? ?? {};

    return MyTicketsResult(
      tickets: (data['tickets'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      summary: Map<String, dynamic>.from(data['summary'] as Map? ?? {}),
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  /// v3: pelapor menyatakan tiket belum tuntas -> status kembali Proses.
  Future<Map<String, dynamic>> reopenKomplain({
    required String ticketNo,
    required String alasan,
  }) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/buka-ulang',
      {'alasan': alasan},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// v3: laporan rating admin (ringkasan, distribusi & per teknisi).
  Future<Map<String, dynamic>> getRatingReport({String? bulan}) async {
    final query = <String, dynamic>{};
    if (bulan != null && bulan.isNotEmpty) query['bulan'] = bulan;
    final res = await _api.get('admin/laporan-rating', query: query);
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// v3 Tahap 3: antrean teknisi (tiket Dibuat belum diklaim + tiket aktif milik teknisi).
  Future<TechnicianQueueResult> getTechnicianQueue({int? limit}) async {
    final query = <String, dynamic>{};
    if (limit != null) query['limit'] = limit;

    final res = await _api.get('teknisi/antrean', query: query);
    final data = res['data'] as Map<String, dynamic>? ?? {};

    List<Map<String, dynamic>> normalize(String key) => (data[key] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return TechnicianQueueResult(
      available: normalize('available'),
      mine: normalize('mine'),
      teamActive: normalize('team_active'),
      summary: Map<String, dynamic>.from(data['summary'] as Map? ?? {}),
      meta: Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    );
  }

  /// Fitur 5: Teknisi kedua bergabung menangani tiket Proses (mencatat assigned_at untuk aturan rating 10 menit).
  Future<Map<String, dynamic>> joinKomplain(String ticketNo) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/join',
      const <String, dynamic>{},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// Fitur 3: Ambil isi catatan kendala dalam format file teks (.txt).
  Future<Map<String, dynamic>> getPendingNoteTxt(String ticketNo) async {
    final res = await _api.get(
      'komplain/${Uri.encodeComponent(ticketNo)}/catatan-txt',
      query: const {'format': 'json'},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// Riwayat tiket yang pernah ditangani teknisi + rating yang diterima.
  Future<TechnicianHistoryResult> getTechnicianHistory({int? limit}) async {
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

  /// v3 Tahap 3: teknisi mengklaim tiket Dibuat -> Proses.
  Future<Map<String, dynamic>> claimKomplain(String ticketNo) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/klaim',
      const <String, dynamic>{},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// v3 Tahap 3: lanjutkan tiket Pending -> Proses (mengakhiri jeda timer).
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

  /// v3 Tahap 3: batalkan tiket aktif dengan alasan.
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

  // ----------------------------------------------------------------
  // AUTH & ADMIN — didelegasikan ke repository per domain
  // ----------------------------------------------------------------

  Future<LoginUserResult> login({
    required String username,
    required String password,
  }) => auth.login(username: username, password: password);

  Future<LoginUserResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) =>
      auth.register(
        name: name,
        username: username,
        email: email,
        password: password,
        jenisPelapor: jenisPelapor,
        unitKerja: unitKerja,
        ruangan: ruangan,
        noTelepon: noTelepon,
        extension: extension,
      );

  Future<void> logout() async {
    await auth.logout();
    setAuthToken(null);
  }

  Future<AdminDashboardKomplainData> getAdminDashboardKomplain({
    required String bulan,
  }) => admin.getDashboardKomplain(bulan: bulan);

  Future<KomplainItem> submitAdminTindakLanjut({
    required String ticketNo,
    required int statusId,
    List<int>? teknisiIds,
    String? catatan,
  }) async {
    final data = await admin.submitTindakLanjut(
      ticketNo: ticketNo,
      statusId: statusId,
      teknisiIds: teknisiIds,
      catatan: catatan,
    );
    return KomplainItem(raw: data);
  }

  Future<Map<String, dynamic>> getAdminMonitoringSmart() =>
      monitoring.getMonitoringSmart();

  Future<Map<String, dynamic>> cancelAdminMonitoringSmartQuery({
    required String mode,
  }) => monitoring.cancelMonitoringSmartQuery(mode: mode);

  Future<List<Map<String, dynamic>>> getAdminSerenicUnsentEncounters({
    String? startDate,
    String? endDate,
  }) => monitoring.getSerenicUnsentEncounters(
    startDate: startDate,
    endDate: endDate,
  );

  Future<Map<String, dynamic>> sendAdminSerenicAction(String action) =>
      monitoring.sendSerenicAction(action);

  Future<List<Map<String, dynamic>>> getAdminUsers() => monitoring.getUsers();

  Future<List<Map<String, dynamic>>> getAdminAplikasi() =>
      monitoring.getAplikasi();

  // ----------------------------------------------------------------
  // FITUR HELPDESK V2 — QR On-Duty, Selesai Teknisi, Pending Note, Profil
  // ----------------------------------------------------------------

  Future<Map<String, dynamic>> getQrOnDuty() async {
    final res = await _api.get('qr/on-duty');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// v3 Tahap 4: daftar QR stiker ruangan (statis, tanpa data pelapor).
  Future<List<RoomSticker>> getQrRooms({String? unit, String? ruangan}) async {
    final query = <String, dynamic>{
      if (unit != null && unit.trim().isNotEmpty) 'unit': unit.trim(),
      if (ruangan != null && ruangan.trim().isNotEmpty)
        'ruangan': ruangan.trim(),
    };
    final res = await _api.get('qr/ruangan', query: query);
    final data = res['data'] as Map? ?? {};
    return (data['rooms'] as List? ?? [])
        .whereType<Map>()
        .map((e) => RoomSticker.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// v3 Tahap 4: validasi QR ruangan atau QR Petugas On-Duty; petugas diverifikasi server.
  Future<RoomScanResult> scanRoomQr(String payload) async {
    final res = await _api.postJson('qr/ruangan/scan', {
      'qr_payload': payload.trim(),
    });
    return RoomScanResult.fromJson(
      Map<String, dynamic>.from(res['data'] as Map? ?? {}),
      qrPayload: payload.trim(),
    );
  }

  /// Fitur 1: Verifikasi QR Petugas On-Duty (`rsab_it_duty`) bertanda tangan HMAC.
  Future<RoomScanResult> verifyDutyQr(String payload) async {
    final res = await _api.postJson('qr/verify', {
      'qr_payload': payload.trim(),
    });
    return RoomScanResult.fromJson(
      Map<String, dynamic>.from(res['data'] as Map? ?? {}),
      qrPayload: payload.trim(),
    );
  }

  Future<Map<String, dynamic>> toggleAdminOnDuty({
    required bool isOnDuty,
    int? userId,
  }) async {
    final res = await _api.postJson('admin/on-duty', {
      'is_on_duty': isOnDuty,
      if (userId != null) 'user_id': userId,
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> completeAdminKomplain({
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

  Future<Map<String, dynamic>> submitAdminPendingNote({
    required String ticketNo,
    required String catatan,
  }) async {
    final res = await _api.postJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}/pending-note',
      {'catatan': catatan.trim()},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// Hak penuh Admin IT untuk mengedit seluruh data laporan komplain.
  Future<Map<String, dynamic>> updateAdminKomplain({
    required String ticketNo,
    required String unitKerja,
    required String pic,
    String? noTelepon,
    required String kerusakan,
    required String keterangan,
    String? alasanEdit,
  }) async {
    final res = await _api.putJson(
      'admin/komplain/${Uri.encodeComponent(ticketNo)}',
      {
        'unit_kerja': unitKerja.trim(),
        'pic': pic.trim(),
        if (noTelepon != null && noTelepon.trim().isNotEmpty)
          'no_telepon': noTelepon.trim(),
        'kerusakan': kerusakan.trim(),
        'keterangan': keterangan.trim(),
        if (alasanEdit != null && alasanEdit.trim().isNotEmpty)
          'alasan_edit': alasanEdit.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  // ----------------------------------------------------------------
  // FITUR KEANDALAN ADMIN IT — Export CSV, SLA Alert, Shift Teknisi,
  // Broadcast Pengumuman, Audit Trail, & Reset Password
  // ----------------------------------------------------------------

  Future<List<Map<String, dynamic>>> getActiveAnnouncements() async {
    final res = await _api.get('announcements/active');
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getAdminAnnouncements() async {
    final res = await _api.get('admin/announcements');
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> createAdminAnnouncement({
    required String title,
    required String message,
    String severity = 'warning',
    int? durationHours,
  }) async {
    final res = await _api.postJson('admin/announcements', {
      'title': title.trim(),
      'message': message.trim(),
      'severity': severity,
      if (durationHours != null) 'duration_hours': durationHours,
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> toggleAdminAnnouncement(int id) async {
    final res = await _api.patchJson('admin/announcements/$id/toggle');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<void> deleteAdminAnnouncement(int id) async {
    await _api.deleteJson('admin/announcements/$id');
  }

  Future<Map<String, dynamic>> getAdminSlaAlerts({
    int thresholdMinutes = 240,
  }) async {
    final res = await _api.get(
      'admin/sla-alerts',
      query: {'threshold_minutes': thresholdMinutes},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> getAdminTeknisiShift() async {
    final res = await _api.get('admin/teknisi-shift');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<Map<String, dynamic>> exportAdminMonthlyReport({
    required String bulan,
  }) async {
    final res = await _api.get(
      'admin/reports/export',
      query: {'bulan': bulan},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<List<Map<String, dynamic>>> getAdminAuditLogs({int limit = 50}) async {
    final res = await _api.get(
      'admin/audit-logs',
      query: {'limit': limit},
    );
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> resetAdminUserPassword({
    required int userId,
    required String newPassword,
  }) async {
    final res = await _api.postJson(
      'admin/users/$userId/reset-password',
      {'new_password': newPassword},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<UserProfile> getProfile() => auth.getProfile();

  Future<UserProfile> updateProfile({
    required String name,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) =>
      auth.updateProfile(
        name: name,
        jenisPelapor: jenisPelapor,
        unitKerja: unitKerja,
        ruangan: ruangan,
        noTelepon: noTelepon,
        extension: extension,
      );

  // ------------------------------------------------------------------
  // PUSAT NOTIFIKASI MANDIRI (SEMUA ROLE)
  // ------------------------------------------------------------------
  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    bool unreadOnly = false,
  }) async {
    final query = <String, dynamic>{
      if (page > 1) 'page': page,
      if (unreadOnly) 'unread_only': 1,
    };
    final res = await _api.get('notifications', query: query);
    return {
      'notifications': (res['data']?['notifications'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      'unread_count':
          (res['data']?['unread_count'] as num?)?.toInt() ?? 0,
      'meta': Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    };
  }

  Future<Map<String, dynamic>> getNotificationUnreadCount() async {
    final res = await _api.get('notifications/unread-count');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<int> markNotificationRead(int id) async {
    final res = await _api.postJson('notifications/$id/read', const {});
    return (res['data']?['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAllNotificationsRead() async {
    await _api.postJson('notifications/read-all', const {});
  }
}