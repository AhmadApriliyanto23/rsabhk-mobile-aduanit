import 'package:dio/dio.dart' show CancelToken, MultipartFile, ProgressCallback;
import 'package:file_picker/file_picker.dart' show PlatformFile;

import '../../../core/network/api_client.dart';
import 'ticket_models.dart';

/// Repository untuk endpoint publik tiket: options, dashboard, permintaan,
/// komplain, cek status, dan ulasan.
///
/// Didapat lewat `ref.read(ticketRepositoryProvider)`; di test cukup
/// di-override dengan `ticketRepositoryProvider.overrideWithValue(...)`.
class TicketRepository {
  TicketRepository(this._api);

  final MobileApiClient _api;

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
  Future<FormOptions> getOptions() async {
    final res = await _api.get('options');
    return FormOptions(raw: res['data'] as Map<String, dynamic>? ?? {});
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
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'jenis_pelapor': 'internal',
      'unit_kerja_internal': unitKerjaInternal,
      'pic_internal': picInternal,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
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
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'jenis_pelapor': 'external',
      'lokasi_external': lokasiExternal,
      'pic_eksternal': picEksternal,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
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

  /// Kirim rating/ulasan untuk tiket komplain.
  ///
  /// Hanya bisa dikirim jika status_id == 2 dan ulasan_at == null.
  /// - [rating]         : nilai 1–5
  /// - [ulasanKategori] : kategori ulasan (mis. 'Baik Sekali')
  /// - [ulasan]         : komentar opsional
  Future<bool> submitUlasan({
    required String ticketNo,
    required int rating,
    required String ulasanKategori,
    String? ulasan,
  }) async {
    final payload = <String, dynamic>{
      'rating': rating,
      'ulasan_kategori': ulasanKategori,
    };
    if (ulasan != null && ulasan.isNotEmpty) payload['ulasan'] = ulasan;

    await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/ulasan',
      payload,
    );
    return true;
  }
}
