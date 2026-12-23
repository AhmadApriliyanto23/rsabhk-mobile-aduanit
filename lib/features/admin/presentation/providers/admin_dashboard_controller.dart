import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/ui/components/ticket_status_badge.dart';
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
    this.selectedJenisFilter = 'Semua',
    this.selectedKomplainTab = 'open',
    this.searchQuery = '',
    this.currentUserId = 0,
    this.currentUserName = '',
    this.isAdminOnly = false,
    bool adminQueue = false,
    Map<String, Set<String>> taskNumbers = const {},
    this.isRefreshing = false,
    this.isLoadingSectionData = false,
    this.isLoadingHistoryTab = false,
    this.syncedFromApi = false,
    this.remoteDashboard,
    this.liveTeknisiList = const [],
    this.remoteTeknisiMaster = const [],
    this.remoteMonitoringSmart,
    this.remoteUsers = const [],
    this.remoteAplikasi = const [],
    this.remoteSerenicEncounters = const [],
    this.remoteSerenicLogs = const [],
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
  final String selectedJenisFilter;
  final String selectedKomplainTab;
  final String searchQuery;
  final int currentUserId;
  final String currentUserName;
  final bool isAdminOnly;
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
  final List<Map<String, dynamic>> remoteTeknisiMaster;
  final Map<String, dynamic>? remoteMonitoringSmart;
  final List<Map<String, dynamic>> remoteUsers;
  final List<Map<String, dynamic>> remoteAplikasi;
  final List<Map<String, dynamic>> remoteSerenicEncounters;
  final List<Map<String, dynamic>> remoteSerenicLogs;
  final DateTime? lastSyncedAt;
  final int komplainPage;
  final int komplainLastPage;
  final bool isLoadingMoreTickets;

  bool get hasMoreKomplain => komplainPage < komplainLastPage;

  List<String> get daftarTeknisi => liveTeknisiList;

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
        final st = t.effectiveStatus.toLowerCase();
        return !t.isExpired &&
            st != 'selesai' &&
            st != 'menunggu rating' &&
            st != 'selesai tl' &&
            st != 'selesai by user' &&
            st != 'selesai oleh user' &&
            st != 'batal' &&
            st != 'dibatalkan' &&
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
      ? (remoteDashboard!.dibuat > 0
              ? remoteDashboard!.dibuat
              : _countKomplain(
                  (s) => s == 'dibuat' || s == 'baru' || s == 'open',
                )) +
          _countPermintaan((s) => s == 'dibuat' || s == 'baru' || s == 'open')
      : _countKomplain((s) => s == 'dibuat' || s == 'baru' || s == 'open') +
          _countPermintaan((s) => s == 'dibuat' || s == 'baru' || s == 'open');

  int get ditugaskanCount => (syncedFromApi && remoteDashboard != null)
      ? (remoteDashboard!.ditugaskan > 0
          ? remoteDashboard!.ditugaskan
          : _countKomplain((s) => s == 'ditugaskan'))
      : _countKomplain((s) => s == 'ditugaskan');

  int get prosesCount => (syncedFromApi && remoteDashboard != null)
      ? (remoteDashboard!.proses > 0
              ? remoteDashboard!.proses
              : _countKomplain((s) => s == 'proses' || s == 'diproses')) +
          _countPermintaan((s) => s == 'proses' || s == 'diproses')
      : _countKomplain((s) => s == 'proses' || s == 'diproses') +
          _countPermintaan((s) => s == 'proses' || s == 'diproses');

  int get pendingCount => (syncedFromApi && remoteDashboard != null)
      ? (remoteDashboard!.pending > 0
              ? remoteDashboard!.pending
              : _countKomplain((s) => s == 'pending' || s == 'menunggu')) +
          _countPermintaan((s) => s == 'pending' || s == 'menunggu')
      : _countKomplain((s) => s == 'pending' || s == 'menunggu') +
          _countPermintaan((s) => s == 'pending' || s == 'menunggu');

  int get menungguUlasanCount {
    final local = _komplainInAppliedMonth.where((t) => t.isAwaitingRating).length;
    if (_komplainInAppliedMonth.isNotEmpty) return local;
    if (syncedFromApi && remoteDashboard != null) {
      return remoteDashboard!.menungguUlasan;
    }
    return local;
  }

  int get selesaiCount {
    final localKomplainDone = _komplainInAppliedMonth.where((t) {
      if (t.isAwaitingRating) return false;
      if (t.statusId == 7) return true;
      if (t.statusId == 4 && t.isRated) return true;
      final st = t.effectiveStatus.toLowerCase();
      return st == 'selesai' ||
          st == 'selesai by user' ||
          st == 'selesai oleh user' ||
          st == 'sudah dinilai';
    }).length;
    final localPermintaanDone =
        _countPermintaan((s) => s == 'selesai');
    if (_komplainInAppliedMonth.isNotEmpty || _permintaanInAppliedMonth.isNotEmpty) {
      return localKomplainDone + localPermintaanDone;
    }
    if (syncedFromApi && remoteDashboard != null) {
      return remoteDashboard!.selesai + localPermintaanDone;
    }
    return localKomplainDone + localPermintaanDone;
  }

  int get totalPeriodeCount => (syncedFromApi && remoteDashboard != null)
      ? (remoteDashboard!.total > 0
              ? remoteDashboard!.total
              : _komplainInAppliedMonth.length) +
          _permintaanInAppliedMonth.length
      : _komplainInAppliedMonth.length + _permintaanInAppliedMonth.length;

  List<TechnicianPerfRow> get technicianPerfRows {
    if (syncedFromApi && remoteDashboard != null) {
      final rows = remoteDashboard!.teknisiPerforma.map((row) {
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
      rows.sort(_compareTechnicianRank);
      return rows;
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

    rows.sort(_compareTechnicianRank);
    return rows;
  }

  static int _compareTechnicianRank(TechnicianPerfRow a, TechnicianPerfRow b) {
    final aHasRating = a.ratingRataRata != null && a.jumlahUlasan > 0;
    final bHasRating = b.ratingRataRata != null && b.jumlahUlasan > 0;
    if (aHasRating != bHasRating) return aHasRating ? -1 : 1;
    if (aHasRating && bHasRating) {
      final ratingCmp = b.ratingRataRata!.compareTo(a.ratingRataRata!);
      if (ratingCmp != 0) return ratingCmp;
      final reviewCmp = b.jumlahUlasan.compareTo(a.jumlahUlasan);
      if (reviewCmp != 0) return reviewCmp;
    }
    final doneCmp = b.totalSelesai.compareTo(a.totalSelesai);
    if (doneCmp != 0) return doneCmp;
    return a.namaTeknisi.toLowerCase().compareTo(b.namaTeknisi.toLowerCase());
  }

  bool _matchesTab(AdminTicket ticket, String tab) {
    final st = ticket.status.toLowerCase();
    if (tab == 'histori') {
      // Tab Histori khusus tiket selesai / menunggu rating / batal / ditolak / hangus
      // lintas teknisi dan unit; tab Semua menampilkan seluruh tiket aktif + histori.
      return ticket.isHistoryStatus;
    }
    switch (tab) {
      case 'open':
        return !ticket.isExpired &&
            (ticket.statusId == 1 ||
                st == 'dibuat' ||
                st == 'baru' ||
                st == 'open');
      case 'ditugaskan':
        return !ticket.isExpired &&
            (ticket.statusId == 8 ||
                st == 'ditugaskan' ||
                ticket.canStartProcess);
      case 'proses':
        return !ticket.isExpired &&
            (ticket.statusId == 2 ||
                (ticket.jenis == 'Komplain' && ticket.statusId == 3) ||
                st == 'proses' ||
                st == 'diproses' ||
                st == 'pending' ||
                ticket.canFinishMyAssignment);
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
    if (selectedJenisFilter != 'Semua' &&
        ticket.jenis.trim().toLowerCase() !=
            selectedJenisFilter.trim().toLowerCase()) {
      return false;
    }
    if (selectedKategoriFilter != 'Semua Kategori' &&
        ticket.kategori.trim().toLowerCase() !=
            selectedKategoriFilter.trim().toLowerCase()) {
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

  bool _matchesStatusFilter(AdminTicket ticket, String filter) {
    if (filter == 'Semua Status') return true;
    final target = filter.trim().toLowerCase();
    final eff = ticket.effectiveStatus.trim().toLowerCase();
    final raw = ticket.status.trim().toLowerCase();
    if (eff == target || raw == target) return true;
    return switch (target) {
      'dibuat' || 'open' =>
        ticket.statusId == 1 || eff == 'dibuat' || eff == 'open' || eff == 'baru',
      'ditugaskan' || 'penugasan' =>
        ticket.statusId == 8 || eff == 'ditugaskan' || eff == 'penugasan',
      'proses' || 'diproses' =>
        ticket.statusId == 2 || eff == 'proses' || eff == 'diproses',
      'pending' =>
        (ticket.jenis == 'Komplain' && ticket.statusId == 3) || eff == 'pending',
      'menunggu rating' || 'menunggu ulasan' =>
        ticket.isAwaitingRating ||
            eff == 'menunggu rating' ||
            eff == 'menunggu ulasan',
      'selesai' =>
        (ticket.jenis == 'Komplain' && ticket.statusId == 4 && ticket.isRated) ||
            (ticket.jenis == 'Permintaan' && eff == 'selesai'),
      'selesai by user' || 'selesai oleh user' =>
        ticket.statusId == 7 ||
            eff == 'selesai by user' ||
            eff == 'selesai oleh user',
      'ditolak' => eff == 'ditolak' || raw == 'ditolak',
      'batal' || 'dibatalkan' =>
        ticket.statusId == 5 || eff == 'batal' || eff == 'dibatalkan',
      _ => eff == target || raw == target,
    };
  }

  int _tabCount(String tab) => tickets.where((t) {
        if (!_matchesTab(t, tab)) return false;
        if (selectedStatusFilter != 'Semua Status' &&
            (tab == 'histori' || tab == 'semua') &&
            !_matchesStatusFilter(t, selectedStatusFilter)) {
          return false;
        }
        return _matchesCommonFilters(t);
      }).length;

  int get openTabCount => _tabCount('open');

  int get ditugaskanTabCount => _tabCount('ditugaskan');

  int get prosesTabCount => _tabCount('proses');

  int get myHistoryTabCount => _tabCount('histori');

  int get allTabCount => _tabCount('semua');

  List<AdminTicket> get filteredTickets {
    return tickets.where((ticket) {
      if (!_matchesTab(ticket, selectedKomplainTab)) return false;
      if (!_matchesStatusFilter(ticket, selectedStatusFilter)) {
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
    String? selectedJenisFilter,
    String? selectedKomplainTab,
    String? searchQuery,
    int? currentUserId,
    String? currentUserName,
    bool? isAdminOnly,
    bool? adminQueue,
    Map<String, Set<String>>? taskNumbers,
    bool clearDashboard = false,
    bool? isRefreshing,
    bool? isLoadingSectionData,
    bool? isLoadingHistoryTab,
    bool? syncedFromApi,
    AdminDashboardKomplainData? remoteDashboard,
    List<String>? liveTeknisiList,
    List<Map<String, dynamic>>? remoteTeknisiMaster,
    Map<String, dynamic>? remoteMonitoringSmart,
    List<Map<String, dynamic>>? remoteUsers,
    List<Map<String, dynamic>>? remoteAplikasi,
    List<Map<String, dynamic>>? remoteSerenicEncounters,
    List<Map<String, dynamic>>? remoteSerenicLogs,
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
      selectedJenisFilter: selectedJenisFilter ?? this.selectedJenisFilter,
      selectedKomplainTab: selectedKomplainTab ?? this.selectedKomplainTab,
      searchQuery: searchQuery ?? this.searchQuery,
      currentUserId: currentUserId ?? this.currentUserId,
      currentUserName: currentUserName ?? this.currentUserName,
      isAdminOnly: isAdminOnly ?? this.isAdminOnly,
      adminQueue: adminQueue ?? this.adminQueue,
      taskNumbers: taskNumbers ?? this.taskNumbers,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingSectionData: isLoadingSectionData ?? this.isLoadingSectionData,
      isLoadingHistoryTab: isLoadingHistoryTab ?? this.isLoadingHistoryTab,
      syncedFromApi: syncedFromApi ?? this.syncedFromApi,
      remoteDashboard: clearDashboard ? null : remoteDashboard ?? this.remoteDashboard,
      liveTeknisiList: liveTeknisiList ?? this.liveTeknisiList,
      remoteTeknisiMaster: remoteTeknisiMaster ?? this.remoteTeknisiMaster,
      remoteMonitoringSmart:
          remoteMonitoringSmart ?? this.remoteMonitoringSmart,
      remoteUsers: remoteUsers ?? this.remoteUsers,
      remoteAplikasi: remoteAplikasi ?? this.remoteAplikasi,
      remoteSerenicEncounters:
          remoteSerenicEncounters ?? this.remoteSerenicEncounters,
      remoteSerenicLogs: remoteSerenicLogs ?? this.remoteSerenicLogs,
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
      currentUserName: session.displayName,
      isAdminOnly: session.isAdminOnly,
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

  void setJenisFilter(String jenis) {
    if (state.selectedJenisFilter == jenis) return;
    state = state.copyWith(
      selectedJenisFilter: jenis,
      selectedKategoriFilter: 'Semua Kategori',
    );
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
      selectedJenisFilter: 'Semua',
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

    final parsedStatusId = int.tryParse('${raw['status_id']}') ?? 1;
    final parsedRating = double.tryParse('${raw['rating'] ?? ''}');
    final parsedUlasanAt = raw['ulasan_at']?.toString().trim();
    final isRated = (parsedRating != null && parsedRating > 0) ||
        (parsedUlasanAt != null && parsedUlasanAt.isNotEmpty) ||
        ratingTeknisi.any((r) =>
            (num.tryParse('${r['rating'] ?? ''}') ?? 0) > 0 ||
            (r['ulasan_at']?.toString().trim().isNotEmpty ?? false));
    final computedDisplayStatus = parsedStatusId == 4
        ? (isRated ? 'Selesai' : 'Menunggu Rating')
        : (parsedStatusId == 7
            ? 'Selesai oleh User'
            : raw['display_status']?.toString());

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
      statusId: parsedStatusId,
      displayStatus: computedDisplayStatus,
      kategori: _readRaw(
        raw,
        const ['kategori', 'permintaan_komplain', 'permintaan'],
        '',
      ),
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
      rating: parsedRating,
      ulasanAt: parsedUlasanAt,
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
        DateTime.now().difference(_lastSyncAt!) < const Duration(seconds: 20)) {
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

      final isAdminOnlySession = ref.read(authSessionProvider).isAdminOnly;
      final results = await Future.wait<dynamic>([
        optional(_api.admin.complaints(page: 1, perPage: 50)),
        optional(_api.getOptions(forceRefresh: showFeedback)),
        optional(_api.getAdminDashboardKomplain(
          bulan: _formatApiMonth(state.appliedMonth),
        )),
        optional(_api.getAdminPermintaanList()),
        optional(_api.admin.complaintCount()),
        optional(_api.admin.complaintCount(assigned: true)),
        isAdminOnlySession
            ? Future<List<KomplainItem>?>.value(null)
            : optional(_api.admin.myTasks(processing: false)),
        isAdminOnlySession
            ? Future<List<KomplainItem>?>.value(null)
            : optional(_api.admin.myTasks(processing: true)),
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
          final label = extractStatusLabel(
            raw['status_name'] ?? raw['status'],
          );
          final statusRaw = _permintaanStatusNameFromId(
            statusCode,
            label.isNotEmpty && int.tryParse(label) == null ? label : null,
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
              kategori: judulRaw,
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

      final directTechs = (options?.teknisi.isNotEmpty ?? false)
          ? options!.teknisi
          : await optional(_api.getMasterTeknisi());
      final masterTechMap = <int, Map<String, dynamic>>{};
      for (final source in [
        ...?directTechs,
        ...?options?.teknisi,
        ...?remoteDash?.teknisiList,
      ]) {
        final id = int.tryParse('${source['id'] ?? source['user_id']}') ?? 0;
        if (id > 0) {
          masterTechMap[id] = {
            ...source,
            'id': id,
            'name': (source['name'] ?? source['nama'] ?? '').toString(),
          };
        }
      }
      final masterTechs = masterTechMap.values.toList();
      final liveTechs = masterTechs
          .map((t) {
            final name = cleanDisplayName(t['name']?.toString() ?? '');
            final email = t['email']?.toString().trim() ?? '';
            return email.isNotEmpty ? '$name — $email' : name;
          })
          .where((e) => e.isNotEmpty)
          .toList();

      _lastSyncAt = DateTime.now();
      final session = ref.read(authSessionProvider);
      final currentUid = session.userId;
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
        remoteTeknisiMaster: masterTechs,
        currentUserId: currentUid,
        currentUserName: session.displayName,
        isAdminOnly: session.isAdminOnly,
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
      state = state.copyWith(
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
        final results = await Future.wait<List<Map<String, dynamic>>>([
          _api
              .getAdminSerenicUnsentEncounters()
              .catchError((_) => <Map<String, dynamic>>[]),
          _api
              .getAdminSerenicLogs()
              .catchError((_) => <Map<String, dynamic>>[]),
        ]);
        if (!ref.mounted) return;
        state = state.copyWith(
          remoteSerenicEncounters: results[0],
          remoteSerenicLogs: results[1],
        );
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

  /// Pastikan daftar teknisi dari `GET /master/teknisi` selalu terisi sebelum
  /// membuka bottom sheet Penugasan / Tindak Lanjut.
  Future<List<String>> ensureTeknisiLoaded({bool force = false}) async {
    if (!force && state.liveTeknisiList.isNotEmpty) {
      return state.liveTeknisiList;
    }
    try {
      final rows = await _api.getMasterTeknisi();
      if (!ref.mounted) return state.liveTeknisiList;
      final masterTechMap = <int, Map<String, dynamic>>{};
      for (final source in [...rows, ...state.remoteTeknisiMaster]) {
        final id = int.tryParse('${source['id'] ?? source['user_id']}') ?? 0;
        if (id > 0) {
          masterTechMap[id] = {
            ...source,
            'id': id,
            'name': (source['name'] ?? source['nama'] ?? '').toString(),
          };
        }
      }
      final masterTechs = masterTechMap.values.toList();
      final liveTechs = masterTechs
          .map((t) {
            final name = cleanDisplayName(t['name']?.toString() ?? '');
            final email = t['email']?.toString().trim() ?? '';
            return email.isNotEmpty ? '$name — $email' : name;
          })
          .where((e) => e.isNotEmpty)
          .toList();
      state = state.copyWith(
        liveTeknisiList: liveTechs,
        remoteTeknisiMaster: masterTechs,
      );
      return liveTechs;
    } catch (_) {
      return state.liveTeknisiList;
    }
  }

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
          final session = ref.read(authSessionProvider);
          final res = await _api.updateAdminPermintaanStatus(
            permintaanId: ticket.permintaanId,
            assignTo: ticket.assignTo,
            sendEmail: session.isAdmin || session.isTechnician,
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
          final targetStatusId = _resolveStatusId(result.status);
          final resolvedTeknisiIds = _resolveTeknisiIds(
            result.teknisiList.isNotEmpty
                ? result.teknisiList
                : (result.teknisi != null ? [result.teknisi!] : const []),
          );
          final noteText = result.catatan.isEmpty
              ? 'Status diperbarui ke ${result.status} oleh Admin IT.'
              : result.catatan;
          final currentUid = ref.read(authSessionProvider).userId;
          final needsInitialAssign = ticket.statusId == 1 && targetStatusId != 8;
          final effectiveAssignIds = <int>{
            ...?resolvedTeknisiIds,
            if (needsInitialAssign && currentUid > 0) currentUid,
          }.toList();

          if (needsInitialAssign && effectiveAssignIds.isNotEmpty) {
            await _api.submitAdminTindakLanjut(
              komplainId: ticket.komplainId,
              assignId: ticket.myAssignId,
              ticketNo: ticket.ticketNo,
              statusId: 8,
              teknisiIds: effectiveAssignIds,
              catatan: 'Penugasan otomatis sebelum pindah ke ${result.status}.',
            );
          }

          await _api.submitAdminTindakLanjut(
            komplainId: ticket.komplainId,
            assignId: ticket.myAssignId,
            ticketNo: ticket.ticketNo,
            statusId: targetStatusId,
            teknisiIds: targetStatusId == 8 && effectiveAssignIds.isEmpty && currentUid > 0
                ? [currentUid]
                : (resolvedTeknisiIds ?? (targetStatusId == 8 ? effectiveAssignIds : null)),
            catatan: noteText,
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
      final uid = ref.read(authSessionProvider).userId;
      if (ticket.statusId == 2 || ticket.statusId == 3) {
        return 'Tiket sudah berstatus ${ticket.effectiveStatus}. Server saat ini hanya mengizinkan gabung teknisi pada tiket berstatus Ditugaskan (sebelum mulai diproses).';
      }
      final existingIds = <int>{
        ...ticket.assignedTeknisiIds.where((id) => id > 0),
        for (final rec in ticket.assignRecords)
          if ((int.tryParse('${rec['user_id'] ?? rec['id']}') ?? 0) > 0)
            int.parse('${rec['user_id'] ?? rec['id']}'),
      }.toList();
      await _api.joinKomplain(
        ticket.ticketNo,
        komplainId: ticket.komplainId,
        userId: uid > 0 ? uid : null,
        currentStatusId: ticket.statusId,
        existingAssignIds: existingIds,
      );
      if (!ref.mounted) return null;
      await loadAdminData(showFeedback: false, force: true);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal bergabung menangani tiket. Periksa koneksi jaringan.';
    }
  }

  Future<Map<String, dynamic>> cancelSmartQuery(
    String mode, {
    int? pid,
  }) async {
    final res = await _api.cancelAdminMonitoringSmartQuery(
      mode: mode,
      pid: pid,
    );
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
      final name = (st['status'] ?? st['name'] ?? '').toString().trim().toLowerCase();
      final id = (st['id'] as num?)?.toInt();
      if (id != null && name == normalized) return id;
    }
    return switch (normalized) {
      'dibuat' => 1,
      'proses' => 2,
      'pending' => 3,
      'selesai' || 'menunggu rating' || 'menunggu ulasan' => 4,
      'batal' || 'dibatalkan' => 5,
      'selesai tl' || 'selesai by user' || 'selesai oleh user' => 7,
      'ditugaskan' || 'penugasan' => 8,
      _ => 2,
    };
  }

  List<int>? _resolveTeknisiIds(List<String> teknisiLabels) {
    final expanded = <({String name, String email})>[];
    for (final raw in teknisiLabels) {
      for (final part in raw.split(',')) {
        final pieces = part.split(' — ');
        final clean = cleanDisplayName(pieces.first).trim().toLowerCase();
        final email =
            pieces.length > 1 ? pieces.sublist(1).join(' — ').trim().toLowerCase() : '';
        if (clean.isNotEmpty && !expanded.any((e) => e.name == clean && e.email == email)) {
          expanded.add((name: clean, email: email));
        }
      }
    }
    if (expanded.isEmpty) return null;

    final candidates = <Map<String, dynamic>>[
      ...state.remoteTeknisiMaster,
      ...?state.remoteDashboard?.teknisiList,
      ...state.remoteUsers,
    ];

    final resolved = <int>[];
    for (final target in expanded) {
      int? matchedId;

      // 1. Cocokkan exact email atau exact nama (raw maupun cleanDisplayName)
      for (final tech in candidates) {
        final id = int.tryParse('${tech['id'] ?? tech['user_id']}');
        if (id == null || id <= 0) continue;
        final rawName =
            (tech['name'] ?? tech['nama'] ?? '').toString().trim().toLowerCase();
        final cleanedName = cleanDisplayName(rawName).trim().toLowerCase();
        final techEmail = (tech['email'] ?? '').toString().trim().toLowerCase();
        if ((target.email.isNotEmpty && techEmail == target.email) ||
            rawName == target.name ||
            cleanedName == target.name) {
          matchedId = id;
          break;
        }
      }

      // 2. Fallback partial match jika nama memiliki gelar/tambahan
      if (matchedId == null) {
        for (final tech in candidates) {
          final id = int.tryParse('${tech['id'] ?? tech['user_id']}');
          if (id == null || id <= 0) continue;
          final cleanedName = cleanDisplayName(
            (tech['name'] ?? tech['nama'] ?? '').toString(),
          ).trim().toLowerCase();
          if (cleanedName.isNotEmpty &&
              (cleanedName.contains(target.name) ||
                  target.name.contains(cleanedName))) {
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
      7 => 'Selesai oleh User',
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
}

final adminDashboardControllerProvider =
    NotifierProvider.autoDispose<AdminDashboardController, AdminDashboardState>(
  AdminDashboardController.new,
);
