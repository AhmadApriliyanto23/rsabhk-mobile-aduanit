import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/ui/components/ticket_status_badge.dart';
import '../../../../core/utils/display_name_formatter.dart';
import '../../../../services/api_service.dart';

/// State terpusat untuk halaman Daftar Komplain & Permintaan IT (`DashboardReqPage`).
class DashboardReqState {
  const DashboardReqState({
    this.searchQuery = '',
    this.tanggalAwal,
    this.tanggalAkhir,
    this.selectedStatus,
    this.selectedRuangan,
    this.selectedKategori,
    this.apiStatuses = const [],
    this.apiRuangans,
    this.displayedTickets = const [],
    this.isLoadingTickets = true,
    this.isSortedAscending = true,
    this.optionsError,
    this.ticketError,
  });

  final String searchQuery;
  final DateTime? tanggalAwal;
  final DateTime? tanggalAkhir;
  final String? selectedStatus;
  final String? selectedRuangan;
  final String? selectedKategori;
  final List<Map<String, dynamic>> apiStatuses;
  final List<String>? apiRuangans;
  final List<Map<String, dynamic>> displayedTickets;
  final bool isLoadingTickets;
  final bool isSortedAscending;
  final String? optionsError;
  final String? ticketError;

  static const List<String> kategoriOptions = [
    'Semua Kategori',
    'Hardware',
    'Jaringan',
    'Software',
    'Sistem Aplikasi',
  ];

  static const List<String> fallbackStatuses = [
    'Dibuat',
    'Ditugaskan',
    'Proses',
    'Pending',
    'Menunggu Rating',
    'Selesai',
    'Selesai By User',
    'Batal',
    'Hangus',
  ];

  static const List<String> fallbackRuangans = [
    'Semua Ruangan',
    'Ruang Tanjung',
    'Ruang Teratai',
    'Ruang Widuri',
    'Laboratorium',
    'Instalasi Farmasi',
    'Klinik Terpadu Laktasi',
    'Klinik Terpadu Remaja',
    'Klinik Eksekutif Gigi Anak',
    'Laboratorium Patologi Klinik',
    'Klinik False Emergency',
    'Ruang Gambir',
    'Klinik Ginekologi',
    'Klinik Umroh dan Haji Terpadu',
    'Klinik Terpadu Kontrasepsi',
    'Klinik Genetika Klinik',
    'Klinik Gigi Ortodonti',
    'Klinik Eksekutif Gigi dan Mulut Umum',
    'Klinik Eksekutif Gigi Ortodonti',
    'Klinik Eksekutif Gigi Konservasi',
    'Klinik Terpadu Intervensi Pra Natal',
    'Klinik Terpadu Edukasi Keluarga',
    'Klinik Terpadu Kembar Siam',
    'Pusat Kelainan Bawaan Lahir Terpadu/Birth Defects Integrated Center (BIDIC)',
    'Klinik Terpadu Geriatri',
    'Klinik Terpadu Perempuan Sehat (KLIPS)',
    'Klinik Vaksinasi Terpadu',
    'Unit Pendidikan dan Pelatihan',
    'Lab. Sitogenetika dan Genetika Molekular',
    'CathLab',
    'Klinik Eksekutif Gigi Periodonsia',
    'Ruang IBS - Post Anesthesia Care Unit (PACU)',
    'Ruang IBS - Pusat Diagnostik',
    'Klinik Eksekutif Gigi Penyakit Mulut',
    'Klinik Gigi Penyakit Mulut',
    'Klinik Gigi Periodonsia',
    'Klinik Gigi Prostodonsia',
    'Klinik Pinere',
    'Klinik Konseling Gizi',
    'Klinik Eksekutif Fetal Echo',
    'Poli Kebidanan Klinik Utama',
    'Poli Anak Klinik Utama',
    'Terapi Sensori Integrasi Klinik Utama',
    'Terapi Okupasi Klinik Utama',
    'Terapi Wicara Klinik Utama',
    'Fisioterapi Klinik Utama',
    'Klinik Utama Bintaro',
    'RAK',
    'Inst. Penelitian Pusat Inisiatif Sekuensing Geom dan Biomedis',
    'Okupasi Terapi',
    'Bag. Informasi & Rekam Medik',
    'Ruang Melati',
    'Klinik Eksekutif Akupuntur',
    'Gudang Farmasi non Persediaan',
    'Farmasi Edelweis',
    'Ruang Produksi Gizi',
    'Kelompok Staf Medik Anak',
    'Staf Medik Fungsional Kebidanan',
    'Kelompok Staf Medik Bedah',
    'Gudang Bagian Umum',
    'Gudang Pinjaman',
    'Depo Farmasi Amarylis',
    'CSSD',
    'Gudang Terminal Gizi',
    'Gudang Terminal Laundry & CSSD',
    'Sarana Sandang dan Sterilisasi Sentral',
    'Inst. Prasarana Dan Sarana RS',
    'Kepala Subbagian Diklat Kesehatan',
    'Kepala Subbagian Diklat Non Kesehatan',
    'Kepala Subbagian Evaluasi Anggaran',
    'Ambulan',
    'Asrama Lantai VII',
    'Rawat Jalan Anak Administrasi Ruangan',
    'Instalasi Perinatal Terpadu dan Rujukan',
    'Kelompok Staf Medik Dokter Umum',
    'Kelompok Staf Medik Gigi dan Mulut',
    'Kelompok Staf Medik Kebidanan',
    'Kelompok Staf Medik Spesialis Lain',
    'Sekretaris Dewas',
    'Rawat Jalan Ibu Administrasi Ruangan',
    'IP3RS',
    'Farmasi 1',
    'Farmasi 2',
    'Farmasi 3 OK',
    'Farmasi 4',
    'Farmasi 9',
    'FARMASI 06',
    'Farmasi Steril Rawat Inap',
  ];

