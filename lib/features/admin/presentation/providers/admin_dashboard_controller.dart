import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/utils/display_name_formatter.dart';
import '../../../../services/api_service.dart';
import '../models/admin_models.dart';

/// State terpusat untuk Panel Admin IT (Dashboard, List Permintaan, Monitoring, Master).
class AdminDashboardState {
  const AdminDashboardState({
    required this.draftMonth,
    required this.appliedMonth,
    this.tickets = const [],
    this.serverCounts = const {},
    this.unitFilterOptions = const ['Semua Unit'],
    this.selectedStatusFilter = 'Semua Status',
    this.selectedUnitFilter = 'Semua Unit',
    this.selectedKategoriFilter = 'Semua Kategori',
    this.selectedKomplainTab = 'open',
    this.searchQuery = '',
    this.currentUserId = 0,
    bool adminQueue = false,
    Map<String, Set<String>> taskNumbers = const {},
    this.isRefreshing = false,
    this.isLoadingSectionData = false,
    this.isLoadingHistoryTab = false,
    this.syncedFromApi = false,
    this.remoteDashboard,
    this.liveTeknisiList = const [],
    this.remoteMonitoringSmart,
    this.remoteUsers = const [],
    this.remoteAplikasi = const [],
    this.remoteSerenicEncounters = const [],
    this.lastSyncedAt,
    this.komplainPage = 1,
    this.komplainLastPage = 1,
    this.isLoadingMoreTickets = false,
  }) : _adminQueue = adminQueue,
       _taskNumbers = taskNumbers;

  final DateTime draftMonth;
  final DateTime appliedMonth;
  final List<AdminTicket> tickets;
  final Map<String, int> serverCounts;
  final List<String> unitFilterOptions;
  final String selectedStatusFilter;
  final String selectedUnitFilter;
  final String selectedKategoriFilter;
  final String selectedKomplainTab;
  final String searchQuery;
  final int currentUserId;
  // State sebelum hot reload belum memiliki data antrean admin.
  final bool? _adminQueue;
  final Map<String, Set<String>>? _taskNumbers;
  bool get adminQueue => _adminQueue ?? false;
  Map<String, Set<String>> get taskNumbers => _taskNumbers ?? const {};
  final bool isRefreshing;
  final bool isLoadingSectionData;
  final bool isLoadingHistoryTab;
  final bool syncedFromApi;
  final AdminDashboardKomplainData? remoteDashboard;
  final List<String> liveTeknisiList;
  final Map<String, dynamic>? remoteMonitoringSmart;
  final List<Map<String, dynamic>> remoteUsers;
  final List<Map<String, dynamic>> remoteAplikasi;
  final List<Map<String, dynamic>> remoteSerenicEncounters;
  final DateTime? lastSyncedAt;
  final int komplainPage;
  final int komplainLastPage;
  final bool isLoadingMoreTickets;

  bool get hasMoreKomplain => komplainPage < komplainLastPage;

  static const List<String> fallbackTeknisi = [
    'Andi Pratama — Hardware & Jaringan',
    'Budi Santoso — Infrastruktur & WiFi',
    'Citra Lestari — SIMRS & Aplikasi',
    'Dimas Saputra — Workstation & Printer',
    'Eka Wijaya — Database & Integrasi',
  ];

  List<String> get daftarTeknisi =>
      liveTeknisiList.isNotEmpty ? liveTeknisiList : fallbackTeknisi;

  List<String> get resolvedMasterUsers => remoteUsers.isNotEmpty
      ? remoteUsers.map((u) {
          final name = cleanDisplayName(u['name']?.toString() ?? '-');
          final email = u['email']?.toString() ?? '';
          final active =
              (u['is_active'] as num?)?.toInt() == 1 ? 'Aktif' : 'Nonaktif';
          return email.isNotEmpty
              ? '$name — $email ($active)'
              : '$name ($active)';
        }).toList()
      : daftarTeknisi;

  int get openFollowUpCount => tickets.where((t) {
        final st = t.status.toLowerCase();
        return !t.isExpired &&
            st != 'selesai' &&
            st != 'selesai tl' &&
            st != 'selesai by user' &&
            st != 'batal' &&
            st != 'ditolak' &&
            !st.contains('hangus') &&
            !st.contains('expired');
      }).length;

  List<AdminTicket> get _komplainInAppliedMonth => tickets.where((t) {
        return t.jenis == 'Komplain' &&
            t.periodMonth.year == appliedMonth.year &&
            t.periodMonth.month == appliedMonth.month;
      }).toList();

  List<AdminTicket> get _permintaanInAppliedMonth => tickets.where((t) {
        return t.jenis == 'Permintaan' &&
            t.periodMonth.year == appliedMonth.year &&
            t.periodMonth.month == appliedMonth.month;
      }).toList();

  int _countKomplain(bool Function(String s) predicate) =>
      _komplainInAppliedMonth
          .where((t) => predicate(t.status.toLowerCase()))
          .length;

  int _countPermintaan(bool Function(String s) predicate) =>
      _permintaanInAppliedMonth
          .where((t) => predicate(t.status.toLowerCase()))
          .length;

  int get dibuatCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.dibuat +
          _countPermintaan((s) => s == 'dibuat' || s == 'baru')
      : _countKomplain((s) => s == 'dibuat' || s == 'baru');

  int get ditugaskanCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.ditugaskan
      : _countKomplain((s) => s == 'ditugaskan');

  int get prosesCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.proses +
          _countPermintaan((s) => s == 'proses' || s == 'diproses')
      : _countKomplain((s) => s == 'proses' || s == 'diproses');

  int get pendingCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.pending +
          _countPermintaan((s) => s == 'pending' || s == 'menunggu')
      : _countKomplain((s) => s == 'pending' || s == 'menunggu');

  int get menungguUlasanCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.menungguUlasan +
          _countPermintaan((s) => s == 'selesai tl' || s == 'menunggu ulasan')
      : _countKomplain((s) => s == 'selesai tl' || s == 'menunggu ulasan');

  int get selesaiCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.selesai + _countPermintaan((s) => s == 'selesai')
      : _countKomplain((s) => s == 'selesai');

  int get totalPeriodeCount => (syncedFromApi && remoteDashboard != null)
      ? remoteDashboard!.total + _permintaanInAppliedMonth.length
      : _komplainInAppliedMonth.length;

