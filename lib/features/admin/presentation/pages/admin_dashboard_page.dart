import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/motion/glass_tab_transition.dart';
import 'package:req_rsab/core/ui/shell/glass_floating_nav_bar.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_master_sections.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_monitoring_serenic_section.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_monitoring_smart_section.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_technician_performance_card.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_ticket_card.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_tindak_lanjut_sheet.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/features/admin/data/admin_repository.dart';
import 'package:req_rsab/features/ticket/data/ticket_models.dart';

/// Panel Admin IT (Liquid Glass v2) — Dashboard Monitoring Komplain IT,
/// Performa Teknisi, Master Data, & Tindak Lanjut Tiket.
class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key, this.adminName = 'Admin IT'});

  final String adminName;

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage>
    with WidgetsBindingObserver {
  static const String _logoAsset = 'icons/logo-fullname.png';

  static const List<String> _statusOptions = [
    'Dibuat',
    'Proses',
    'Pending',
    'Selesai TL',
    'Selesai',
    'Batal',
  ];

  static const List<String> _prioritasOptions = ['Normal', 'Tinggi', 'Urgent'];

  static const List<String> _daftarTeknisi = [
    'Andi Pratama — Hardware & Jaringan',
    'Budi Santoso — Infrastruktur & Server',
    'Citra Lestari — SIMRS & Aplikasi',
    'Dedi Kurniawan — Helpdesk & Support',
    'Eka Wijaya — Database & Integrasi',
  ];

  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final TextEditingController _searchController = TextEditingController();

  int _currentTabIndex =
      0; // 0: Dashboard, 1: Permintaan, 2: Monitoring, 3: Master
  AdminSection _activeSection = AdminSection.dashboardKomplain;
  bool _isNavVisible = true;
  bool _logoPrecached = false;
  bool _isRefreshing = false;
  bool _isLoadingAdminData = false;
  bool _syncedFromApi = false;
  String _selectedStatusFilter = 'Semua Status';
  String _selectedUnitFilter = 'Semua Unit';
  late DateTime _draftMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );
  late DateTime _appliedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );
  AdminDashboardKomplainData? _remoteDashboard;
  List<String> _liveTeknisiList = const [];
  Map<String, dynamic>? _remoteMonitoringSmart;
  List<Map<String, dynamic>> _remoteUsers = const [];
  List<Map<String, dynamic>> _remoteAplikasi = const [];
  List<Map<String, dynamic>> _remoteSerenicEncounters = const [];
  bool _isLoadingSectionData = false;

  List<String> _unitFilterOptions = ['Semua Unit'];
  List<AdminTicket> _tickets = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAdminData(showFeedback: false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _loadAdminData(showFeedback: false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logoPrecached) {
      _logoPrecached = true;
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  List<AdminTicket> _buildSeedTickets() {
    return [
      AdminTicket(
        ticketNo: 'REQ-2026-0104',
        jenis: 'Permintaan',
        unitKerja: 'Instalasi Farmasi',
        pelapor: 'Apt. Nadia Kusuma',
        noTelepon: '081234567890',
        judul: 'Pengembangan Modul E-Resep Farmasi',
        keterangan: 'Penambahan validasi dosis otomatis dan cetak etiket obat rawat jalan.',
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
        teknisi: _daftarTeknisi[0],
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
            teknisi: _daftarTeknisi[0],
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
        keterangan: 'Ekspor rekap kunjungan per poliklinik periode Oktober 2026 untuk laporan mutu.',
        tanggal: '19 Nov 2026',
        status: 'Pending',
        teknisi: _daftarTeknisi[4],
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
            teknisi: _daftarTeknisi[4],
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
        teknisi: _daftarTeknisi[1],
        prioritas: 'Tinggi',
        rating: 5.0,
        processMinutes: 10,
        resolveMinutes: 25,
        logs: [
          AdminLogEntry(
            status: 'Proses',
            teknisi: _daftarTeknisi[1],
            catatan: 'Restart PoE switch lantai 3 dan pembaruan channel AP.',
            waktu: '19 Nov 2026 • 10:20',
          ),
          AdminLogEntry(
            status: 'Selesai',
            teknisi: _daftarTeknisi[1],
            catatan:
                'Koneksi stabil kembali dan sudah dikonfirmasi perawat jaga.',
            waktu: '19 Nov 2026 • 11:05',
          ),
        ],
      ),
    ];
  }

  void _rebuildUnitOptions() {
    final units =
        _tickets
            .map((t) => t.unitKerja.trim())
            .where((u) => u.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    _unitFilterOptions = ['Semua Unit', ...units];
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
      7 => 'Selesai TL',
      _ => 'Dibuat',
    };
  }

  DateTime _parseTicketMonth(String rawDate) {
    final trimmed = rawDate.trim();
    // Format DD-MM-YYYY HH:mm
    final dmy = RegExp(r'^(\d{2})-(\d{2})-(\d{4})').firstMatch(trimmed);
    if (dmy != null) {
      final month = int.tryParse(dmy.group(2)!) ?? _appliedMonth.month;
      final year = int.tryParse(dmy.group(3)!) ?? _appliedMonth.year;
      return DateTime(year, month);
    }
    // Format YYYY-MM-DD
    final ymd = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
    if (ymd != null) {
      final year = int.tryParse(ymd.group(1)!) ?? _appliedMonth.year;
      final month = int.tryParse(ymd.group(2)!) ?? _appliedMonth.month;
      return DateTime(year, month);
    }
    return DateTime(DateTime.now().year, DateTime.now().month);
  }

  Future<void> _loadAdminData({bool showFeedback = true}) async {
    if (_isLoadingAdminData && !showFeedback) return;
    _isLoadingAdminData = true;
    if (showFeedback && mounted) {
      setState(() => _isRefreshing = true);
    }

    try {
      final results = await Future.wait([
        ref
            .read(ticketRepositoryProvider)
            .getKomplainList(page: 1, perPage: 50),
        ref.read(ticketRepositoryProvider).getOptions(),
        ref
            .read(adminRepositoryProvider)
            .getDashboardKomplain(bulan: _formatApiMonth(_appliedMonth)),
        ref.read(ticketRepositoryProvider).getDashboard(),
      ]);

      final listResult = results[0] as KomplainListResult;
      final options = results[1] as FormOptions;
      final remoteDash = results[2] as AdminDashboardKomplainData;
      final overallDash = results[3] as DashboardData;

      if (!mounted) return;

      final liveTickets = <AdminTicket>[];

      for (final item in listResult.items) {
        final raw = item.raw;
        final ticketNo = item.ticketNo.isNotEmpty
            ? item.ticketNo
            : _readRaw(raw, const ['no_tiket', 'ticketNo'], '-');
        if (ticketNo == '-' || ticketNo.isEmpty) continue;

        final statusRaw = _statusNameFromId(
          raw['status_id'],
          _readRaw(raw, const ['status', 'status_name', 'nama_status'], ''),
        );
        final unitRaw = _readRaw(raw, const [
          'unit_kerja_internal',
          'lokasi_external',
          'unit_kerja',
          'ruangan',
        ], 'Unit Layanan RSAB');
        final pelaporRaw = _readRaw(raw, const [
          'pic_internal',
          'pic_eksternal',
          'pic',
          'nama_pengusul',
        ], 'Pelapor RSAB');
        final phoneRaw = _readRaw(raw, const [
          'no_telepon',
          'no_telpon',
          'telepon',
        ], '-');
        final judulRaw = _readRaw(raw, const [
          'kerusakan',
          'judul_kerusakan',
          'permintaan',
        ], 'Tiket Komplain IT');
        final ketRaw = _readRaw(raw, const [
          'keterangan',
          'deskripsi',
        ], 'Tidak ada keterangan tambahan.');
        final tglRaw = _readRaw(raw, const [
          'created_at',
          'tanggal',
          'tanggal_dibuat',
        ], 'Hari ini');
        final teknisiRaw = _readRaw(raw, const ['teknisi', 'nama_teknisi'], '');

        liveTickets.add(
          AdminTicket(
            ticketNo: ticketNo,
            jenis: 'Komplain',
            unitKerja: unitRaw,
            pelapor: pelaporRaw,
            noTelepon: phoneRaw,
            judul: judulRaw,
            keterangan: ketRaw,
            tanggal: tglRaw,
            status: statusRaw,
            teknisi: teknisiRaw.isEmpty || teknisiRaw == '-'
                ? null
                : teknisiRaw,
            prioritas: 'Normal',
            periodMonth: _parseTicketMonth(tglRaw),
            logs: [
              AdminLogEntry(
                status: statusRaw,
                teknisi: teknisiRaw.isEmpty || teknisiRaw == '-'
                    ? 'Belum Ditugaskan'
                    : teknisiRaw,
                catatan: 'Data disinkronkan real-time dari database server.',
                waktu: tglRaw,
              ),
            ],
          ),
        );
      }

      // Gabungkan tiket dari tabel `permintaans` (latest_permintaans) agar
      // submit Form Permintaan IT juga langsung tampil di Dashboard & List Permintaan.
      final rawPermintaans = overallDash.raw['latest_permintaans'];
      if (rawPermintaans is List) {
        for (final entry in rawPermintaans) {
          if (entry is! Map) continue;
          final raw = Map<String, dynamic>.from(entry);
          final ticketNo = _readRaw(raw, const ['ticket_no', 'no_tiket'], '-');
          if (ticketNo == '-' || ticketNo.isEmpty) continue;

          final statusRaw = _statusNameFromId(raw['status_id'], raw['status']);
          final unitRaw = _readRaw(raw, const [
            'unit_kerja',
          ], 'Unit Layanan RSAB');
          final pelaporRaw = _readRaw(raw, const ['pic'], 'Pelapor RSAB');
          final judulRaw = _readRaw(raw, const [
            'permintaan',
          ], 'Permintaan Layanan IT');
          final ketRaw = _readRaw(raw, const [
            'keterangan',
          ], 'Tidak ada keterangan tambahan.');
          final tglRaw = _readRaw(raw, const ['created_at'], 'Hari ini');

          liveTickets.add(
            AdminTicket(
              ticketNo: ticketNo,
              jenis: 'Permintaan',
              unitKerja: unitRaw,
              pelapor: pelaporRaw,
              noTelepon: _readRaw(raw, const ['no_telpon', 'no_telepon'], '-'),
              judul: judulRaw,
              keterangan: ketRaw,
              tanggal: tglRaw,
              status: statusRaw,
              teknisi: null,
              prioritas: 'Normal',
              periodMonth: _parseTicketMonth(tglRaw),
              logs: [
                AdminLogEntry(
                  status: statusRaw,
                  teknisi: 'Belum Ditugaskan',
                  catatan:
                      'Permintaan IT disinkronkan real-time dari database.',
                  waktu: tglRaw,
                ),
              ],
            ),
          );
        }
      }

      setState(() {
        // Saat Live API aktif, tampilkan 100% data real-time (Komplain + Permintaan)
        // tanpa mencampur tiket dummy seed agar sinkron dengan Dashboard.
        _tickets = liveTickets;

        final combinedUnits = <String>{
          ..._tickets.map((t) => t.unitKerja),
          ...options.units,
          ...options.ruangans,
        }..removeWhere((u) => u.trim().isEmpty || u == 'Semua Ruangan');
        final sortedUnits = combinedUnits.toList()..sort();
        _unitFilterOptions = ['Semua Unit', ...sortedUnits];
        _remoteDashboard = remoteDash;
        _liveTeknisiList = remoteDash.teknisiList
            .map((t) {
              final name = t['name']?.toString().trim() ?? '';
              final email = t['email']?.toString().trim() ?? '';
              return email.isNotEmpty ? '$name — $email' : name;
            })
            .where((e) => e.isNotEmpty)
            .toList();
        _syncedFromApi = true;
        _isRefreshing = false;
      });

      if (showFeedback && mounted) {
        LiquidHaptics.confirm();
        showGlassSnackBar(
          context,
          message: 'Data tiket Admin berhasil disegarkan.',
          backgroundColor: LiquidGlassTokens.accentGreenAccessible,
          icon: Icons.check_circle_rounded,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        // Fallback data lokal HANYA jika server tidak terjangkau / offline
        if (_tickets.isEmpty && !_syncedFromApi) {
          _tickets = _buildSeedTickets();
          _rebuildUnitOptions();
        }
        _isRefreshing = false;
        _syncedFromApi = false;
      });
      if (showFeedback) {
        showGlassSnackBar(
          context,
          message: 'Server belum terjangkau, menampilkan data lokal Admin.',
          icon: Icons.cloud_off_rounded,
        );
      }
    } finally {
      _isLoadingAdminData = false;
    }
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
      } else if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return fallback;
  }

  int get _openFollowUpCount => _tickets.where((t) {
    final s = t.status.toLowerCase();
    return s != 'selesai' && s != 'batal';
  }).length;

  String _formatMonthYear(DateTime dt) =>
      '${_monthNames[dt.month - 1]} ${dt.year}';

  String _formatApiMonth(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}';

  List<AdminTicket> get _komplainInAppliedMonth => _tickets.where((t) {
    return t.jenis == 'Komplain' &&
        t.periodMonth.year == _appliedMonth.year &&
        t.periodMonth.month == _appliedMonth.month;
  }).toList();

  List<AdminTicket> get _permintaanInAppliedMonth => _tickets.where((t) {
    return t.jenis == 'Permintaan' &&
        t.periodMonth.year == _appliedMonth.year &&
        t.periodMonth.month == _appliedMonth.month;
  }).toList();

  int _countKomplainStatus(bool Function(String s) predicate) {
    return _komplainInAppliedMonth
        .where((t) => predicate(t.status.toLowerCase()))
        .length;
  }

  int _countPermintaanStatus(bool Function(String s) predicate) {
    return _permintaanInAppliedMonth
        .where((t) => predicate(t.status.toLowerCase()))
        .length;
  }

  int get _komplainDibuatCount => (_syncedFromApi && _remoteDashboard != null)
      ? _remoteDashboard!.dibuat +
            _countPermintaanStatus((s) => s == 'dibuat' || s == 'baru')
      : _countKomplainStatus((s) => s == 'dibuat' || s == 'baru');

  int get _komplainProsesCount => (_syncedFromApi && _remoteDashboard != null)
      ? _remoteDashboard!.proses +
            _countPermintaanStatus((s) => s == 'proses' || s == 'diproses')
      : _countKomplainStatus((s) => s == 'proses' || s == 'diproses');

  int get _komplainPendingCount => (_syncedFromApi && _remoteDashboard != null)
      ? _remoteDashboard!.pending +
            _countPermintaanStatus((s) => s == 'pending' || s == 'menunggu')
      : _countKomplainStatus((s) => s == 'pending' || s == 'menunggu');

  int get _komplainMenungguUlasanCount =>
      (_syncedFromApi && _remoteDashboard != null)
      ? _remoteDashboard!.menungguUlasan +
            _countPermintaanStatus(
              (s) => s == 'selesai tl' || s == 'menunggu ulasan',
            )
      : _countKomplainStatus(
          (s) => s == 'selesai tl' || s == 'menunggu ulasan',
        );

  int get _komplainSelesaiCount => (_syncedFromApi && _remoteDashboard != null)
      ? _remoteDashboard!.selesai +
            _countPermintaanStatus((s) => s == 'selesai')
      : _countKomplainStatus((s) => s == 'selesai');

  int get _komplainTotalPeriodeCount =>
      (_syncedFromApi && _remoteDashboard != null)
      ? _remoteDashboard!.total + _permintaanInAppliedMonth.length
      : _komplainInAppliedMonth.length;

  List<TechnicianPerfRow> get _technicianPerformanceRows {
    if (_syncedFromApi && _remoteDashboard != null) {
      return _remoteDashboard!.teknisiPerforma.map((row) {
        final ratingRaw = row['rating_rata_rata'];
        final rating = ratingRaw == null
            ? null
            : double.tryParse(ratingRaw.toString());
        return TechnicianPerfRow(
          namaTeknisi: row['name']?.toString() ?? 'Teknisi IT',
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

  List<AdminTicket> get _filteredTickets {
    final query = _searchController.text.trim().toLowerCase();

    return _tickets.where((ticket) {
      if (_selectedStatusFilter != 'Semua Status' &&
          ticket.status.toLowerCase() != _selectedStatusFilter.toLowerCase()) {
        return false;
      }

      if (_selectedUnitFilter != 'Semua Unit' &&
          ticket.unitKerja.toLowerCase() != _selectedUnitFilter.toLowerCase()) {
        return false;
      }

      if (query.isNotEmpty) {
        final haystack = [
          ticket.ticketNo,
          ticket.judul,
          ticket.pelapor,
          ticket.unitKerja,
          ticket.teknisi ?? '',
          ticket.status,
          ticket.jenis,
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }

      return true;
    }).toList();
  }

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'selesai tl':
        return const Color(0xFFDCFCE7);
      case 'diproses':
      case 'proses':
        return const Color(0xFFE0F2FE);
      case 'menunggu':
      case 'dibuat':
      case 'pending':
        return const Color(0xFFFEF3C7);
      case 'ditolak':
      case 'batal':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _statusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'selesai tl':
        return const Color(0xFF15803D); // WCAG AA >= 4.5:1 on #DCFCE7
      case 'diproses':
      case 'proses':
        return const Color(0xFF0369A1); // WCAG AA >= 4.5:1 on #E0F2FE
      case 'menunggu':
      case 'dibuat':
      case 'pending':
        return const Color(0xFF92400E); // WCAG AA >= 4.5:1 on #FEF3C7
      case 'ditolak':
      case 'batal':
        return const Color(0xFFB91C1C); // WCAG AA >= 4.5:1 on #FEE2E2
      default:
        return const Color(0xFF334155); // WCAG AA >= 4.5:1 on #F1F5F9
    }
  }

  Color _priorityBgColor(String priority) {
    switch (priority) {
      case 'Urgent':
        return const Color(0xFFFEE2E2);
      case 'Tinggi':
        return const Color(0xFFFEF3C7);
      default:
        return const Color(0xFFE0F2FE);
    }
  }

  Color _priorityTextColor(String priority) {
    switch (priority) {
      case 'Urgent':
        return const Color(0xFFB91C1C);
      case 'Tinggi':
        return const Color(0xFF92400E);
      default:
        return const Color(0xFF0369A1);
    }
  }

  String _formatNowTime() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return 'Hari ini • $hh:$mm';
  }

  void _resetFilters() {
    LiquidHaptics.selection();
    setState(() {
      _searchController.clear();
      _selectedStatusFilter = 'Semua Status';
      _selectedUnitFilter = 'Semua Unit';
    });
  }

  Future<void> _showUnitFilterSheet() async {
    final picked = await showGlassBottomSheet<String>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final accent = DashboardV2Tokens.primaryIcon(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter Unit Kerja',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(ctx),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: Icon(
                      Icons.close_rounded,
                      color: DashboardV2Tokens.primaryText(ctx),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: _unitFilterOptions.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
                      .withValues(alpha: 0.08),
                ),
                itemBuilder: (context, index) {
                  final unit = _unitFilterOptions[index];
                  final isSelected = _selectedUnitFilter == unit;
                  return ListTile(
                    minTileHeight: 52,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: isSelected
                        ? accent.withValues(alpha: 0.12)
                        : null,
                    title: Text(
                      unit,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? accent
                            : DashboardV2Tokens.primaryText(ctx),
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: accent,
                            size: 20,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, unit),
                  );
                },
              ),
            ),
          ],
        );
      },
    );

    if (picked != null && mounted) {
      LiquidHaptics.selection();
      setState(() => _selectedUnitFilter = picked);
    }
  }

  int _resolveStatusId(String statusName) {
    final normalized = statusName.trim().toLowerCase();
    for (final st in _remoteDashboard?.statuses ?? const []) {
      final name = st['name']?.toString().trim().toLowerCase() ?? '';
      final id = (st['id'] as num?)?.toInt();
      if (id != null && name == normalized) return id;
    }
    return switch (normalized) {
      'dibuat' => 1,
      'proses' || 'menunggu ulasan' => 2,
      'pending' => 3,
      'selesai' => 4,
      'batal' => 5,
      'selesai tl' => 7,
      _ => 2,
    };
  }

  List<int>? _resolveTeknisiIds(String? teknisiLabel) {
    if (teknisiLabel == null || teknisiLabel.trim().isEmpty) return null;
    final cleanName = teknisiLabel.split(' — ').first.trim().toLowerCase();
    for (final tech in _remoteDashboard?.teknisiList ?? const []) {
      final name = tech['name']?.toString().trim().toLowerCase() ?? '';
      final id = (tech['id'] as num?)?.toInt();
      if (id != null && name == cleanName) {
        return [id];
      }
    }
    return null;
  }

  Future<void> _showTindakLanjutSheet(AdminTicket ticket) async {
    final result = await showGlassBottomSheet<TindakLanjutResult>(
      context: context,
      builder: (_) => AdminTindakLanjutSheet(
        ticket: ticket,
        statusOptions: _statusOptions,
        daftarTeknisi: _daftarTeknisi,
        prioritasOptions: _prioritasOptions,
      ),
    );

    if (result == null || !mounted) return;

    if (_syncedFromApi) {
      try {
        await ref
            .read(adminRepositoryProvider)
            .submitTindakLanjut(
              ticketNo: ticket.ticketNo,
              statusId: _resolveStatusId(result.status),
              teknisiIds: _resolveTeknisiIds(result.teknisi),
              catatan: result.catatan.isEmpty
                  ? 'Status diperbarui ke ${result.status} oleh Admin IT.'
                  : result.catatan,
            );
      } on ApiException catch (e) {
        if (!mounted) return;
        showGlassSnackBar(
          context,
          message: 'Gagal menyimpan ke server: ${e.message}',
          backgroundColor: LiquidGlassTokens.accentRed,
          icon: Icons.error_outline_rounded,
        );
        return;
      } catch (_) {
        if (!mounted) return;
        showGlassSnackBar(
          context,
          message: 'Gagal menyimpan tindak lanjut ke server. Periksa koneksi.',
          backgroundColor: LiquidGlassTokens.accentRed,
          icon: Icons.cloud_off_rounded,
        );
        return;
      }
    }

    if (!mounted) return;
    LiquidHaptics.confirm();
    setState(() {
      ticket.status = result.status;
      ticket.teknisi = result.teknisi;
      ticket.prioritas = result.prioritas;
      ticket.logs.insert(
        0,
        AdminLogEntry(
          status: result.status,
          teknisi: result.teknisi ?? 'Belum Ditugaskan',
          catatan: result.catatan.isEmpty
              ? 'Status diperbarui ke ${result.status} oleh Admin IT.'
              : result.catatan,
          waktu: _formatNowTime(),
        ),
      );
    });
    showGlassSnackBar(
      context,
      message: 'Tindak lanjut tiket #${ticket.ticketNo} berhasil disimpan.',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
    );

    if (_syncedFromApi) {
      _loadAdminData(showFeedback: false);
    }
  }

  Future<void> _showDetailHistoriDialog(AdminTicket ticket) async {
    final Future<TicketDetail?> remoteDetailFuture = () async {
      try {
        if (ticket.jenis == 'Permintaan') {
          return await ref
              .read(ticketRepositoryProvider)
              .getPermintaanStatus(ticket.ticketNo);
        }
        return await ref
            .read(ticketRepositoryProvider)
            .getKomplainStatus(ticket.ticketNo);
      } catch (_) {
        return null;
      }
    }();

    await showGlassDialog<void>(
      context: context,
      title: Text('#${ticket.ticketNo}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 380),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogInfoRow('Jenis Tiket', ticket.jenis),
              _buildDialogInfoRow('Pelapor', ticket.pelapor),
              _buildDialogInfoRow('Unit / Ruangan', ticket.unitKerja),
              _buildDialogInfoRow('No. Telepon', ticket.noTelepon),
              _buildDialogInfoRow(
                'Teknisi IT',
                ticket.teknisi ?? 'Belum Ditugaskan',
              ),
              _buildDialogInfoRow('Prioritas', ticket.prioritas),
              _buildDialogInfoRow('Status Saat Ini', ticket.status),
              _buildDialogInfoRow('Judul / Layanan', ticket.judul),
              _buildDialogInfoRow('Keterangan', ticket.keterangan),
              const Divider(height: 24),
              Text(
                'Histori Tindak Lanjut',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              const SizedBox(height: 10),
              ...ticket.logs.map(
                (log) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.16)
                          : Colors.white,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _statusBgColor(log.status),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              log.status,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _statusTextColor(log.status),
                              ),
                            ),
                          ),
                          Text(
                            log.waktu,
                            style: TextStyle(
                              fontSize: 11,
                              color: DashboardV2Tokens.chevronColor(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Teknisi: ${log.teknisi}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        log.catatan,
                        style: TextStyle(
                          fontSize: 12,
                          color: DashboardV2Tokens.subtitleText(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              FutureBuilder<TicketDetail?>(
                future: remoteDetailFuture,
                builder: (context, snapshot) {
                  final remoteHistory = snapshot.data?.history;
                  if (remoteHistory == null || remoteHistory.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: remoteHistory.map((item) {
                      final st =
                          item['status'] ??
                          item['status_name'] ??
                          item['nama_status'] ??
                          'Riwayat Server';
                      final note = item['keterangan'] ?? item['catatan'] ?? '';
                      final dt = item['created_at'] ?? item['tanggal'] ?? '';
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '• $st ($dt) ${note.toString().isNotEmpty ? "- $note" : ""}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () {
              Navigator.pop(context);
              _showTindakLanjutSheet(ticket);
            },
            label: 'Tindak Lanjut',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            onPressed: () => Navigator.pop(context),
            label: 'Tutup',
          ),
        ),
      ],
    );
  }

  Widget _buildDialogInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: DashboardV2Tokens.chevronColor(context),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMonthPickerSheet() async {
    final months = List<DateTime>.generate(12, (i) => DateTime(2026, i + 1));
    final picked = await showGlassBottomSheet<DateTime>(
      context: context,
      builder: (ctx) {
        final accent = DashboardV2Tokens.primaryIcon(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pilih Periode Bulan',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(ctx),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: Icon(
                      Icons.close_rounded,
                      color: DashboardV2Tokens.primaryText(ctx),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: months.length,
                itemBuilder: (context, index) {
                  final m = months[index];
                  final isSelected =
                      m.year == _draftMonth.year &&
                      m.month == _draftMonth.month;
                  return ListTile(
                    minTileHeight: 50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: isSelected
                        ? accent.withValues(alpha: 0.12)
                        : null,
                    title: Text(
                      _formatMonthYear(m),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? accent
                            : DashboardV2Tokens.primaryText(ctx),
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: accent,
                            size: 20,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, m),
                  );
                },
              ),
            ),
          ],
        );
      },
    );

    if (picked != null && mounted) {
      LiquidHaptics.selection();
      setState(() => _draftMonth = picked);
    }
  }

  void _openFilteredTicketsFromStat(String statusFilter) {
    LiquidHaptics.selection();
    setState(() {
      _selectedStatusFilter = statusFilter;
      _activeSection = AdminSection.listPermintaan;
      _currentTabIndex = 1;
      _isNavVisible = true;
    });
  }

  void _selectSection(AdminSection section) {
    LiquidHaptics.selection();
    setState(() {
      _activeSection = section;
      _currentTabIndex = switch (section) {
        AdminSection.dashboardKomplain || AdminSection.laporanKomplain => 0,
        AdminSection.listPermintaan => 1,
        AdminSection.monitoringSmart || AdminSection.monitoringSerenic => 2,
        AdminSection.masterUser || AdminSection.masterAplikasi => 3,
      };
      _isNavVisible = true;
    });
    _loadSectionData(section);
  }

  Future<void> _loadSectionData(AdminSection section) async {
    if (section == AdminSection.dashboardKomplain ||
        section == AdminSection.listPermintaan) {
      await _loadAdminData(showFeedback: false);
    } else if (section == AdminSection.monitoringSmart) {
      if (mounted) setState(() => _isLoadingSectionData = true);
      try {
        final data = await ref
            .read(adminMonitoringRepositoryProvider)
            .getMonitoringSmart();
        if (!mounted) return;
        setState(() {
          _remoteMonitoringSmart = data;
          _isLoadingSectionData = false;
        });
      } catch (_) {
        if (mounted) setState(() => _isLoadingSectionData = false);
      }
    } else if (section == AdminSection.monitoringSerenic) {
      try {
        final list = await ref
            .read(adminMonitoringRepositoryProvider)
            .getSerenicUnsentEncounters();
        if (mounted) setState(() => _remoteSerenicEncounters = list);
      } catch (_) {}
    } else if (section == AdminSection.masterUser) {
      try {
        final users = await ref
            .read(adminMonitoringRepositoryProvider)
            .getUsers();
        if (mounted) setState(() => _remoteUsers = users);
      } catch (_) {}
    } else if (section == AdminSection.masterAplikasi) {
      try {
        final apps = await ref
            .read(adminMonitoringRepositoryProvider)
            .getAplikasi();
        if (mounted) setState(() => _remoteAplikasi = apps);
      } catch (_) {}
    }
  }

  Future<void> _handleCancelSmartQuery(String mode, String label) async {
    LiquidHaptics.tap();
    try {
      final res = await ref
          .read(adminMonitoringRepositoryProvider)
          .cancelMonitoringSmartQuery(mode: mode);
      if (!mounted) return;
      final count = res['canceled_count'] ?? 0;
      showGlassSnackBar(
        context,
        message: '$label selesai ($count query dibatalkan).',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      _loadSectionData(AdminSection.monitoringSmart);
    } on ApiException catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: e.message,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } catch (_) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: '$label gagal: server tidak terjangkau.',
        icon: Icons.cloud_off_rounded,
      );
    }
  }

  Future<void> _handleSerenicSend(String action, String label) async {
    LiquidHaptics.tap();
    try {
      await ref
          .read(adminMonitoringRepositoryProvider)
          .sendSerenicAction(action);
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: '$label berhasil diproses oleh server.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      _loadSectionData(AdminSection.monitoringSerenic);
    } on ApiException catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: e.message,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } catch (_) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: '$label gagal: layanan Serenic tidak terjangkau.',
        icon: Icons.cloud_off_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final filtered = _filteredTickets;

    final navItems = [
      const GlassNavItem(
        icon: Icons.speed_outlined,
        selectedIcon: Icons.speed_rounded,
        label: 'Dashboard',
      ),
      GlassNavItem(
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
        label: 'Permintaan',
        badge: _openFollowUpCount > 0 ? '$_openFollowUpCount' : null,
      ),
      const GlassNavItem(
        icon: Icons.monitor_heart_outlined,
        selectedIcon: Icons.monitor_heart_rounded,
        label: 'Monitoring',
      ),
      const GlassNavItem(
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: 'Master',
      ),
    ];

    final pageTitle = switch (_activeSection) {
      AdminSection.dashboardKomplain ||
      AdminSection.laporanKomplain => 'Dashboard Komplain',
      AdminSection.listPermintaan => 'List Permintaan',
      AdminSection.monitoringSmart => 'Monitoring Smart',
      AdminSection.monitoringSerenic => 'Monitoring Serenic',
      AdminSection.masterUser => 'Master User',
      AdminSection.masterAplikasi => 'Aplikasi SIMRS',
    };

    // Sub-tab 2 pilihan HANYA untuk tab yang memang memiliki sub-halaman
    final List<(String, AdminSection)>? activeSubTabs =
        switch (_currentTabIndex) {
          2 => const [
            ('Smart', AdminSection.monitoringSmart),
            ('Serenic', AdminSection.monitoringSerenic),
          ],
          3 => const [
            ('User', AdminSection.masterUser),
            ('Aplikasi SIMRS', AdminSection.masterAplikasi),
          ],
          _ => null,
        };

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: GlassFloatingNavBar(
        items: navItems,
        currentIndex: _currentTabIndex,
        visible: _isNavVisible,
        onTap: (index) {
          switch (index) {
            case 0:
              _selectSection(AdminSection.dashboardKomplain);
              break;
            case 1:
              _selectSection(AdminSection.listPermintaan);
              break;
            case 2:
              _selectSection(AdminSection.monitoringSmart);
              break;
            case 3:
              _selectSection(AdminSection.masterUser);
              break;
          }
        },
      ),
      body: AuroraBackground(
        child: NotificationListener<UserScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels <= 8 ||
                notification.direction == ScrollDirection.forward) {
              if (!_isNavVisible) setState(() => _isNavVisible = true);
            } else if (notification.direction == ScrollDirection.reverse) {
              if (_isNavVisible) setState(() => _isNavVisible = false);
            }
            return false;
          },
          child: RefreshIndicator.adaptive(
            onRefresh: () => _loadAdminData(showFeedback: true),
            color: DashboardV2Tokens.primaryIcon(context),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                padding.top + 16,
                20,
                72 + 26 + padding.bottom + 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header Admin: Kapsul Logo + Menu Dropdown + Muat Ulang + Keluar Admin
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: RepaintBoundary(
                          child: Container(
                            height: 56,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.94),
                                width: 1.0,
                              ),
                              boxShadow: const [
                                DashboardV2Tokens.logoCapsuleShadow,
                              ],
                            ),
                            child: Center(
                              widthFactor: 1.0,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Image.asset(
                                  _logoAsset,
                                  height: 36,
                                  cacheHeight: 108,
                                  fit: BoxFit.contain,
                                  semanticLabel:
                                      'Logo Kemenkes RSAB Harapan Kita',
                                  errorBuilder: (context, error, stackTrace) {
                                    return const SizedBox(
                                      width: 80,
                                      height: 36,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GlassSurface(
                            variant: GlassSurfaceVariant.frosted,
                            tier: GlassSurfaceTier.simulated,
                            width: 48,
                            height: 48,
                            borderRadius: BorderRadius.circular(24),
                            tooltip: 'Muat Ulang Data',
                            semanticLabel: 'Muat Ulang Data',
                            onTap: () {
                              LiquidHaptics.tap();
                              _loadAdminData(showFeedback: true);
                            },
                            child: Center(
                              child: Icon(
                                Icons.refresh_rounded,
                                size: 22,
                                color: isDark
                                    ? Colors.white
                                    : DashboardV2Tokens.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          GlassSurface(
                            variant: GlassSurfaceVariant.frosted,
                            tier: GlassSurfaceTier.simulated,
                            width: 48,
                            height: 48,
                            borderRadius: BorderRadius.circular(24),
                            tooltip: 'Keluar Admin',
                            semanticLabel: 'Keluar Admin',
                            onTap: () async {
                              LiquidHaptics.tap();
                              final confirmed = await showLogoutConfirmDialog(
                                context,
                                isAdmin: true,
                              );
                              if (!confirmed || !context.mounted) return;

                              final router = GoRouter.maybeOf(context);
                              if (router != null) {
                                ref
                                    .read(authSessionProvider.notifier)
                                    .signOut();
                                router.go(AppRoutes.login);
                                return;
                              }
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginPage(),
                                ),
                              );
                            },
                            child: Center(
                              child: Icon(
                                Icons.logout_rounded,
                                size: 21,
                                color: isDark
                                    ? Colors.white
                                    : DashboardV2Tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // 2. Blok Judul Admin
                  LiquidStaggeredEntrance(
                    index: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'PANEL ADMIN IT',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: DashboardV2Tokens.eyebrow(context),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _syncedFromApi
                                    ? const Color(0xFFDCFCE7)
                                    : Colors.white.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _syncedFromApi ? 'Live API' : 'Mode Lokal',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _syncedFromApi
                                      ? const Color(0xFF15803D)
                                      : DashboardV2Tokens.eyebrowBlue,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: DashboardV2Tokens.primaryIcon(context)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                widget.adminName,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: DashboardV2Tokens.primaryIcon(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          header: true,
                          child: Text(
                            pageTitle,
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              height: 1.15,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'RSAB Harapan Kita • Monitoring & Tindak Lanjut Layanan IT',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.subheadingText(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (activeSubTabs != null) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: activeSubTabs.map((entry) {
                        return GlassChip(
                          label: entry.$1,
                          selected: _activeSection == entry.$2,
                          onSelected: (_) => _selectSection(entry.$2),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 16),

                  GlassDirectionalTabTransition(
                    activeIndex: _activeSection.index,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_activeSection == AdminSection.dashboardKomplain ||
                            _activeSection == AdminSection.laporanKomplain)
                          ..._buildDashboardKomplainTab(context, isDark)
                        else if (_activeSection == AdminSection.listPermintaan)
                          ..._buildTicketsTab(context, isDark, filtered)
                        else if (_activeSection == AdminSection.monitoringSmart)
                          AdminMonitoringSmartSection(
                            isDark: isDark,
                            isLoading: _isLoadingSectionData,
                            nowLabel: _formatNowTime(),
                            remoteData: _remoteMonitoringSmart,
                            onCancelQuery: _handleCancelSmartQuery,
                          )
                        else if (_activeSection ==
                            AdminSection.monitoringSerenic)
                          AdminMonitoringSerenicSection(
                            unsentEncounters: _remoteSerenicEncounters,
                            onSendAction: _handleSerenicSend,
                          )
                        else if (_activeSection == AdminSection.masterUser)
                          AdminMasterUserSection(
                            teknisiList: _resolvedMasterUsers,
                            units: _unitFilterOptions
                                .where((u) => u != 'Semua Unit')
                                .toList(),
                          )
                        else
                          AdminMasterAplikasiSection(
                            isDark: isDark,
                            remoteAplikasi: _remoteAplikasi,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDashboardKomplainTab(BuildContext context, bool isDark) {
    final bulanLabel = _formatMonthYear(_appliedMonth);
    final perfRows = _technicianPerformanceRows;

    return [
      // Banner Dashboard Monitoring Komplain IT (BackdropFilter aktif #1/3)
      LiquidStaggeredEntrance(
        index: 1,
        child: GlassSurface(
          variant: GlassSurfaceVariant.tinted,
          tier: GlassSurfaceTier.premium,
          borderRadius: BorderRadius.circular(26),
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.show_chart_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dashboard Monitoring Komplain IT',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Ringkasan statistik komplain dan performa teknisi pada bulan yang dipilih.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: DashboardV2Tokens.tintedSubtitle,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: 16),

      // Filter Periode Bulan + Tombol Tampilkan (BackdropFilter aktif #2/3)
      LiquidStaggeredEntrance(
        index: 2,
        child: _buildPeriodFilterCard(context, isDark),
      ),

      const SizedBox(height: 16),

      // 6 Kartu Statistik Status Komplain (tier: simulated)
      LiquidStaggeredEntrance(
        index: 3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoCols = constraints.maxWidth >= 280;
            final cardWidth = twoCols
                ? (constraints.maxWidth - 10) / 2
                : constraints.maxWidth;
            final cards = [
              (
                label: 'Dibuat',
                value: '$_komplainDibuatCount',
                color: const Color(0xFF0284C7),
                icon: Icons.note_add_outlined,
                filter: 'Dibuat',
              ),
              (
                label: 'Proses',
                value: '$_komplainProsesCount',
                color: const Color(0xFF7C3AED),
                icon: Icons.settings_rounded,
                filter: 'Proses',
              ),
              (
                label: 'Pending',
                value: '$_komplainPendingCount',
                color: const Color(0xFFD97706),
                icon: Icons.schedule_rounded,
                filter: 'Pending',
              ),
              (
                label: 'Menunggu Ulasan',
                value: '$_komplainMenungguUlasanCount',
                color: const Color(0xFF16A34A),
                icon: Icons.check_circle_rounded,
                filter: 'Selesai TL',
              ),
              (
                label: 'Selesai',
                value: '$_komplainSelesaiCount',
                color: isDark
                    ? const Color(0xFFE2E8F0)
                    : const Color(0xFF0F172A),
                icon: Icons.how_to_reg_rounded,
                filter: 'Selesai',
              ),
              (
                label: 'Total Periode',
                value: '$_komplainTotalPeriodeCount',
                color: DashboardV2Tokens.primaryIcon(context),
                icon: Icons.calculate_rounded,
                filter: 'Semua Status',
              ),
            ];

            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: cards.map((item) {
                return SizedBox(
                  width: cardWidth,
                  child: _buildMonitoringStatCard(
                    context,
                    isDark: isDark,
                    label: item.label,
                    value: item.value,
                    accentColor: item.color,
                    icon: item.icon,
                    onTap: () => _openFilteredTicketsFromStat(item.filter),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),

      const SizedBox(height: 18),

      // Performa Teknisi - [Bulan Tahun]
      LiquidStaggeredEntrance(
        index: 4,
        child: _buildTechnicianPerformanceCard(
          context,
          isDark: isDark,
          bulanLabel: bulanLabel,
          rows: perfRows,
        ),
      ),
    ];
  }

  Widget _buildPeriodFilterCard(BuildContext context, bool isDark) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.standard,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Periode Bulan',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 300;
              final picker = InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _showMonthPickerSheet,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.10)
                        : Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.20)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          _formatMonthYear(_draftMonth),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: accent,
                      ),
                    ],
                  ),
                ),
              );

              final applyBtn = GlassButton(
                variant: GlassButtonVariant.primary,
                icon: Icons.filter_alt_outlined,
                label: 'Tampilkan',
                onPressed: () {
                  LiquidHaptics.selection();
                  setState(() => _appliedMonth = _draftMonth);
                  _loadAdminData(showFeedback: false);
                },
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [picker, const SizedBox(height: 10), applyBtn],
                );
              }

              return Row(
                children: [
                  Expanded(child: picker),
                  const SizedBox(width: 10),
                  applyBtn,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMonitoringStatCard(
    BuildContext context, {
    required bool isDark,
    required String label,
    required String value,
    required Color accentColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(20),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: accentColor,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTechnicianPerformanceCard(
    BuildContext context, {
    required bool isDark,
    required String bulanLabel,
    required List<TechnicianPerfRow> rows,
  }) {
    return AdminTechnicianPerformanceCard(
      isDark: isDark,
      bulanLabel: bulanLabel,
      rows: rows,
    );
  }

  List<Widget> _buildTicketsTab(
    BuildContext context,
    bool isDark,
    List<AdminTicket> filtered,
  ) {
    return [
      // Card Pencarian & Filter (BackdropFilter aktif #1/2)
      LiquidStaggeredEntrance(
        index: 1,
        child: GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.standard,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlassTextFormField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari tiket, pelapor, unit, atau teknisi...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: DashboardV2Tokens.primaryIcon(context),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            setState(() => _searchController.clear());
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final statusItems = <String>{
                    'Semua Status',
                    ..._statusOptions,
                  }.toList();
                  final safeStatus = statusItems.contains(_selectedStatusFilter)
                      ? _selectedStatusFilter
                      : 'Semua Status';

                  final statusDropdown = GlassDropdownField<String>(
                    fieldKey: const ValueKey('admin-filter-status-dropdown'),
                    value: safeStatus,
                    items: statusItems,
                    prefixIcon: Icons.flag_outlined,
                    isActive: safeStatus != 'Semua Status',
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _selectedStatusFilter = val);
                    },
                  );

                  final unitDropdown = GlassDropdownTrigger(
                    key: const ValueKey('admin-filter-unit-dropdown'),
                    label: _selectedUnitFilter,
                    prefixIcon: Icons.apartment_rounded,
                    isActive: _selectedUnitFilter != 'Semua Unit',
                    semanticLabel: 'Filter Unit Kerja: $_selectedUnitFilter',
                    onTap: _showUnitFilterSheet,
                  );

                  if (constraints.maxWidth < 280) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        statusDropdown,
                        const SizedBox(height: 10),
                        unitDropdown,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: statusDropdown),
                      const SizedBox(width: 10),
                      Expanded(child: unitDropdown),
                    ],
                  );
                },
              ),
              if (_selectedStatusFilter != 'Semua Status' ||
                  _selectedUnitFilter != 'Semua Unit' ||
                  _searchController.text.isNotEmpty) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _resetFilters,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: const Text('Reset Filter'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),

      const SizedBox(height: 22),

      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Daftar Tiket Masuk (${filtered.length})',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: DashboardV2Tokens.primaryText(context),
                letterSpacing: -0.2,
              ),
            ),
          ),
          Text(
            'Ketuk tiket untuk tindak lanjut',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
        ],
      ),

      const SizedBox(height: 12),

      LiquidContentTransition(
        child: _isRefreshing
            ? Skeletonizer(
                key: const ValueKey('admin-skeleton'),
                enabled: true,
                child: Column(
                  children: List.generate(
                    2,
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildTicketCard(_tickets.first),
                    ),
                  ),
                ),
              )
            : filtered.isEmpty
            ? GlassSurface(
                key: const ValueKey('admin-empty'),
                variant: GlassSurfaceVariant.frosted,
                tier: GlassSurfaceTier.simulated,
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 32,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 40,
                      color: DashboardV2Tokens.primaryIcon(context),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tidak ada tiket sesuai filter',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassButton(
                      variant: GlassButtonVariant.glass,
                      onPressed: _resetFilters,
                      label: 'Tampilkan Semua Tiket',
                    ),
                  ],
                ),
              )
            : Column(
                key: ValueKey('admin-list-${filtered.length}'),
                children: List.generate(filtered.length, (i) {
                  final ticket = filtered[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: LiquidStaggeredEntrance(
                      index: i.clamp(0, 4),
                      child: _buildTicketCard(ticket),
                    ),
                  );
                }),
              ),
      ),
    ];
  }

  List<String> get _resolvedMasterUsers => _remoteUsers.isNotEmpty
      ? _remoteUsers.map((u) {
          final name = u['name']?.toString() ?? '-';
          final email = u['email']?.toString() ?? '';
          final active = (u['is_active'] as num?)?.toInt() == 1
              ? 'Aktif'
              : 'Nonaktif';
          return email.isNotEmpty
              ? '$name — $email ($active)'
              : '$name ($active)';
        }).toList()
      : (_liveTeknisiList.isNotEmpty ? _liveTeknisiList : _daftarTeknisi);

  Widget _buildTicketCard(AdminTicket ticket) {
    return AdminTicketCard(
      ticket: ticket,
      statusBgColor: _statusBgColor(ticket.status),
      statusTextColor: _statusTextColor(ticket.status),
      priorityBgColor: _priorityBgColor(ticket.prioritas),
      priorityTextColor: _priorityTextColor(ticket.prioritas),
      onTindakLanjut: () => _showTindakLanjutSheet(ticket),
      onDetailHistori: () => _showDetailHistoriDialog(ticket),
    );
  }
}