  List<String> get statusOptions {
    final names = apiStatuses
        .map(
          (status) => DashboardReqController.extractValue(
            status,
            const ['name', 'nama', 'label', 'status'],
            '',
          ),
        )
        .where((status) => status.isNotEmpty)
        .toSet()
        .toList();
    return names.isEmpty ? fallbackStatuses : names;
  }

  List<String> get ruanganOptions => apiRuangans == null
      ? fallbackRuangans
      : ['Semua Ruangan', ...apiRuangans!];

  DashboardReqState copyWith({
    String? searchQuery,
    DateTime? tanggalAwal,
    bool clearTanggalAwal = false,
    DateTime? tanggalAkhir,
    bool clearTanggalAkhir = false,
    String? selectedStatus,
    bool clearSelectedStatus = false,
    String? selectedRuangan,
    bool clearSelectedRuangan = false,
    String? selectedKategori,
    bool clearSelectedKategori = false,
    List<Map<String, dynamic>>? apiStatuses,
    List<String>? apiRuangans,
    List<Map<String, dynamic>>? displayedTickets,
    bool? isLoadingTickets,
    bool? isSortedAscending,
    String? optionsError,
    bool clearOptionsError = false,
    String? ticketError,
    bool clearTicketError = false,
  }) {
    return DashboardReqState(
      searchQuery: searchQuery ?? this.searchQuery,
      tanggalAwal: clearTanggalAwal ? null : (tanggalAwal ?? this.tanggalAwal),
      tanggalAkhir:
          clearTanggalAkhir ? null : (tanggalAkhir ?? this.tanggalAkhir),
      selectedStatus:
          clearSelectedStatus ? null : (selectedStatus ?? this.selectedStatus),
      selectedRuangan: clearSelectedRuangan
          ? null
          : (selectedRuangan ?? this.selectedRuangan),
      selectedKategori: clearSelectedKategori
          ? null
          : (selectedKategori ?? this.selectedKategori),
      apiStatuses: apiStatuses ?? this.apiStatuses,
      apiRuangans: apiRuangans ?? this.apiRuangans,
      displayedTickets: displayedTickets ?? this.displayedTickets,
      isLoadingTickets: isLoadingTickets ?? this.isLoadingTickets,
      isSortedAscending: isSortedAscending ?? this.isSortedAscending,
      optionsError:
          clearOptionsError ? null : (optionsError ?? this.optionsError),
      ticketError: clearTicketError ? null : (ticketError ?? this.ticketError),
    );
  }
}