  List<TechnicianPerfRow> get technicianPerfRows {
    if (syncedFromApi && remoteDashboard != null) {
      return remoteDashboard!.teknisiPerforma.map((row) {
        final ratingRaw = row['rating_rata_rata'];
        final rating =
            ratingRaw == null ? null : double.tryParse(ratingRaw.toString());
        return TechnicianPerfRow(
          namaTeknisi: cleanDisplayName(row['name']?.toString() ?? 'Teknisi IT'),
          totalSelesai:
              int.tryParse(row['total_komplain']?.toString() ?? '0') ?? 0,
          ratingRataRata: rating,
          jumlahUlasan:
              int.tryParse(row['jumlah_ulasan']?.toString() ?? '0') ?? 0,
          prosesUnder15:
              int.tryParse(row['kurang_15_menit']?.toString() ?? '0') ?? 0,
          prosesOverEq15:
              int.tryParse(row['lebih_15_menit']?.toString() ?? '0') ?? 0,
          selesaiUnder30:
              int.tryParse(row['proses_kurang_30_menit']?.toString() ?? '0') ??
                  0,
          selesaiOverEq30:
              int.tryParse(row['proses_lebih_30_menit']?.toString() ?? '0') ??
                  0,
        );
      }).toList();
    }

    final completed = _komplainInAppliedMonth
        .where((t) => t.status.toLowerCase() == 'selesai')
        .toList();
    if (completed.isEmpty) return const [];

    final grouped = <String, List<AdminTicket>>{};
    for (final ticket in completed) {
      final tech = (ticket.teknisi ?? 'Belum Ditugaskan').split(' — ').first;
      grouped.putIfAbsent(tech, () => []).add(ticket);
    }

    final rows = grouped.entries.map((entry) {
      final list = entry.value;
      final rated = list.where((t) => t.rating != null).toList();
      final avgRating = rated.isEmpty
          ? null
          : rated.map((t) => t.rating!).reduce((a, b) => a + b) / rated.length;
      return TechnicianPerfRow(
        namaTeknisi: entry.key,
        totalSelesai: list.length,
        ratingRataRata: avgRating,
        jumlahUlasan: rated.length,
        prosesUnder15: list.where((t) => t.processMinutes < 15).length,
        prosesOverEq15: list.where((t) => t.processMinutes >= 15).length,
        selesaiUnder30: list.where((t) => t.resolveMinutes < 30).length,
        selesaiOverEq30: list.where((t) => t.resolveMinutes >= 30).length,
      );
    }).toList();

    rows.sort((a, b) => b.totalSelesai.compareTo(a.totalSelesai));
    return rows;
  }

  bool _matchesTab(AdminTicket ticket, String tab) {
    final st = ticket.status.toLowerCase();
    if (adminQueue) {
      if (ticket.jenis != 'Komplain') return false;
      final id = ticket.statusId;
      if (tab == 'histori') return ticket.isExpired || (id >= 3 && id <= 7);
      if (tab == 'ditugaskan' || tab == 'proses') {
        final mine = taskNumbers[tab]?.contains(ticket.ticketNo) ??
            ticket.isAssignedToUser(currentUserId);
        return mine && !ticket.isExpired && id == (tab == 'proses' ? 2 : 8);
      }
    }
    switch (tab) {
      case 'open':
        return !ticket.isExpired &&
            (ticket.statusId == 1 || st == 'dibuat' || st == 'baru');
      case 'ditugaskan':
        return !ticket.isExpired &&
            (ticket.statusId == 8 ||
                st == 'ditugaskan' ||
                ticket.canStartProcess);
      case 'proses':
        return !ticket.isExpired &&
            (ticket.statusId == 2 ||
                ticket.statusId == 3 ||
                st == 'proses' ||
                st == 'diproses' ||
                st == 'pending' ||
                ticket.canFinishMyAssignment);
      case 'histori':
        if (!ticket.isHistoryStatus) return false;
        if (syncedFromApi || currentUserId > 0) {
          return ticket.isAssignedToUser(currentUserId);
        }
        return true;
      case 'semua':
      default:
        return true;
    }
  }

  /// Filter pencarian, unit, dan kategori yang berlaku untuk daftar maupun
  /// angka badge tab, supaya angka pada tab selalu sama dengan jumlah kartu
  /// yang tampil saat tab itu dibuka.
  bool _matchesCommonFilters(AdminTicket ticket) {
    final query = searchQuery.trim().toLowerCase();
    if (selectedKategoriFilter != 'Semua Kategori' &&
        ticket.kategori.toLowerCase() != selectedKategoriFilter.toLowerCase()) {
      return false;
    }
    if (selectedUnitFilter != 'Semua Unit' &&
        ticket.unitKerja.toLowerCase() != selectedUnitFilter.toLowerCase()) {
      return false;
    }
    if (query.isNotEmpty) {
      final haystack = [
        ticket.ticketNo,
        ticket.judul,
        ticket.kategori,
        ticket.pelapor,
        ticket.unitKerja,
        ticket.teknisi ?? '',
        ticket.effectiveStatus,
        ticket.jenis,
      ].join(' ').toLowerCase();
      if (!haystack.contains(query)) return false;
    }
    return true;
  }

  int _tabCount(String tab) => tickets
      .where((t) => _matchesTab(t, tab) && _matchesCommonFilters(t))
      .length;

  int _badge(String tab) {
    if (searchQuery.trim().isEmpty && selectedKategoriFilter == 'Semua Kategori' &&
        selectedUnitFilter == 'Semua Unit' && selectedStatusFilter == 'Semua Status') {
      return serverCounts[tab] ?? _tabCount(tab);
    }
    return _tabCount(tab);
  }

  int get openTabCount => _badge('open');

  int get ditugaskanTabCount => _badge('ditugaskan');

  int get prosesTabCount => _tabCount('proses');

  int get myHistoryTabCount => _tabCount('histori');

  int get allTabCount => _tabCount('semua');

  List<AdminTicket> get filteredTickets {
    return tickets.where((ticket) {
      if (!_matchesTab(ticket, selectedKomplainTab)) return false;
      if (selectedStatusFilter != 'Semua Status' &&
          ticket.status.toLowerCase() != selectedStatusFilter.toLowerCase() &&
          ticket.effectiveStatus.toLowerCase() !=
              selectedStatusFilter.toLowerCase()) {
        return false;
      }
      return _matchesCommonFilters(ticket);
    }).toList();
  }

