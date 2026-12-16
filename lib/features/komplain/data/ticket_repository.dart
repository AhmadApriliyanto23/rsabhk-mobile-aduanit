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

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      final nested = data['data'] ?? data['items'] ?? data['list'];
      if (nested is List) return nested;
    }
    return const [];
  }

  Future<List<dynamic>> _fetchMasterList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final res = await _api.get(path, query: query);
      return _extractList(res['data']);
    } catch (_) {
      return const [];
    }
  }

  /// Ambil pilihan form dari endpoint `/master/*` resmi server (cache 15 menit).
  Future<FormOptions> getOptions({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cachedOptions != null &&
        _optionsCachedAt != null &&
        now.difference(_optionsCachedAt!) < _optionsCacheTtl) {
      return _cachedOptions!;
    }
    final results = await Future.wait<List<dynamic>>([
      _fetchMasterList('master/unit-kerja-permintaan'),
      _fetchMasterList('master/unit-kerja'),
      _fetchMasterList('master/ruangan'),
      _fetchMasterList('master/status-komplain'),
      _fetchMasterList('master/status-permintaan'),
      _fetchMasterList('master/teknisi'),
    ]);
    final units = results[0].isNotEmpty ? results[0] : results[1];
    final parsed = FormOptions(
      raw: {
        'units': units,
        'units_smart': results[1],
        'ruangans': results[2],
        'statuses': results[3],
        'permintaan_statuses': results[4],
        'teknisi': results[5],
        'tipes': const <String>[],
      },
    );
    _cachedOptions = parsed;
    _optionsCachedAt = now;
    return parsed;
  }

  Future<List<Map<String, dynamic>>> getMasterUnitKerja() async {
    final rows = await _fetchMasterList('master/unit-kerja');
    return rows
        .map((e) => e is Map ? Map<String, dynamic>.from(e) : {'name': '$e'})
        .toList();
  }

  Future<List<Map<String, dynamic>>> getMasterUnitKerjaPermintaan() async {
    final rows = await _fetchMasterList('master/unit-kerja-permintaan');
    return rows
        .map((e) => e is Map ? Map<String, dynamic>.from(e) : {'name': '$e'})
        .toList();
  }

  Future<List<Map<String, dynamic>>> getMasterRuangan() async {
    final rows = await _fetchMasterList('master/ruangan');
    return rows
        .map((e) => e is Map ? Map<String, dynamic>.from(e) : {'name': '$e'})
        .toList();
  }

  /// Ruangan dinamis berdasarkan unit kerja (SMART v1: `GET /master/ruangan-by-unit?unit=...`).
  Future<List<String>> getRuanganByUnit(String unit) async {
    final trimmed = unit.trim();
    if (trimmed.isEmpty) return const [];
    final rows = await _fetchMasterList(
      'master/ruangan-by-unit',
      query: {'unit': trimmed},
    );
    return rows
        .map((e) {
          if (e is Map) {
            return (e['name'] ?? e['nama'] ?? e['nama_ruangan'] ?? e['ruangan'] ?? '')
                .toString()
                .trim();
          }
          return e.toString().trim();
        })
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// Pegawai dinamis berdasarkan unit kerja (SMART v1: `GET /master/pegawai-by-unit?unit=...`).
  Future<List<String>> getPegawaiByUnit(String unit) async {
    final trimmed = unit.trim();
    if (trimmed.isEmpty) return const [];
    final rows = await _fetchMasterList(
      'master/pegawai-by-unit',
      query: {'unit': trimmed},
    );
    return rows
        .map((e) {
          if (e is Map) {
            return (e['name'] ?? e['nama'] ?? e['nama_pegawai'] ?? '')
                .toString()
                .trim();
          }
          return e.toString().trim();
        })
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<List<Map<String, dynamic>>> getMasterTeknisi() async {
    final rows = await _fetchMasterList('master/teknisi');
    return rows
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getStatusKomplain() async {
    final rows = await _fetchMasterList('master/status-komplain');
    return rows
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getStatusPermintaan() async {
    final rows = await _fetchMasterList('master/status-permintaan');
    return rows
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<DashboardData> getDashboard({
    String? tanggalAwal,
    String? tanggalAkhir,
  }) async {
    final query = <String, String>{};
    if (tanggalAwal != null) query['tanggal_awal'] = tanggalAwal;
    if (tanggalAkhir != null) query['tanggal_akhir'] = tanggalAkhir;

    final res = await _api.get(
      'komplain',
      query: query.isEmpty ? null : query,
    );
    final rows = _extractList(res['data'])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    int countBy(Set<int> ids) => rows
        .where((r) => ids.contains(int.tryParse('${r['status_id']}') ?? 0))
        .length;

    return DashboardData(
      raw: {
        'total': rows.length,
        'dibuat': countBy({1}),
        'ditugaskan': countBy({8}),
        'proses': countBy({2}),
        'pending': countBy({3}),
        'menunggu_ulasan': countBy({4, 6}),
        'selesai': countBy({4, 6, 7}),
        'batal': countBy({5}),
        'komplains': rows,
        'tickets': rows,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getActiveAnnouncements() async {
    // Endpoint `/announcements/active` belum tersedia di server 8002.
    return const [];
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

  static const Map<int, String> _ratingKategoriByStar = {
    1: 'Sangat Buruk',
    2: 'Buruk',
    3: 'Cukup',
    4: 'Baik',
    5: 'Baik Sekali',
  };

  static const Set<String> _validUlasanKategoris = {
    'Sangat Buruk',
    'Buruk',
    'Cukup',
    'Baik',
    'Baik Sekali',
  };

  Future<bool> submitUlasan({
    required String ticketNo,
    Object? komplainId,
    required int rating,
    required String ulasanKategori,
    List<String>? ulasanKategoris,
    String? ulasan,
  }) async {
    final clampedStar = rating.clamp(1, 5);
    final rawCat = ulasanKategori.trim();
    final serverKategori = _validUlasanKategoris.contains(rawCat)
        ? rawCat
        : (_ratingKategoriByStar[clampedStar] ?? 'Baik');

    final extraTags = (ulasanKategoris != null && ulasanKategoris.isNotEmpty)
        ? ulasanKategoris
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty && !_validUlasanKategoris.contains(e))
            .toList()
        : (rawCat.isNotEmpty && !_validUlasanKategoris.contains(rawCat)
            ? [rawCat]
            : const <String>[]);

    final trimmedNote = ulasan?.trim() ?? '';
    final combinedNote = extraTags.isEmpty
        ? trimmedNote
        : trimmedNote.isEmpty
            ? '[${extraTags.join(', ')}]'
            : '[${extraTags.join(', ')}] $trimmedNote';

    final payload = <String, dynamic>{
      'rating': clampedStar,
      'ulasan_kategori': serverKategori,
      if (combinedNote.isNotEmpty) 'ulasan': combinedNote,
    };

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

  /// User membatalkan sendiri komplainnya (`POST /komplain/{id}/batal`,
  /// status 1/3/8, verifikasi 4 digit terakhir No. HP & alasan).
  Future<Map<String, dynamic>> userCancelKomplain({
    required String ticketNo,
    Object? komplainId,
    required String validasiNohp,
    required String keteranganBatal,
  }) async {
    final res = await _api.postJson(
      'komplain/${await _complaintId(ticketNo, komplainId)}/batal',
      {
        'validasi_nohp': validasiNohp.trim(),
        'keterangan_batal': keteranganBatal.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<int> _permintaanId(String ticketNo, Object? id) async {
    final known = int.tryParse('$id');
    if (known != null && known > 0) return known;
    final detail = (await getPermintaanStatus(ticketNo)).detail;
    final resolved = int.tryParse('${detail['permintaan_id'] ?? detail['id']}');
    if (resolved == null || resolved <= 0) {
      throw const ApiException(0, 'ID permintaan tidak tersedia dari server.');
    }
    return resolved;
  }

  /// User membatalkan sendiri permintaannya (`POST /permintaan/{id}/batal`,
  /// status 1/2, verifikasi 4 digit terakhir No. HP & alasan).
  Future<Map<String, dynamic>> userCancelPermintaan({
    required String ticketNo,
    Object? permintaanId,
    required String validasiNohp,
    required String keterangan,
  }) async {
    final res = await _api.postJson(
      'permintaan/${await _permintaanId(ticketNo, permintaanId)}/batal',
      {
        'validasi_nohp': validasiNohp.trim(),
        'keterangan': keterangan.trim(),
      },
    );
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<MyTicketsResult> getMyTickets({String? statusId, int page = 1}) async {
    final query = <String, dynamic>{if (page > 1) 'page': page};
    if (statusId != null && statusId.isNotEmpty) query['status_id'] = statusId;

    final res = await _api.get('komplain', query: query);
    final tickets = _extractList(res['data'])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final needsRating = tickets.where((t) {
      final sid = int.tryParse('${t['status_id']}') ?? 0;
      final rated = (num.tryParse('${t['rating']}') ?? 0) > 0;
      return (sid == 4 || sid == 6) && !rated;
    }).length;

    return MyTicketsResult(
      tickets: tickets,
      summary: {
        'total': tickets.length,
        'needs_rating': needsRating,
      },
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