class DashboardReqController extends Notifier<DashboardReqState> {
  @override
  DashboardReqState build() => const DashboardReqState();

  ApiService get _api => ref.read(apiServiceProvider);

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setTanggalAwal(DateTime? date) {
    state = state.copyWith(tanggalAwal: date, clearTanggalAwal: date == null);
  }

  void setTanggalAkhir(DateTime? date) {
    state = state.copyWith(tanggalAkhir: date, clearTanggalAkhir: date == null);
  }

  void setSelectedStatus(String? status) {
    state = state.copyWith(
      selectedStatus: status,
      clearSelectedStatus: status == null,
    );
  }

  void setSelectedRuangan(String? ruangan) {
    state = state.copyWith(
      selectedRuangan: ruangan,
      clearSelectedRuangan: ruangan == null,
    );
  }

  void setSelectedKategori(String? kategori) {
    state = state.copyWith(
      selectedKategori: kategori,
      clearSelectedKategori: kategori == null || kategori == 'Semua Kategori',
    );
  }

  void toggleSortByTicketNo() {
    final nextAsc = !state.isSortedAscending;
    final sorted = List<Map<String, dynamic>>.from(state.displayedTickets)
      ..sort((a, b) {
        final aNo = (a['noTiket'] ?? '').toString();
        final bNo = (b['noTiket'] ?? '').toString();
        return nextAsc ? aNo.compareTo(bNo) : bNo.compareTo(aNo);
      });
    state = state.copyWith(
      isSortedAscending: nextAsc,
      displayedTickets: sorted,
    );
  }

  Future<void> loadInitialData() async {
    try {
      final options = await _api.getOptions();
      if (!ref.mounted) return;
      state = state.copyWith(
        apiStatuses: List<Map<String, dynamic>>.from(options.statuses),
        apiRuangans: List<String>.from(options.ruangans),
        clearOptionsError: true,
      );
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(optionsError: e.message);
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(optionsError: 'Gagal memuat pilihan: $e');
    }

    if (!ref.mounted) return;
    await applyFilter();
  }