  AdminDashboardState copyWith({
    DateTime? draftMonth,
    DateTime? appliedMonth,
    List<AdminTicket>? tickets,
    Map<String, int>? serverCounts,
    List<String>? unitFilterOptions,
    String? selectedStatusFilter,
    String? selectedUnitFilter,
    String? selectedKategoriFilter,
    String? selectedKomplainTab,
    String? searchQuery,
    int? currentUserId,
    bool? adminQueue,
    Map<String, Set<String>>? taskNumbers,
    bool clearDashboard = false,
    bool? isRefreshing,
    bool? isLoadingSectionData,
    bool? isLoadingHistoryTab,
    bool? syncedFromApi,
    AdminDashboardKomplainData? remoteDashboard,
    List<String>? liveTeknisiList,
    Map<String, dynamic>? remoteMonitoringSmart,
    List<Map<String, dynamic>>? remoteUsers,
    List<Map<String, dynamic>>? remoteAplikasi,
    List<Map<String, dynamic>>? remoteSerenicEncounters,
    DateTime? lastSyncedAt,
    int? komplainPage,
    int? komplainLastPage,
    bool? isLoadingMoreTickets,
  }) {
    return AdminDashboardState(
      draftMonth: draftMonth ?? this.draftMonth,
      appliedMonth: appliedMonth ?? this.appliedMonth,
      tickets: tickets ?? this.tickets,
      serverCounts: serverCounts ?? this.serverCounts,
      unitFilterOptions: unitFilterOptions ?? this.unitFilterOptions,
      selectedStatusFilter: selectedStatusFilter ?? this.selectedStatusFilter,
      selectedUnitFilter: selectedUnitFilter ?? this.selectedUnitFilter,
      selectedKategoriFilter:
          selectedKategoriFilter ?? this.selectedKategoriFilter,
      selectedKomplainTab: selectedKomplainTab ?? this.selectedKomplainTab,
      searchQuery: searchQuery ?? this.searchQuery,
      currentUserId: currentUserId ?? this.currentUserId,
      adminQueue: adminQueue ?? this.adminQueue,
      taskNumbers: taskNumbers ?? this.taskNumbers,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingSectionData: isLoadingSectionData ?? this.isLoadingSectionData,
      isLoadingHistoryTab: isLoadingHistoryTab ?? this.isLoadingHistoryTab,
      syncedFromApi: syncedFromApi ?? this.syncedFromApi,
      remoteDashboard: clearDashboard ? null : remoteDashboard ?? this.remoteDashboard,
      liveTeknisiList: liveTeknisiList ?? this.liveTeknisiList,
      remoteMonitoringSmart:
          remoteMonitoringSmart ?? this.remoteMonitoringSmart,
      remoteUsers: remoteUsers ?? this.remoteUsers,
      remoteAplikasi: remoteAplikasi ?? this.remoteAplikasi,
      remoteSerenicEncounters:
          remoteSerenicEncounters ?? this.remoteSerenicEncounters,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      komplainPage: komplainPage ?? this.komplainPage,
      komplainLastPage: komplainLastPage ?? this.komplainLastPage,
      isLoadingMoreTickets: isLoadingMoreTickets ?? this.isLoadingMoreTickets,
    );
  }
}

class AdminDashboardController extends Notifier<AdminDashboardState> {
  bool _isLoadingAdminData = false;
  Future<void>? _historyLoadFuture;
  DateTime? _lastSyncAt;
  final Map<String, String> _localPrioritasByTicket = {};
  final Map<String, List<AdminLogEntry>> _localLogsByTicket = {};

  @override
  AdminDashboardState build() {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final session = ref.read(authSessionProvider);
    return AdminDashboardState(
      draftMonth: currentMonth,
      appliedMonth: currentMonth,
      currentUserId: session.userId,
    );
  }

  ApiService get _api => ref.read(apiServiceProvider);

  String _formatApiMonth(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}';

  void setStatusFilter(String status) {
    state = state.copyWith(selectedStatusFilter: status);
  }

  void setUnitFilter(String unit) {
    state = state.copyWith(selectedUnitFilter: unit);
  }

  void setKategoriFilter(String kategori) {
    state = state.copyWith(selectedKategoriFilter: kategori);
  }

