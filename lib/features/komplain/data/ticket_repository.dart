import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/network/api_client.dart';
import 'ticket_models.dart';

export 'ticket_models.dart';

/// Repository domain Tiket (Permintaan IT, Komplain IT, Status, Tiket Saya,
/// Rating/Ulasan, Reopen, Catatan `.txt`, Options, Dashboard, & Pengumuman Aktif).
class TicketRepository {
  TicketRepository(this._api);

  final MobileApiClient _api;
  FormOptions? _cachedOptions;
  DateTime? _optionsCachedAt;

  static const Duration _optionsCacheTtl = Duration(minutes: 15);

  /// Ambil pilihan form: unit kerja, tipe permintaan, ruangan, status (cache 15 menit).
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

  Future<List<Map<String, dynamic>>> getActiveAnnouncements() async {
    final res = await _api.get('announcements/active');
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getPublicAplikasi({String? search}) async {
    final query = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final res = await _api.get(
      'aplikasi',
      query: query.isEmpty ? null : query,
    );
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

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

  Future<KomplainListResult> getKomplainList({
    String? search,
    int? statusId,
    String? kategori,
    String? tab,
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
    if (kategori != null && kategori.trim().isNotEmpty) {
      query['kategori'] = kategori.trim();
    }
    if (tab != null && tab.trim().isNotEmpty) {
      query['tab'] = tab.trim();
    }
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

  /// Selaras Web RSAB (`/admin/update_user`): pelapor menyelesaikan sendiri
  /// komplain berstatus Dibuat (1) dengan verifikasi 4 digit terakhir No. HP.
  Future<Map<String, dynamic>> userCompleteKomplain({
    required String ticketNo,
    required String validasiNohp,
    required String keteranganSelesai,
  }) async {
    final res = await _api.postJson(
      'komplain/${Uri.encodeComponent(ticketNo)}/selesai-user',
      {
        'validasi_nohp': validasiNohp.trim(),
        'keterangan_selesai': keteranganSelesai.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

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

  Future<Map<String, dynamic>> getPendingNoteTxt(String ticketNo) async {
    final res = await _api.get(
      'komplain/${Uri.encodeComponent(ticketNo)}/catatan-txt',
      query: const {'format': 'json'},
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }
}