  /// Terapkan filter dan muat tiket komplain + permintaan.
  /// Mengembalikan pesan error jika gagal, atau `null` jika berhasil.
  Future<String?> applyFilter() async {
    final queryNama = state.searchQuery.trim().toLowerCase();
    final selectedStatusId = _statusIdFor(state.selectedStatus);
    final dateStart =
        state.tanggalAwal == null ? null : _apiDate(state.tanggalAwal!);
    final dateEnd =
        state.tanggalAkhir == null ? null : _apiDate(state.tanggalAkhir!);

    state = state.copyWith(isLoadingTickets: true);

    try {
      final result = await _api.getKomplainList(
        search: queryNama.isEmpty ? null : queryNama,
        statusId: selectedStatusId,
        unitKerja: state.selectedRuangan == null ||
                state.selectedRuangan == 'Semua Ruangan'
            ? null
            : state.selectedRuangan,
        kategori: state.selectedKategori == null ||
                state.selectedKategori == 'Semua Kategori'
            ? null
            : state.selectedKategori,
        tanggalAwal: dateStart,
        tanggalAkhir: dateEnd,
        page: 1,
        perPage: 50,
      );
      final items = result.items.map(_toTableItem).toList();

      // Sertakan tiket dari tabel `permintaans` agar tiket yang baru disubmit
      // lewat Form Permintaan IT juga tampil real-time di daftar ini.
      try {
        final dash = await _api.getDashboard();
        final rawPermintaans = dash.raw['latest_permintaans'];
        if (rawPermintaans is List) {
          for (final entry in rawPermintaans) {
            if (entry is! Map) continue;
            final raw = Map<String, dynamic>.from(entry);
            final ticketNo = raw['ticket_no']?.toString() ?? '-';
            final nama = cleanDisplayName(raw['pic']?.toString() ?? '-');
            final unit = raw['unit_kerja']?.toString() ?? '-';
            final extractedStatus = extractStatusLabel(raw['status']);
            final statusText = extractedStatus.isNotEmpty
                ? extractedStatus
                : permintaanStatusLabelFromId(raw['status_id']);

            if (queryNama.isNotEmpty &&
                !nama.toLowerCase().contains(queryNama) &&
                !ticketNo.toLowerCase().contains(queryNama) &&
                !unit.toLowerCase().contains(queryNama)) {
              continue;
            }
            if (state.selectedStatus != null &&
                state.selectedStatus != 'Semua Status' &&
                statusText.toLowerCase() !=
                    state.selectedStatus!.toLowerCase()) {
              continue;
            }
            if (state.selectedRuangan != null &&
                state.selectedRuangan != 'Semua Ruangan' &&
                unit.toLowerCase() != state.selectedRuangan!.toLowerCase()) {
              continue;
            }

            final rawDate = raw['created_at']?.toString() ?? '';
            items.add({
              'noTiket': ticketNo,
              'jenis': 'Permintaan',
              'namaPengusul': nama,
              'ruangan': unit,
              'kategori': raw['permintaan']?.toString() ?? 'Permintaan IT',
              'kerusakan':
                  raw['permintaan']?.toString() ?? 'Permintaan Layanan IT',
              'teknisi': '-',
              'status': statusText,
              'tanggal': parseApiDate(rawDate),
              'tanggalRaw': rawDate,
              'keterangan': raw['keterangan']?.toString() ?? '-',
            });
          }
        }
      } catch (_) {}

      if (!ref.mounted) return null;
      state = state.copyWith(
        displayedTickets: items,
        isLoadingTickets: false,
        clearTicketError: true,
      );
      return null;
    } on ApiException catch (e) {
      if (!ref.mounted) return e.message;
      state = state.copyWith(
        ticketError: e.message,
        isLoadingTickets: false,
      );
      return e.message;
    } catch (e) {
      final msg = 'Gagal memuat data komplain: $e';
      if (!ref.mounted) return msg;
      state = state.copyWith(
        ticketError: msg,
        isLoadingTickets: false,
      );
      return msg;
    }
  }

  Future<String?> resetFilter() async {
    state = state.copyWith(
      searchQuery: '',
      clearTanggalAwal: true,
      clearTanggalAkhir: true,
      clearSelectedStatus: true,
      clearSelectedRuangan: true,
      clearSelectedKategori: true,
    );
    return applyFilter();
  }

  Future<TicketDetail> fetchTicketDetail({
    required String ticketNo,
    required bool isPermintaan,
  }) {
    return isPermintaan
        ? _api.getPermintaanStatus(ticketNo)
        : _api.getKomplainStatus(ticketNo);
  }

  int? _statusIdFor(String? label) {
    if (label == null || label == 'Semua Status') return null;
    for (final status in state.apiStatuses) {
      final name = extractValue(
        status,
        const ['name', 'nama', 'label', 'status'],
      );
      if (name.toLowerCase() == label.toLowerCase()) {
        final id = status['id'] ?? status['status_id'];
        return int.tryParse(id?.toString() ?? '');
      }
    }
    return null;
  }