  void setKomplainTab(String tab) {
    state = state.copyWith(
      selectedKomplainTab: tab,
      selectedStatusFilter: 'Semua Status',
    );
    if (tab == 'histori' && state.syncedFromApi) {
      loadMyHistoryTickets();
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void resetFilters() {
    state = state.copyWith(
      selectedStatusFilter: 'Semua Status',
      selectedUnitFilter: 'Semua Unit',
      selectedKategoriFilter: 'Semua Kategori',
      selectedKomplainTab: 'open',
      searchQuery: '',
    );
  }

  void setDraftMonth(DateTime month) {
    state = state.copyWith(draftMonth: month);
  }

  Future<bool> applyDraftMonth() async {
    state = state.copyWith(appliedMonth: state.draftMonth);
    return loadAdminData(showFeedback: false, force: true);
  }

  Future<bool> resetMonthToCurrent() async {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month);
    state = state.copyWith(draftMonth: current, appliedMonth: current);
    return loadAdminData(showFeedback: false, force: true);
  }

  AdminTicket? _parseKomplainItem(
    KomplainItem item, {
    required String logNote,
  }) {
    final raw = item.raw;
    final ticketNo = item.ticketNo.isNotEmpty
        ? item.ticketNo
        : _readRaw(raw, const ['no_tiket', 'ticketNo'], '-');
    if (ticketNo == '-' || ticketNo.isEmpty) return null;

    final statusRaw = _statusNameFromId(
      raw['status_id'],
      _readRaw(raw, const ['status', 'status_name', 'nama_status'], ''),
    );
    final unitRaw = _readRaw(
      raw,
      const [
        'unit_kerja_internal',
        'lokasi_external',
        'unit_kerja',
        'ruangan',
      ],
      'Unit Layanan RSAB',
    );
    final pelaporRaw = cleanDisplayName(
      _readRaw(
        raw,
        const ['pic_internal', 'pic_eksternal', 'pic', 'nama_pengusul'],
        'Pelapor RSAB',
      ),
    );
    final phoneRaw = _readRaw(
      raw,
      const ['no_telepon', 'no_telpon', 'telepon'],
      '-',
    );
    final judulRaw = _readRaw(
      raw,
      const ['kerusakan', 'judul_kerusakan', 'permintaan'],
      'Tiket Komplain IT',
    );
    final ketRaw = _readRaw(
      raw,
      const ['keterangan', 'deskripsi'],
      'Tidak ada keterangan tambahan.',
    );
    final tglRaw = _readRaw(
      raw,
      const ['created_at', 'tanggal', 'tanggal_dibuat'],
      'Hari ini',
    );
    final teknisiRaw = cleanDisplayNameList(
      _readRaw(
        raw,
        const ['teknisi', 'nama_teknisi'],
        '',
      ),
    );

    final assignedIds = (raw['assigned_teknisi_ids'] as List? ?? [])
        .map((e) => int.tryParse(e.toString()))
        .whereType<int>()
        .where((id) => id > 0)
        .toList();
    final assignRecords = (raw['assign_records'] as List? ?? [])
        .whereType<Map>()
        .map((e) {
          final m = Map<String, dynamic>.from(e);
          if (m['name'] != null) {
            m['name'] = cleanDisplayName(m['name'].toString());
          }
          return m;
        })
        .toList();
    final ratingTeknisi = (raw['rating_teknisi'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final expiresAtRaw = raw['expires_at']?.toString();
    final savedLogs = _localLogsByTicket[ticketNo];

    return AdminTicket(
      komplainId: int.tryParse('${raw['komplain_id'] ?? raw['id']}'),
      ticketNo: ticketNo,
      jenis: 'Komplain',
      unitKerja: unitRaw,
      pelapor: pelaporRaw,
      noTelepon: phoneRaw,
      judul: judulRaw,
      keterangan: ketRaw,
      tanggal: tglRaw,
      status: statusRaw,
      statusId: int.tryParse('${raw['status_id']}') ?? 1,
      displayStatus: raw['display_status']?.toString(),
      kategori: (raw['permintaan'] ?? raw['permintaan_komplain'])?.toString() ?? '',
      myAssignId: int.tryParse('${raw['my_assign_id'] ?? raw['assign_id']}'),
      myIsEnd: (raw['my_is_end'] as num?)?.toInt(),
      canStartProcess: raw['can_start_process'] == true,
      canFinishMyAssignment: raw['can_finish_my_assignment'] == true,
      canJoin: raw['can_join'] == true,
      assignRecords: assignRecords,
      teknisi: teknisiRaw.isEmpty || teknisiRaw == '-' ? null : teknisiRaw,
      assignedTeknisiIds: assignedIds,
      completedBy: raw['completed_by']?.toString(),
      selesaiAt: raw['selesai_at']?.toString(),
      pendingNote: raw['pending_note']?.toString(),
      pendingNoteBy: raw['pending_note_by']?.toString(),
      pendingAt: raw['pending_at']?.toString(),
      expiresAt: expiresAtRaw != null ? DateTime.tryParse(expiresAtRaw) : null,
      remainingSeconds: (raw['remaining_seconds'] as num?)?.toInt() ?? 0,
      isExpired: raw['is_expired'] == true ||
          statusRaw.toLowerCase().contains('hangus'),
      ratingTeknisi: ratingTeknisi,
      prioritas: _localPrioritasByTicket[ticketNo] ?? 'Normal',
      periodMonth: _parseTicketMonth(tglRaw),
      logs: [
        ...?savedLogs,
        AdminLogEntry(
          status: statusRaw,
          teknisi: teknisiRaw.isEmpty || teknisiRaw == '-'
              ? 'Belum Ditugaskan'
              : teknisiRaw,
          catatan: logNote,
          waktu: tglRaw,
        ),
      ],
    );
  }

  /// Muat riwayat tiket khusus yang pernah dikerjakan akun login dari server
  /// agar tiket histori lama tetap tampil meski di luar halaman 1 daftar utama.
  Future<void> loadMyHistoryTickets() {
    if (_historyLoadFuture != null) return _historyLoadFuture!;
    if (!state.syncedFromApi) return Future<void>.value();
    final future = _runLoadMyHistoryTickets();
    _historyLoadFuture = future;
    return future.whenComplete(() {
      if (identical(_historyLoadFuture, future)) {
        _historyLoadFuture = null;
      }
    });
  }

  Future<void> _runLoadMyHistoryTickets() async {
    state = state.copyWith(isLoadingHistoryTab: true);
    try {
      final res = await _api.admin.complaints(
        tab: 'histori',
        page: 1,
        perPage: 50,
      );
      if (!ref.mounted) return;
      final byNo = <String, AdminTicket>{
        for (final t in state.tickets) t.ticketNo: t,
      };
      for (final item in res.items) {
        final parsed = _parseKomplainItem(
          item,
          logNote: 'Riwayat tugas pribadi disinkronkan dari server.',
        );
        if (parsed != null) {
          byNo[parsed.ticketNo] = parsed;
        }
      }
      state = state.copyWith(
        tickets: byNo.values.toList(),
        isLoadingHistoryTab: false,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoadingHistoryTab: false);
    }
  }

  /// Muat halaman komplain berikutnya (skala ratusan-ribuan tiket per bulan).
  Future<void> loadMoreTickets() async {
    if (state.isLoadingMoreTickets || !state.hasMoreKomplain) return;
    state = state.copyWith(isLoadingMoreTickets: true);
    try {
      final nextPage = state.komplainPage + 1;
      final listResult = await _api.admin.complaints(
        page: nextPage,
        perPage: 50,
      );
      if (!ref.mounted) return;
      final existingNos = state.tickets.map((t) => t.ticketNo).toSet();
      final appended = <AdminTicket>[];
      for (final item in listResult.items) {
        final parsed = _parseKomplainItem(
          item,
          logNote: 'Data komplain dimuat dari halaman $nextPage.',
        );
        if (parsed == null || existingNos.contains(parsed.ticketNo)) {
          continue;
        }
        existingNos.add(parsed.ticketNo);
        appended.add(parsed);
      }
      state = state.copyWith(
        tickets: [...state.tickets, ...appended],
        komplainPage: listResult.currentPage,
        komplainLastPage: listResult.lastPage,
        isLoadingMoreTickets: false,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoadingMoreTickets: false);
    }
  }

  /// Muat data Dashboard + List Permintaan + Options secara paralel via Riverpod DI.
  /// Mengembalikan `true` jika tersinkronisasi dari Live API, `false` jika offline/fallback.
  Future<bool> loadAdminData({
    bool showFeedback = true,
    bool force = false,
  }) async {
    if (_isLoadingAdminData && !showFeedback && !force) {
      return state.syncedFromApi;
    }
    if (!showFeedback &&
        !force &&
        state.syncedFromApi &&
        _lastSyncAt != null &&
        DateTime.now().difference(_lastSyncAt!) < const Duration(seconds: 10)) {
      return true;
    }

    _isLoadingAdminData = true;
    if (showFeedback) {
      state = state.copyWith(isRefreshing: true);
    }

    try {
      // Ringkasan, master dan tugas pribadi tidak boleh memblokir daftar utama.
      Future<T?> optional<T>(Future<T> request) async {
        try {
          return await request;
        } on ApiException {
          return null;
        }
      }

      final results = await Future.wait<dynamic>([
        optional(_api.admin.complaints(page: 1, perPage: 50)),
        optional(_api.getOptions(forceRefresh: showFeedback)),
        optional(_api.getAdminDashboardKomplain(
          bulan: _formatApiMonth(state.appliedMonth),
        )),
        optional(_api.getAdminPermintaanList()),
        optional(_api.admin.complaintCount()),
        optional(_api.admin.complaintCount(assigned: true)),
        optional(_api.admin.myTasks(processing: false)),
        optional(_api.admin.myTasks(processing: true)),
      ]);

      final listResult = results[0] as KomplainListResult?;
      final options = results[1] as FormOptions?;
      final remoteDash = results[2] as AdminDashboardKomplainData?;
      final rawPermintaans = results[3] as List<Map<String, dynamic>>?;
      if (listResult == null && rawPermintaans == null) {
        throw const ApiException(0, 'Daftar tiket tidak dapat dimuat.');
      }
      if (!ref.mounted) return false;

      final liveTickets = <AdminTicket>[];
      final byNumber = <String, KomplainItem>{};
      for (final item in [
        ...?listResult?.items,
        ...?results[6] as List<KomplainItem>?,
        ...?results[7] as List<KomplainItem>?,
      ]) {
        final key = _readRaw(item.raw, const ['ticket_no', 'no_tiket', 'ticketNo'], '');
        if (key.isEmpty) continue;
        byNumber[key] = KomplainItem(raw: {
          ...?byNumber[key]?.raw,
          for (final entry in item.raw.entries)
            if (entry.value != null) entry.key: entry.value,
        });
      }
      for (final item in byNumber.values) {
        final parsed = _parseKomplainItem(
          item,
          logNote: 'Data disinkronkan real-time dari database server.',
        );
        if (parsed != null) {
          liveTickets.add(parsed);
        }
      }

      if (listResult == null && state.syncedFromApi) {
        liveTickets.addAll(state.tickets.where((t) =>
            t.jenis == 'Komplain' && !byNumber.containsKey(t.ticketNo)));
      }
      if (rawPermintaans == null && state.syncedFromApi) {
        liveTickets.addAll(state.tickets.where((t) => t.jenis == 'Permintaan'));
      }
      if (rawPermintaans != null) {
        for (final raw in rawPermintaans) {
          final ticketNo = _readRaw(raw, const ['ticket_no', 'no_tiket'], '-');
          if (ticketNo == '-' || ticketNo.isEmpty) continue;

          final statusCode = raw['status_form'] ?? raw['status_id'];
          final label = raw['status_name'] ?? raw['status'];
          final statusRaw = _permintaanStatusNameFromId(
            statusCode, int.tryParse('$label') == null ? label : null,
          );
          final canonicalStatusId =
              _canonicalPermintaanStatusId(statusCode, statusRaw);
          final assignee = raw['assign_to'];
          final unitRaw =
              _readRaw(raw, const ['unit_kerja'], 'Unit Layanan RSAB');
          final pelaporRaw = cleanDisplayName(
            _readRaw(raw, const ['pic'], 'Pelapor RSAB'),
          );
          final judulRaw =
              _readRaw(raw, const ['permintaan'], 'Permintaan Layanan IT');
          final ketRaw = _readRaw(
            raw,
            const ['keterangan'],
            'Tidak ada keterangan tambahan.',
          );
          final tglRaw = _readRaw(raw, const ['created_at'], 'Hari ini');
          final permExpiresRaw = raw['expires_at']?.toString();
          final handledByIds = (raw['handled_by_user_ids'] as List? ?? [])
              .map((e) => int.tryParse(e.toString()))
              .whereType<int>()
              .where((id) => id > 0)
              .toList();

          liveTickets.add(
            AdminTicket(
              ticketNo: ticketNo,
              jenis: 'Permintaan',
              permintaanId: int.tryParse('${raw['permintaan_id'] ?? raw['id']}'),
              assignTo: assignee is String || assignee is num || assignee is List
                  ? assignee
                  : null,
              unitKerja: unitRaw,
              pelapor: pelaporRaw,
              noTelepon: _readRaw(raw, const ['no_telpon', 'no_telepon'], '-'),
              judul: judulRaw,
              keterangan: ketRaw,
              tanggal: tglRaw,
              status: statusRaw,
              statusId: canonicalStatusId,
              assignedTeknisiIds: handledByIds,
              teknisi: null,
              expiresAt: permExpiresRaw != null
                  ? DateTime.tryParse(permExpiresRaw)
                  : null,
              remainingSeconds:
                  (raw['remaining_seconds'] as num?)?.toInt() ?? 0,
              isExpired: raw['is_expired'] == true ||
                  statusRaw.toLowerCase().contains('hangus'),
              prioritas: 'Normal',
              periodMonth: _parseTicketMonth(tglRaw),
              logs: [
                AdminLogEntry(
                  status: statusRaw,
                  teknisi: 'Belum Ditugaskan',
                  catatan: 'Permintaan IT disinkronkan real-time dari database.',
                  waktu: tglRaw,
                ),
              ],
            ),
          );
        }
      }

      final combinedUnits = <String>{
        ...liveTickets.map((t) => t.unitKerja),
        ...?options?.units,
        ...?options?.ruangans,
      }..removeWhere((u) => u.trim().isEmpty || u == 'Semua Ruangan');
      final sortedUnits = combinedUnits.toList()..sort();

      final liveTechs = (remoteDash?.teknisiList ?? const <Map<String, dynamic>>[])
          .map((t) {
            final name = cleanDisplayName(t['name']?.toString() ?? '');
            final email = t['email']?.toString().trim() ?? '';
            return email.isNotEmpty ? '$name — $email' : name;
          })
          .where((e) => e.isNotEmpty)
          .toList();

      _lastSyncAt = DateTime.now();
      final currentUid = ref.read(authSessionProvider).userId;
      state = state.copyWith(
        tickets: liveTickets,
        taskNumbers: {
          for (final (index, tab) in const [(6, 'ditugaskan'), (7, 'proses')])
            if (results[index] != null)
              tab: {
                for (final item in results[index] as List<KomplainItem>)
                  _readRaw(item.raw, const ['ticket_no', 'no_tiket', 'ticketNo'], ''),
              },
        },
        serverCounts: {
          if (results[4] != null) 'open': results[4] as int,
          if (results[5] != null) 'ditugaskan': results[5] as int,
        },
        unitFilterOptions: ['Semua Unit', ...sortedUnits],
        remoteDashboard: remoteDash,
        clearDashboard: remoteDash == null,
        liveTeknisiList: liveTechs,
        currentUserId: currentUid,
        syncedFromApi: true,
        isRefreshing: false,
        lastSyncedAt: _lastSyncAt,
        komplainPage: listResult?.currentPage ?? state.komplainPage,
        komplainLastPage: listResult?.lastPage ?? state.komplainLastPage,
        isLoadingMoreTickets: false,
      );
      if (state.selectedKomplainTab == 'histori') {
        await loadMyHistoryTickets();
      }
      return true;
    } catch (_) {
      if (!ref.mounted) return false;
      var fallbackTickets = state.tickets;
      var fallbackUnits = state.unitFilterOptions;
      if (fallbackTickets.isEmpty && !state.syncedFromApi) {
        fallbackTickets = _buildSeedTickets();
        final units = fallbackTickets
            .map((t) => t.unitKerja.trim())
            .where((u) => u.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        fallbackUnits = ['Semua Unit', ...units];
      }
      state = state.copyWith(
        tickets: fallbackTickets,
        unitFilterOptions: fallbackUnits,
        isRefreshing: false,
        syncedFromApi: false,
      );
      return false;
    } finally {
      _isLoadingAdminData = false;
    }
  }

  Future<void> loadSectionData(
    AdminSection section, {
    bool silent = false,
  }) async {
    if (section == AdminSection.dashboardKomplain ||
        section == AdminSection.listPermintaan) {
      await loadAdminData(showFeedback: false, force: true);
    } else if (section == AdminSection.monitoringSmart) {
      if (!silent) {
        state = state.copyWith(isLoadingSectionData: true);
      }
      try {
        final data = await _api.getAdminMonitoringSmart();
        if (!ref.mounted) return;
        state = state.copyWith(
          remoteMonitoringSmart: data,
          isLoadingSectionData: false,
          lastSyncedAt: DateTime.now(),
        );
      } catch (_) {
        if (!ref.mounted) return;
        if (!silent) {
          state = state.copyWith(isLoadingSectionData: false);
        }
      }
    } else if (section == AdminSection.monitoringSerenic) {
      try {
        final list = await _api.getAdminSerenicUnsentEncounters();
        if (!ref.mounted) return;
        state = state.copyWith(remoteSerenicEncounters: list);
      } catch (_) {}
    } else if (section == AdminSection.masterUser) {
      try {
        final users = await _api.getAdminUsers();
        if (!ref.mounted) return;
        state = state.copyWith(remoteUsers: users);
      } catch (_) {}
    } else if (section == AdminSection.masterAplikasi) {
      try {
        final apps = await _api.getAdminAplikasi();
        if (!ref.mounted) return;
        state = state.copyWith(remoteAplikasi: apps);
      } catch (_) {}
    }
  }

  String? _lastSubmitSuccessMessage;
  String? get lastSubmitSuccessMessage => _lastSubmitSuccessMessage;

  Future<String?> submitTindakLanjut({
    required AdminTicket ticket,
    required TindakLanjutResult result,
    required String formattedNowTime,
  }) async {
    _lastSubmitSuccessMessage = null;
    final isPermintaan = ticket.jenis.trim().toLowerCase() == 'permintaan';

    if (state.syncedFromApi) {
      try {
        if (isPermintaan) {
          final res = await _api.updateAdminPermintaanStatus(
            permintaanId: ticket.permintaanId,
            assignTo: ticket.assignTo,
            sendEmail: ref.read(authSessionProvider).isAdmin,
            ticketNo: ticket.ticketNo,
            status: result.status,
            tanggalEstimasi: result.tanggalEstimasi,
            keterangan: result.catatan.isEmpty
                ? 'Status diperbarui ke ${result.status} oleh Admin IT.'
                : result.catatan,
            files: result.resultFiles,
          );
          final serverMsg = res['message']?.toString().trim() ?? '';
          if (serverMsg.isNotEmpty) {
            _lastSubmitSuccessMessage = serverMsg;
          }
        } else {
          await _api.submitAdminTindakLanjut(
            komplainId: ticket.komplainId,
            assignId: ticket.myAssignId,
            ticketNo: ticket.ticketNo,
            statusId: _resolveStatusId(result.status),
            teknisiIds: _resolveTeknisiIds(
              result.teknisiList.isNotEmpty
                  ? result.teknisiList
                  : (result.teknisi != null ? [result.teknisi!] : const []),
            ),
            catatan: result.catatan.isEmpty
                ? 'Status diperbarui ke ${result.status} oleh Admin IT.'
                : result.catatan,
          );
        }
      } on ApiException catch (e) {
        return 'Gagal menyimpan ke server: ${e.message}';
      } catch (_) {
        return 'Gagal menyimpan tindak lanjut ke server. Periksa koneksi.';
      }
    }

    if (!ref.mounted) return null;
    final newLog = AdminLogEntry(
      status: result.status,
      teknisi: result.teknisi ?? 'Belum Ditugaskan',
      catatan: result.catatan.isEmpty
          ? 'Status diperbarui ke ${result.status} oleh Admin IT.'
          : result.catatan,
      waktu: formattedNowTime,
    );

    _localPrioritasByTicket[ticket.ticketNo] = result.prioritas;
    _localLogsByTicket
        .putIfAbsent(ticket.ticketNo, () => [])
        .insert(0, newLog);

    // Update tiket berdasarkan ticketNo agar tetap akurat meski state.tickets
    // sempat diperbarui oleh background sync saat bottom sheet terbuka.
    final resolvedNextId = _resolveStatusId(result.status);
    final updatedTickets = state.tickets.map((item) {
      if (item.jenis != ticket.jenis || item.ticketNo != ticket.ticketNo) return item;
      item.status = result.status;
      item.statusId = resolvedNextId;
      item.displayStatus = null;
      if ([3, 4, 5, 6, 7].contains(resolvedNextId)) {
        item.canStartProcess = false;
        item.canFinishMyAssignment = false;
        if (resolvedNextId == 4) {
          item.myIsEnd = 1;
        }
      }
      item.teknisi = result.teknisi;
      item.prioritas = result.prioritas;
      item.logs.insert(0, newLog);
      return item;
    }).toList();

    state = state.copyWith(tickets: updatedTickets);

    if (state.syncedFromApi) {
      await loadAdminData(showFeedback: false, force: true);
    }
    return null;
  }

  /// Flow Web RSAB v4: Teknisi klik "Mulai Proses" pada tiket Ditugaskan (8)
  /// untuk memulai perhitungan KPI < 15 menit (`assign_komplains.proses_at`).
  Future<String?> startProcessTicket({
    required AdminTicket ticket,
  }) async {
    if (ticket.isExpired) {
      return 'Tiket sudah hangus (melewati 24 jam) dan tidak dapat diproses.';
    }
    try {
      await _api.submitAdminTindakLanjut(
        ticketNo: ticket.ticketNo,
        komplainId: ticket.komplainId,
        assignId: ticket.myAssignId,
        statusId: 2,
        catatan: 'Mulai proses',
      );
      if (!ref.mounted) return null;
      await loadAdminData(showFeedback: false, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal memulai proses tiket. Periksa koneksi jaringan.';
    }
  }

  Future<void> searchSerenicEncounters(String query) async {
    try {
      final list = await _api.getAdminSerenicUnsentEncounters(search: query);
      if (!ref.mounted) return;
      state = state.copyWith(remoteSerenicEncounters: list);
    } catch (_) {}
  }

  /// Fitur 2: Teknisi ter-assign mengklaim tiket selesai (-> Selesai / Menunggu Rating).
  Future<String?> completeTicket({
    required AdminTicket ticket,
    String? catatan,
  }) async {
    if (ticket.isExpired) {
      return 'Tiket sudah hangus (melewati 24 jam) dan tidak dapat diselesaikan.';
    }
    try {
      await _api.submitAdminTindakLanjut(
        komplainId: ticket.komplainId,
        assignId: ticket.myAssignId,
        statusId: 4,
        ticketNo: ticket.ticketNo,
        catatan: catatan,
      );
      if (!ref.mounted) return null;
      await loadAdminData(showFeedback: false, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menandai selesai. Periksa koneksi jaringan.';
    }
  }

  /// Fitur 3: Catatan teks wajib jika tiket belum terselesaikan (-> Pending).
  Future<String?> submitPendingNote({
    required AdminTicket ticket,
    required String catatan,
  }) async {
    if (ticket.isExpired) {
      return 'Tiket sudah hangus (melewati 24 jam) dan tidak dapat diubah.';
    }
    if (catatan.trim().length < 5) {
      return 'Catatan alasan/kendala minimal 5 karakter.';
    }
    try {
      await _api.submitAdminTindakLanjut(
        komplainId: ticket.komplainId,
        assignId: ticket.myAssignId,
        statusId: 3,
        ticketNo: ticket.ticketNo,
        catatan: catatan.trim(),
      );
      if (!ref.mounted) return null;
      await loadAdminData(showFeedback: false, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menyimpan catatan kendala. Periksa koneksi jaringan.';
    }
  }

  /// Teknisi bergabung menangani tiket komplain yang masih berjalan
  /// (`Ditugaskan` / `Proses` / `Pending`).
  Future<String?> joinTicket({required AdminTicket ticket}) async {
    if (!state.syncedFromApi) {
      final session = ref.read(authSessionProvider);
      final me = session.displayName.trim().isNotEmpty
          ? session.displayName.trim()
          : 'Teknisi IT';
      final existing = ticket.assignedTeknisiNames;
      if (!existing.contains(me)) {
        ticket.teknisi = [...existing, me].join(', ');
      }
      if (session.userId > 0 && !ticket.assignedTeknisiIds.contains(session.userId)) {
        ticket.assignedTeknisiIds = [...ticket.assignedTeknisiIds, session.userId];
      }
      ticket.canJoin = false;
      ticket.myAssignId = -1;
      state = state.copyWith(tickets: List<AdminTicket>.from(state.tickets));
      return null;
    }
    try {
      await _api.joinKomplain(ticket.ticketNo);
      if (!ref.mounted) return null;
      await loadAdminData(showFeedback: false, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal bergabung menangani tiket. Periksa koneksi jaringan.';
    }
  }

  Future<Map<String, dynamic>> cancelSmartQuery(String mode) async {
    final res = await _api.cancelAdminMonitoringSmartQuery(mode: mode);
    await loadSectionData(AdminSection.monitoringSmart);
    return res;
  }

  Future<void> sendSerenicAction(String action) async {
    await _api.sendAdminSerenicAction(action);
    await loadSectionData(AdminSection.monitoringSerenic);
  }

  Future<TicketDetail?> fetchTicketDetail(AdminTicket ticket) async {
    try {
      if (ticket.jenis == 'Permintaan') {
        return await _api.getAdminPermintaanDetail(ticket.permintaanId);
      }
      return await _api.admin.complaintDetail(ticket.komplainId);
    } catch (_) {
      return null;
    }
  }

  int _resolveStatusId(String statusName) {
    final normalized = statusName.trim().toLowerCase();
    for (final st in state.remoteDashboard?.statuses ?? const []) {
      final name = st['name']?.toString().trim().toLowerCase() ?? '';
      final id = (st['id'] as num?)?.toInt();
      if (id != null && name == normalized) return id;
    }
    return switch (normalized) {
      'dibuat' => 1,
      'proses' || 'menunggu ulasan' => 2,
      'pending' => 3,
      'selesai' || 'menunggu rating' => 4,
      'batal' => 5,
      'selesai tl' || 'selesai by user' => 7,
      'ditugaskan' || 'penugasan' => 8,
      _ => 2,
    };
  }

  List<int>? _resolveTeknisiIds(List<String> teknisiLabels) {
    final expanded = <String>[];
    for (final raw in teknisiLabels) {
      for (final part in raw.split(',')) {
        final clean = part.split(' — ').first.trim().toLowerCase();
        if (clean.isNotEmpty && !expanded.contains(clean)) {
          expanded.add(clean);
        }
      }
    }
    if (expanded.isEmpty) return null;

    final resolved = <int>[];
    for (final cleanName in expanded) {
      int? matchedId;

      // 1. Cocokkan dari daftar teknisi pada remoteDashboard
      for (final tech in state.remoteDashboard?.teknisiList ?? const []) {
        final name = tech['name']?.toString().trim().toLowerCase() ?? '';
        final id = (tech['id'] as num?)?.toInt();
        if (id != null && id > 0 && name == cleanName) {
          matchedId = id;
          break;
        }
      }

      // 2. Fallback: cocokkan dari remoteUsers (Master User)
      if (matchedId == null) {
        for (final u in state.remoteUsers) {
          final name = u['name']?.toString().trim().toLowerCase() ?? '';
          final id = (u['id'] as num?)?.toInt();
          if (id != null && id > 0 && name == cleanName) {
            matchedId = id;
            break;
          }
        }
      }

      // 3. Fallback partial match jika nama memiliki gelar/tambahan
      if (matchedId == null) {
        for (final tech in state.remoteDashboard?.teknisiList ?? const []) {
          final name = tech['name']?.toString().trim().toLowerCase() ?? '';
          final id = (tech['id'] as num?)?.toInt();
          if (id != null &&
              id > 0 &&
              (name.contains(cleanName) || cleanName.contains(name))) {
            matchedId = id;
            break;
          }
        }
      }

      if (matchedId != null && !resolved.contains(matchedId)) {
        resolved.add(matchedId);
      }
    }

    return resolved.isEmpty ? null : resolved;
  }

  String _statusNameFromId(dynamic statusId, dynamic rawStatus) {
    final text = rawStatus?.toString().trim() ?? '';
    if (text.isNotEmpty && text != 'null') return text;
    final id = int.tryParse(statusId?.toString() ?? '');
    return switch (id) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 => 'Pending',
      4 => 'Selesai',
      5 => 'Batal',
      6 => 'Hangus/Expired',
      7 => 'Selesai By User',
      8 => 'Ditugaskan',
      _ => 'Dibuat',
    };
  }

  String _permintaanStatusNameFromId(dynamic statusId, dynamic rawStatus) {
    final text = rawStatus?.toString().trim() ?? '';
    if (text.isNotEmpty && text != 'null') return text;
    final id = int.tryParse(statusId?.toString() ?? '');
    return switch (id) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 || 7 => 'Selesai',
      4 => 'Ditolak',
      5 => 'Batal',
      6 => 'Hangus/Expired',
      _ => 'Dibuat',
    };
  }

  /// Petakan status_id Permintaan Web RSAB (1=Dibuat, 2=Proses, 3=Selesai,
  /// 4=Ditolak, 5=Batal, 6=Hangus, 7=Selesai TL) ke ID kanonis AdminTicket
  /// agar tidak tertukar dengan Komplain (dimana 3=Pending dan 4=Selesai).
  int _canonicalPermintaanStatusId(dynamic rawStatusId, String statusName) {
    final id = int.tryParse(rawStatusId?.toString() ?? '');
    if (id != null) {
      return switch (id) {
        1 => 1,
        2 => 2,
        3 || 7 => 4,
        4 || 5 => 5,
        6 => 6,
        _ => 1,
      };
    }
    final lower = statusName.trim().toLowerCase();
    return switch (lower) {
      'dibuat' || 'baru' => 1,
      'proses' || 'diproses' => 2,
      'selesai' || 'selesai tl' => 4,
      'ditolak' || 'batal' => 5,
      'hangus' || 'hangus/expired' => 6,
      _ => 1,
    };
  }

  DateTime _parseTicketMonth(String rawDate) {
    final trimmed = rawDate.trim();
    final dmy = RegExp(r'^(\d{2})-(\d{2})-(\d{4})').firstMatch(trimmed);
    if (dmy != null) {
      final month = int.tryParse(dmy.group(2)!) ?? state.appliedMonth.month;
      final year = int.tryParse(dmy.group(3)!) ?? state.appliedMonth.year;
      return DateTime(year, month);
    }
    final ymd = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
    if (ymd != null) {
      final year = int.tryParse(ymd.group(1)!) ?? state.appliedMonth.year;
      final month = int.tryParse(ymd.group(2)!) ?? state.appliedMonth.month;
      return DateTime(year, month);
    }
    return DateTime(DateTime.now().year, DateTime.now().month);
  }

  String _readRaw(
    Map<String, dynamic> raw,
    List<String> keys,
    String fallback,
  ) {
    for (final key in keys) {
      final val = raw[key];
      if (val is Map) {
        final nested = val['name'] ?? val['nama'] ?? val['label'];
        if (nested != null && nested.toString().trim().isNotEmpty) {
          return nested.toString().trim();
        }
      } else if (val is List) {
        final names = val
            .map((e) => e is Map ? (e['name'] ?? e['nama'] ?? '') : e)
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
        if (names.isNotEmpty) return names.join(', ');
      } else if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return fallback;
  }

  List<AdminTicket> _buildSeedTickets() {
    const techs = AdminDashboardState.fallbackTeknisi;
    return [
      AdminTicket(
        ticketNo: 'REQ-2026-0104',
        jenis: 'Permintaan',
        unitKerja: 'Instalasi Farmasi',
        pelapor: 'Apt. Nadia Kusuma',
        noTelepon: '081234567890',
        judul: 'Pengembangan Modul E-Resep Farmasi',
        keterangan:
            'Penambahan validasi dosis otomatis dan cetak etiket obat rawat jalan.',
        tanggal: '20 Nov 2026',
        status: 'Dibuat',
        prioritas: 'Tinggi',
        logs: [
          const AdminLogEntry(
            status: 'Dibuat',
            teknisi: 'Belum Ditugaskan',
            catatan: 'Tiket permintaan layanan baru diterima sistem.',
            waktu: '20 Nov 2026 • 08:45',
          ),
        ],
      ),
      AdminTicket(
        ticketNo: 'KMP-2026-0219',
        jenis: 'Komplain',
        unitKerja: 'Instalasi Gawat Darurat',
        pelapor: 'Ns. Raka Pratama',
        noTelepon: '081398765432',
        judul: 'Printer Thermal IGD Tidak Merespon',
        keterangan:
            'Antrean cetak gelang pasien macet di loket triase IGD sejak pagi.',
        tanggal: '20 Nov 2026',
        status: 'Proses',
        statusId: 2,
        teknisi: techs[0],
        prioritas: 'Urgent',
        logs: [
          const AdminLogEntry(
            status: 'Dibuat',
            teknisi: 'Helpdesk IT',
            catatan: 'Laporan kerusakan perangkat diterima.',
            waktu: '20 Nov 2026 • 09:05',
          ),
          AdminLogEntry(
            status: 'Proses',
            teknisi: techs[0],
            catatan: 'Teknisi menuju IGD untuk pengecekan kabel USB & spooler.',
            waktu: '20 Nov 2026 • 09:15',
          ),
        ],
      ),
      AdminTicket(
        ticketNo: 'REQ-2026-0102',
        jenis: 'Permintaan',
        unitKerja: 'Instalasi Rekam Medik',
        pelapor: 'Sari Wulandari',
        noTelepon: '082112233445',
        judul: 'Permintaan Data Kunjungan Pasien Rawat Jalan',
        keterangan:
            'Ekspor rekap kunjungan per poliklinik periode Oktober 2026 untuk laporan mutu.',
        tanggal: '19 Nov 2026',
        status: 'Pending',
        statusId: 3,
        teknisi: techs[4],
        prioritas: 'Normal',
        logs: [
          const AdminLogEntry(
            status: 'Dibuat',
            teknisi: 'Belum Ditugaskan',
            catatan: 'Permintaan data masuk antrean verifikasi.',
            waktu: '19 Nov 2026 • 14:10',
          ),
          AdminLogEntry(
            status: 'Pending',
            teknisi: techs[4],
            catatan: 'Menunggu persetujuan kepala instalasi untuk ekspor data.',
            waktu: '19 Nov 2026 • 15:30',
          ),
        ],
      ),
      AdminTicket(
        ticketNo: 'KMP-2026-0215',
        jenis: 'Komplain',
        unitKerja: 'Ruang Teratai',
        pelapor: 'dr. Fania Rahma',
        noTelepon: '085786472830',
        judul: 'Koneksi Jaringan WiFi Ruang Teratai Terputus',
        keterangan:
            'Akses SIMRS di nurse station terputus intermiten saat jam visite.',
        tanggal: '19 Nov 2026',
        status: 'Selesai',
        statusId: 4,
        teknisi: techs[1],
        prioritas: 'Tinggi',
        rating: 5.0,
        processMinutes: 10,
        resolveMinutes: 25,
        logs: [
          AdminLogEntry(
            status: 'Proses',
            teknisi: techs[1],
            catatan: 'Restart PoE switch lantai 3 dan pembaruan channel AP.',
            waktu: '19 Nov 2026 • 10:20',
          ),
          AdminLogEntry(
            status: 'Selesai',
            teknisi: techs[1],
            catatan:
                'Koneksi stabil kembali dan sudah dikonfirmasi perawat jaga.',
            waktu: '19 Nov 2026 • 11:05',
          ),
        ],
      ),
    ];
  }
}

final adminDashboardControllerProvider =
    NotifierProvider.autoDispose<AdminDashboardController, AdminDashboardState>(
  AdminDashboardController.new,
);
