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
    final parsed = FormOptions(raw: res['data'] as Map<String, dynamic>? ?? {});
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
    final res = await _api.get('aplikasi', query: query.isEmpty ? null : query);
    return (res['data'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  // Profil menyimpan ID, tetapi tiket SIMRS menyimpan nama.
  Future<String> roomName(String value) => _locationName('ruangan', value);

  Future<String> _locationName(String endpoint, String value) async {
    final id = value.trim();
    if (int.tryParse(id) == null) return id;
    final response = await _api.get(endpoint);
    for (final row
        in (response['data'] as List? ?? const []).whereType<Map>()) {
      final name = row['name']?.toString().trim() ?? '';
      if (row['id']?.toString() == id && name.isNotEmpty) return name;
    }
    throw ApiException(
      0,
      'Data $endpoint tidak ditemukan. Periksa profil Anda.',
    );
  }

  Future<TicketResult> submitPermintaan({
    required String unitKerja,
    String? unitKerjaLainnya,
    required String permintaan,
    required String pic,
    required String email,
    required String noTelpon,
    required String keterangan,
  }) => submitPermintaanWithFiles(
    unitKerja: unitKerja,
    unitKerjaLainnya: unitKerjaLainnya,
    permintaan: permintaan,
    pic: pic,
    email: email,
    noTelpon: noTelpon,
    keterangan: keterangan,
    files: const [],
  );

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
      'unit_kerja': await _locationName('unit-kerja', unitKerja),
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
    final uploadKey = files.length == 1 ? 'file_upload' : 'file_upload[]';
    for (final file in files) {
      final path = file.path;
      final bytes = file.bytes;
      if (path != null) {
        multipartFiles.add(
          MapEntry(
            uploadKey,
            await MultipartFile.fromFile(path, filename: file.name),
          ),
        );
      } else if (bytes != null) {
        multipartFiles.add(
          MapEntry(
            uploadKey,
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
      message:
          (decoded['msg'] ?? decoded['message'])?.toString() ??
          'Permintaan berhasil dikirim.',
    );
  }

  Future<TicketDetail> getPermintaanStatus(String ticketNo) async {
    final res = await _api.get(
      'permintaan/status/${Uri.encodeComponent(ticketNo)}',
    );
    final data = res['data'] as Map<String, dynamic>;
    return TicketDetail(
      detail: Map<String, dynamic>.from(data['detail'] as Map? ?? data),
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
    return _submitKomplain(
      unit: unitKerjaInternal.isEmpty ? 'Lainnya' : unitKerjaInternal,
      lainnya: unitKerjaInternal.isEmpty ? await roomName(ruangan ?? '') : null,
      pic: picInternal,
      permintaan: permintaan,
      noTelepon: noTelepon,
      extension: extension,
      ruangan: ruangan,
      qrPayload: qrPayload,
      kerusakan: kerusakan,
      keterangan: keterangan,
    );
  }

  Future<TicketResult> submitKomplainEksternal({
    required String lokasiExternal,
    String? unitExternal,
    required String picEksternal,
    required String permintaan,
    required String noTelepon,
    String? extension,
    String? ruangan,
    String? qrPayload,
    required String kerusakan,
    required String keterangan,
  }) async {
    final hasUnit = unitExternal?.trim().isNotEmpty == true;
    return _submitKomplain(
      unit: hasUnit ? unitExternal! : 'Lainnya',
      lainnya: hasUnit ? null : await roomName(lokasiExternal),
      pic: picEksternal,
      permintaan: permintaan,
      noTelepon: noTelepon,
      extension: extension,
      ruangan: ruangan ?? (hasUnit ? lokasiExternal : null),
      qrPayload: qrPayload,
      kerusakan: kerusakan,
      keterangan: keterangan,
    );
  }

  Future<TicketResult> _submitKomplain({
    required String unit,
    String? lainnya,
    required String pic,
    required String permintaan,
    required String noTelepon,
    String? extension,
    String? ruangan,
    String? qrPayload,
    required String kerusakan,
    required String keterangan,
  }) async {
    final res = await _api.postJson('komplain', {
      'unit_kerja': await _locationName('unit-kerja', unit),
      if (lainnya != null) 'unit_kerja_lainnya': lainnya,
      'pic': pic,
      'permintaan_komplain': permintaan,
      'permintaan': permintaan,
      'no_telepon': noTelepon,
      if (extension != null && extension.isNotEmpty) 'extension': extension,
      if (ruangan != null && ruangan.trim().isNotEmpty)
        'ruangan': await _locationName('ruangan', ruangan),
      if (qrPayload != null && qrPayload.trim().isNotEmpty)
        'qr_payload': qrPayload.trim(),
      'kerusakan': kerusakan,
      'keterangan': keterangan,
    });
    final data = res['data'] as Map<String, dynamic>;
    return TicketResult(
      ticketNo: data['ticket_no']?.toString() ?? '',
      message:
          (res['msg'] ?? res['message'])?.toString() ??
          'Komplain berhasil dikirim.',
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
      detail: Map<String, dynamic>.from(data['detail'] as Map? ?? data),
      history: (data['history'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }

  Future<int> _complaintId(String ticketNo, Object? id) async {
    final known = int.tryParse('$id');
    if (known != null && known > 0) return known;
    final detail = (await getKomplainStatus(ticketNo)).detail;
    final resolved = int.tryParse('${detail['komplain_id'] ?? detail['id']}');
    if (resolved == null || resolved <= 0) {
      throw const ApiException(0, 'ID komplain tidak tersedia dari server.');
    }
    return resolved;
  }

  Future<String> getKeteranganKomplain(String ticketNo, {Object? id}) async {
    final key = await _complaintId(ticketNo, id);
    final res = await _api.get('komplain/$key/keterangan');
    final data = res['data'];
    return (data is Map ? data['keterangan'] : data)?.toString() ?? '';
  }

  Future<bool> submitUlasan({
    required String ticketNo,
    Object? komplainId,
    required int rating,
    required String ulasanKategori,
    List<String>? ulasanKategoris,
    String? ulasan,
  }) async {
    final payload = <String, dynamic>{
      'rating': rating,
      'ulasan_kategori': ulasanKategoris != null && ulasanKategoris.isNotEmpty
          ? ulasanKategoris.join(', ')
          : ulasanKategori,
    };
    if (ulasan != null && ulasan.isNotEmpty) payload['ulasan'] = ulasan;

    await _api.postJson(
      'komplain/${await _complaintId(ticketNo, komplainId)}/ulasan',
      payload,
    );
    return true;
  }

  /// Selaras Web RSAB (`/admin/update_user`): pelapor menyelesaikan sendiri
  /// komplain berstatus Dibuat (1) dengan verifikasi 4 digit terakhir No. HP.
  Future<Map<String, dynamic>> userCompleteKomplain({
    required String ticketNo,
    Object? komplainId,
    required String validasiNohp,
    required String keteranganSelesai,
  }) async {
    final res = await _api.postJson(
      'komplain/${await _complaintId(ticketNo, komplainId)}/selesai',
      {
        'validasi_nohp': validasiNohp.trim(),
        'keterangan_selesai': keteranganSelesai.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<MyTicketsResult> getMyTickets({String? statusId, int page = 1}) async {
    final query = <String, dynamic>{if (page > 1) 'page': page};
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