  String _apiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _toTableItem(KomplainItem item) {
    final raw = item.raw;
    final dateValue = extractValue(
      raw,
      const ['created_at', 'tanggal', 'tanggal_dibuat'],
      '',
    );
    return {
      'noTiket': extractValue(raw, const ['ticket_no', 'no_tiket', 'ticketNo']),
      'jenis': 'Komplain',
      'namaPengusul': cleanDisplayName(
        extractValue(raw, const [
          'pic_internal',
          'pic_eksternal',
          'pic',
          'nama_pengusul',
        ]),
      ),
      'ruangan': extractValue(raw, const [
        'unit_kerja_internal',
        'lokasi_external',
        'unit_kerja',
        'ruangan',
      ]),
      'kategori': extractValue(raw, const ['permintaan', 'kategori']),
      'kerusakan': extractValue(raw, const ['kerusakan', 'judul_kerusakan']),
      'teknisi': cleanDisplayNameList(
        extractValue(raw, const ['teknisi', 'nama_teknisi']),
      ),
      'status': () {
        final label = extractStatusLabel(
          raw['display_status'] ??
              raw['status'] ??
              raw['status_name'] ??
              raw['nama_status'],
        );
        if (label.isNotEmpty) return label;
        return statusLabelFromId(raw['status_id']);
      }(),
      'tanggal': parseApiDate(dateValue),
      'tanggalRaw': dateValue,
      'keterangan': item.keterangan.isNotEmpty ? item.keterangan : '-',
    };
  }

  static DateTime? parseApiDate(String rawDate) {
    final trimmed = rawDate.trim();
    if (trimmed.isEmpty) return null;
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;
    // Format DD-MM-YYYY (opsional HH:mm) dari Laravel Asia/Jakarta
    final dmy = RegExp(
      r'^(\d{2})-(\d{2})-(\d{4})(?:\s+(\d{2}):(\d{2}))?',
    ).firstMatch(trimmed);
    if (dmy != null) {
      final day = int.tryParse(dmy.group(1)!) ?? 1;
      final month = int.tryParse(dmy.group(2)!) ?? 1;
      final year = int.tryParse(dmy.group(3)!) ?? 2026;
      final hour = int.tryParse(dmy.group(4) ?? '0') ?? 0;
      final minute = int.tryParse(dmy.group(5) ?? '0') ?? 0;
      return DateTime(year, month, day, hour, minute);
    }
    return null;
  }

  static String extractValue(
    Map<String, dynamic> item,
    List<String> keys, [
    String fallback = '-',
  ]) {
    for (final key in keys) {
      final value = item[key];
      if (value is List) {
        final names = value
            .map((e) {
              if (e is Map) {
                return (e['status'] ??
                        e['nama_status'] ??
                        e['name'] ??
                        e['nama'] ??
                        e['label'] ??
                        '')
                    .toString()
                    .trim();
              }
              return extractStatusLabel(e);
            })
            .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
            .toList();
        if (names.isNotEmpty) return names.join(', ');
      } else if (value is Map) {
        final nested = value['status'] ??
            value['nama_status'] ??
            value['name'] ??
            value['nama'] ??
            value['label'];
        if (nested != null &&
            nested is! Map &&
            nested is! List &&
            nested.toString().trim().isNotEmpty &&
            nested.toString().trim().toLowerCase() != 'null') {
          return nested.toString().trim();
        }
      } else if (value != null) {
        final rawText = value.toString().trim();
        if (rawText.isEmpty || rawText.toLowerCase() == 'null') continue;
        if (rawText.startsWith('{') && rawText.endsWith('}')) {
          final safe = extractStatusLabel(rawText);
          if (safe.isNotEmpty) return safe;
          continue;
        }
        return rawText;
      }
    }
    return fallback;
  }

  static String statusLabelFromId(dynamic statusId) {
    return switch (int.tryParse(statusId?.toString() ?? '')) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 => 'Pending',
      4 => 'Selesai',
      5 => 'Batal',
      6 => 'Hangus',
      7 => 'Selesai By User',
      8 => 'Ditugaskan',
      _ => '-',
    };
  }

  static String permintaanStatusLabelFromId(dynamic statusId) {
    return switch (int.tryParse(statusId?.toString() ?? '')) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 || 7 => 'Selesai',
      4 => 'Ditolak',
      5 => 'Batal',
      6 => 'Hangus',
      _ => '-',
    };
  }
}

final dashboardReqControllerProvider =
    NotifierProvider.autoDispose<DashboardReqController, DashboardReqState>(
  DashboardReqController.new,
);
