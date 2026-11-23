import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../auth/login.dart';
import '../core/ui/components/components.dart';
import '../core/ui/shell/glass_floating_nav_bar.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../services/api_service.dart';

enum _AdminSection {
  dashboardKomplain,
  listPermintaan,
  monitoringSmart,
  monitoringSerenic,
  laporanKomplain,
  masterUser,
  masterAplikasi,
}

class _AdminLogEntry {
  const _AdminLogEntry({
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

class _AdminTicket {
  _AdminTicket({
    required this.ticketNo,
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
    this.prioritas = 'Normal',
    this.rating,
    this.processMinutes = 10,
    this.resolveMinutes = 22,
    List<_AdminLogEntry>? logs,
  })  : periodMonth = periodMonth ?? DateTime(2026, 11),
        logs = logs ?? [];

  final String ticketNo;
  final String jenis; // 'Permintaan' atau 'Komplain'
  final String unitKerja;
  final String pelapor;
  final String noTelepon;
  final String judul;
  final String keterangan;
  final String tanggal;
  final DateTime periodMonth;
  String status;
  String? teknisi;
  String prioritas;
  double? rating;
  int processMinutes;
  int resolveMinutes;
  final List<_AdminLogEntry> logs;
}

class _TechnicianPerfRow {
  const _TechnicianPerfRow({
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

/// Panel Admin IT (Liquid Glass v2) — Dashboard Monitoring Komplain IT,
/// Performa Teknisi, Master Data, & Tindak Lanjut Tiket tanpa mengubah [ApiService].
class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    this.adminName = 'Admin IT',
  });

  final String adminName;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  static const String _logoAsset = 'icons/logo-fullname.png';

  static const List<String> _statusOptions = [
    'Dibuat',
    'Proses',
    'Pending',
    'Selesai TL',
    'Selesai',
    'Batal',
  ];

  static const List<String> _prioritasOptions = [
    'Normal',
    'Tinggi',
    'Urgent',
  ];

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

  int _currentTabIndex = 0; // 0: Dashboard, 1: Permintaan, 2: Monitoring, 3: Master
  _AdminSection _activeSection = _AdminSection.dashboardKomplain;
  bool _isNavVisible = true;
  bool _logoPrecached = false;
  bool _isRefreshing = false;
  bool _syncedFromApi = false;
  String _selectedStatusFilter = 'Semua Status';
  String _selectedUnitFilter = 'Semua Unit';
  DateTime _draftMonth = DateTime(2026, 11);
  DateTime _appliedMonth = DateTime(2026, 11);
  AdminDashboardKomplainData? _remoteDashboard;
  List<String> _liveTeknisiList = const [];
  Map<String, dynamic>? _remoteMonitoringSmart;
  List<Map<String, dynamic>> _remoteUsers = const [];
  List<Map<String, dynamic>> _remoteAplikasi = const [];
  List<Map<String, dynamic>> _remoteSerenicEncounters = const [];
  bool _isLoadingSectionData = false;

  List<String> _unitFilterOptions = ['Semua Unit'];
  late List<_AdminTicket> _tickets;

  @override
  void initState() {
    super.initState();
    _tickets = _buildSeedTickets();
    _rebuildUnitOptions();
    _loadAdminData(showFeedback: false);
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
    _searchController.dispose();
    super.dispose();
  }

  List<_AdminTicket> _buildSeedTickets() {
    return [
      _AdminTicket(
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
          const _AdminLogEntry(
            status: 'Dibuat',
            teknisi: 'Belum Ditugaskan',
            catatan: 'Tiket permintaan layanan baru diterima sistem.',
            waktu: '20 Nov 2026 • 08:45',
          ),
        ],
      ),
      _AdminTicket(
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
          const _AdminLogEntry(
            status: 'Dibuat',
            teknisi: 'Helpdesk IT',
            catatan: 'Laporan kerusakan perangkat diterima.',
            waktu: '20 Nov 2026 • 09:05',
          ),
          _AdminLogEntry(
            status: 'Proses',
            teknisi: _daftarTeknisi[0],
            catatan: 'Teknisi menuju IGD untuk pengecekan kabel USB & spooler.',
            waktu: '20 Nov 2026 • 09:15',
          ),
        ],
      ),
      _AdminTicket(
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
        teknisi: _daftarTeknisi[4],
        prioritas: 'Normal',
        logs: [
          const _AdminLogEntry(
            status: 'Dibuat',
            teknisi: 'Belum Ditugaskan',
            catatan: 'Permintaan data masuk antrean verifikasi.',
            waktu: '19 Nov 2026 • 14:10',
          ),
          _AdminLogEntry(
            status: 'Pending',
            teknisi: _daftarTeknisi[4],
            catatan: 'Menunggu persetujuan kepala instalasi untuk ekspor data.',
            waktu: '19 Nov 2026 • 15:30',
          ),
        ],
      ),
      _AdminTicket(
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
          _AdminLogEntry(
            status: 'Proses',
            teknisi: _daftarTeknisi[1],
            catatan: 'Restart PoE switch lantai 3 dan pembaruan channel AP.',
            waktu: '19 Nov 2026 • 10:20',
          ),
          _AdminLogEntry(
            status: 'Selesai',
            teknisi: _daftarTeknisi[1],
            catatan: 'Koneksi stabil kembali dan sudah dikonfirmasi perawat jaga.',
            waktu: '19 Nov 2026 • 11:05',
          ),
        ],
      ),
    ];
  }

  void _rebuildUnitOptions() {
    final units = _tickets
        .map((t) => t.unitKerja.trim())
        .where((u) => u.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    _unitFilterOptions = ['Semua Unit', ...units];
  }

  Future<void> _loadAdminData({bool showFeedback = true}) async {
    if (showFeedback && mounted) {
      setState(() => _isRefreshing = true);
    }

    try {
      final results = await Future.wait([
        ApiService.instance.getKomplainList(page: 1, perPage: 30),
        ApiService.instance.getOptions(),
        ApiService.instance.getAdminDashboardKomplain(
          bulan: _formatApiMonth(_appliedMonth),
        ),
      ]);

      final listResult = results[0] as KomplainListResult;
      final options = results[1] as FormOptions;
      final remoteDash = results[2] as AdminDashboardKomplainData;

      if (!mounted) return;

      final existingByNo = {for (final t in _tickets) t.ticketNo: t};
      final liveKomplains = <_AdminTicket>[];

      for (final item in listResult.items) {
        final raw = item.raw;
        final ticketNo = item.ticketNo.isNotEmpty
            ? item.ticketNo
            : _readRaw(raw, const ['no_tiket', 'ticketNo'], '-');
        if (ticketNo == '-' || ticketNo.isEmpty) continue;

        final existing = existingByNo[ticketNo];
        if (existing != null) {
          liveKomplains.add(existing);
          continue;
        }

        final statusRaw = _readRaw(
          raw,
          const ['status', 'status_name', 'nama_status'],
          'Dibuat',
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
        final pelaporRaw = _readRaw(
          raw,
          const ['pic_internal', 'pic_eksternal', 'pic', 'nama_pengusul'],
          'Pelapor RSAB',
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
        final teknisiRaw = _readRaw(
          raw,
          const ['teknisi', 'nama_teknisi'],
          '',
        );

        liveKomplains.add(
          _AdminTicket(
            ticketNo: ticketNo,
            jenis: 'Komplain',
            unitKerja: unitRaw,
            pelapor: pelaporRaw,
            noTelepon: phoneRaw,
            judul: judulRaw,
            keterangan: ketRaw,
            tanggal: tglRaw,
            status: statusRaw,
            teknisi: teknisiRaw.isEmpty || teknisiRaw == '-' ? null : teknisiRaw,
            prioritas: 'Normal',
            logs: [
              _AdminLogEntry(
                status: statusRaw,
                teknisi: teknisiRaw.isEmpty || teknisiRaw == '-'
                    ? 'Belum Ditugaskan'
                    : teknisiRaw,
                catatan: 'Data disinkronkan dari server komplain.',
                waktu: tglRaw,
              ),
            ],
          ),
        );
      }

      setState(() {
        final mergedMap = <String, _AdminTicket>{};
        for (final t in liveKomplains) {
          mergedMap[t.ticketNo] = t;
        }
        for (final t in _tickets) {
          mergedMap.putIfAbsent(t.ticketNo, () => t);
        }
        _tickets = mergedMap.values.toList();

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

  List<_AdminTicket> get _komplainInAppliedMonth => _tickets.where((t) {
        return t.jenis == 'Komplain' &&
            t.periodMonth.year == _appliedMonth.year &&
            t.periodMonth.month == _appliedMonth.month;
      }).toList();

  int _countKomplainStatus(bool Function(String s) predicate) {
    return _komplainInAppliedMonth
        .where((t) => predicate(t.status.toLowerCase()))
        .length;
  }

  int get _komplainDibuatCount =>
      (_syncedFromApi && _remoteDashboard != null)
          ? _remoteDashboard!.dibuat
          : _countKomplainStatus((s) => s == 'dibuat' || s == 'baru');

  int get _komplainProsesCount =>
      (_syncedFromApi && _remoteDashboard != null)
          ? _remoteDashboard!.proses
          : _countKomplainStatus((s) => s == 'proses' || s == 'diproses');

  int get _komplainPendingCount =>
      (_syncedFromApi && _remoteDashboard != null)
          ? _remoteDashboard!.pending
          : _countKomplainStatus((s) => s == 'pending' || s == 'menunggu');

  int get _komplainMenungguUlasanCount =>
      (_syncedFromApi && _remoteDashboard != null)
          ? _remoteDashboard!.menungguUlasan
          : _countKomplainStatus(
              (s) => s == 'selesai tl' || s == 'menunggu ulasan',
            );

  int get _komplainSelesaiCount =>
      (_syncedFromApi && _remoteDashboard != null)
          ? _remoteDashboard!.selesai
          : _countKomplainStatus((s) => s == 'selesai');

  int get _komplainTotalPeriodeCount =>
      (_syncedFromApi && _remoteDashboard != null)
          ? _remoteDashboard!.total
          : _komplainInAppliedMonth.length;

  List<_TechnicianPerfRow> get _technicianPerformanceRows {
    if (_syncedFromApi && _remoteDashboard != null) {
      return _remoteDashboard!.teknisiPerforma.map((row) {
        final ratingRaw = row['rating_rata_rata'];
        final rating = ratingRaw == null
            ? null
            : double.tryParse(ratingRaw.toString());
        return _TechnicianPerfRow(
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

    final grouped = <String, List<_AdminTicket>>{};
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
      return _TechnicianPerfRow(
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

  List<_AdminTicket> get _filteredTickets {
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
                    tileColor:
                        isSelected ? accent.withValues(alpha: 0.12) : null,
                    title: Text(
                      unit,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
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

  Future<void> _showTindakLanjutSheet(_AdminTicket ticket) async {
    final result = await showGlassBottomSheet<_TindakLanjutResult>(
      context: context,
      builder: (_) => _TindakLanjutSheet(
        ticket: ticket,
        statusOptions: _statusOptions,
        daftarTeknisi: _daftarTeknisi,
        prioritasOptions: _prioritasOptions,
      ),
    );

    if (result != null && mounted) {
      LiquidHaptics.confirm();
      setState(() {
        ticket.status = result.status;
        ticket.teknisi = result.teknisi;
        ticket.prioritas = result.prioritas;
        ticket.logs.insert(
          0,
          _AdminLogEntry(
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
    }
  }

  Future<void> _showDetailHistoriDialog(_AdminTicket ticket) async {
    final Future<TicketDetail?> remoteDetailFuture = () async {
      try {
        if (ticket.jenis == 'Permintaan') {
          return await ApiService.instance.getPermintaanStatus(ticket.ticketNo);
        }
        return await ApiService.instance.getKomplainStatus(ticket.ticketNo);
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
                      final st = item['status'] ??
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
    final months = List<DateTime>.generate(
      12,
      (i) => DateTime(2026, i + 1),
    );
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
                  final isSelected = m.year == _draftMonth.year &&
                      m.month == _draftMonth.month;
                  return ListTile(
                    minTileHeight: 50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor:
                        isSelected ? accent.withValues(alpha: 0.12) : null,
                    title: Text(
                      _formatMonthYear(m),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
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
      _activeSection = _AdminSection.listPermintaan;
      _currentTabIndex = 1;
      _isNavVisible = true;
    });
  }

  void _selectSection(_AdminSection section) {
    LiquidHaptics.selection();
    setState(() {
      _activeSection = section;
      _currentTabIndex = switch (section) {
        _AdminSection.dashboardKomplain || _AdminSection.laporanKomplain => 0,
        _AdminSection.listPermintaan => 1,
        _AdminSection.monitoringSmart || _AdminSection.monitoringSerenic => 2,
        _AdminSection.masterUser || _AdminSection.masterAplikasi => 3,
      };
      _isNavVisible = true;
    });
    _loadSectionData(section);
  }

  Future<void> _loadSectionData(_AdminSection section) async {
    if (section == _AdminSection.monitoringSmart) {
      if (mounted) setState(() => _isLoadingSectionData = true);
      try {
        final data = await ApiService.instance.getAdminMonitoringSmart();
        if (!mounted) return;
        setState(() {
          _remoteMonitoringSmart = data;
          _isLoadingSectionData = false;
        });
      } catch (_) {
        if (mounted) setState(() => _isLoadingSectionData = false);
      }
    } else if (section == _AdminSection.monitoringSerenic) {
      try {
        final list = await ApiService.instance.getAdminSerenicUnsentEncounters();
        if (mounted) setState(() => _remoteSerenicEncounters = list);
      } catch (_) {}
    } else if (section == _AdminSection.masterUser) {
      try {
        final users = await ApiService.instance.getAdminUsers();
        if (mounted) setState(() => _remoteUsers = users);
      } catch (_) {}
    } else if (section == _AdminSection.masterAplikasi) {
      try {
        final apps = await ApiService.instance.getAdminAplikasi();
        if (mounted) setState(() => _remoteAplikasi = apps);
      } catch (_) {}
    }
  }

  Future<void> _handleCancelSmartQuery(String mode, String label) async {
    LiquidHaptics.tap();
    try {
      final res = await ApiService.instance.cancelAdminMonitoringSmartQuery(
        mode: mode,
      );
      if (!mounted) return;
      final count = res['canceled_count'] ?? 0;
      showGlassSnackBar(
        context,
        message: '$label selesai ($count query dibatalkan).',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      _loadSectionData(_AdminSection.monitoringSmart);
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
      await ApiService.instance.sendAdminSerenicAction(action);
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: '$label berhasil diproses oleh server.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      _loadSectionData(_AdminSection.monitoringSerenic);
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

  Future<void> _showAdminMenuSheet() async {
    bool expandDashboard = _activeSection != _AdminSection.masterUser &&
        _activeSection != _AdminSection.masterAplikasi;
    bool expandMaster = !expandDashboard;

    final picked = await showGlassBottomSheet<_AdminSection>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final accent = DashboardV2Tokens.primaryIcon(ctx);
            final primaryText = DashboardV2Tokens.primaryText(ctx);
            final subtitleText = DashboardV2Tokens.subtitleText(ctx);

            Widget menuTile({
              required String title,
              required _AdminSection section,
            }) {
              final selected = _activeSection == section;
              return ListTile(
                dense: true,
                minTileHeight: 48,
                contentPadding: const EdgeInsets.only(left: 28, right: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: selected ? accent.withValues(alpha: 0.12) : null,
                leading: Icon(
                  Icons.circle,
                  size: 7,
                  color: selected ? accent : subtitleText,
                ),
                title: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? accent : primaryText,
                  ),
                ),
                trailing: selected
                    ? Icon(Icons.check_rounded, size: 18, color: accent)
                    : null,
                onTap: () => Navigator.pop(ctx, section),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Menu Admin',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: primaryText,
                              ),
                            ),
                            Text(
                              widget.adminName,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        icon: Icon(Icons.close_rounded, color: primaryText),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Dropdown 1: Dashboard
                  ListTile(
                    minTileHeight: 48,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(Icons.speed_rounded, color: accent),
                    title: Text(
                      'Dashboard',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    trailing: Icon(
                      expandDashboard
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: subtitleText,
                    ),
                    onTap: () => setSheetState(
                      () => expandDashboard = !expandDashboard,
                    ),
                  ),
                  if (expandDashboard) ...[
                    menuTile(
                      title: 'Dashboard Komplain',
                      section: _AdminSection.dashboardKomplain,
                    ),
                    menuTile(
                      title: 'List Permintaan',
                      section: _AdminSection.listPermintaan,
                    ),
                    menuTile(
                      title: 'Monitoring Smart',
                      section: _AdminSection.monitoringSmart,
                    ),
                    menuTile(
                      title: 'Monitoring Serenic',
                      section: _AdminSection.monitoringSerenic,
                    ),
                    menuTile(
                      title: 'Laporan Komplain',
                      section: _AdminSection.laporanKomplain,
                    ),
                  ],

                  const SizedBox(height: 4),

                  // Dropdown 2: Master
                  ListTile(
                    minTileHeight: 48,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Icon(Icons.menu_book_rounded, color: accent),
                    title: Text(
                      'Master',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    trailing: Icon(
                      expandMaster
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: subtitleText,
                    ),
                    onTap: () =>
                        setSheetState(() => expandMaster = !expandMaster),
                  ),
                  if (expandMaster) ...[
                    menuTile(
                      title: 'User',
                      section: _AdminSection.masterUser,
                    ),
                    menuTile(
                      title: 'Aplikasi SIMRS',
                      section: _AdminSection.masterAplikasi,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      _selectSection(picked);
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
      _AdminSection.dashboardKomplain => 'Dashboard Komplain',
      _AdminSection.listPermintaan => 'List Permintaan',
      _AdminSection.monitoringSmart => 'Monitoring Smart',
      _AdminSection.monitoringSerenic => 'Monitoring Serenic',
      _AdminSection.laporanKomplain => 'Laporan Komplain',
      _AdminSection.masterUser => 'Master User',
      _AdminSection.masterAplikasi => 'Aplikasi SIMRS',
    };

    final isMasterGroup = _activeSection == _AdminSection.masterUser ||
        _activeSection == _AdminSection.masterAplikasi;

    final quickSubmenus = isMasterGroup
        ? const [
            ('User', _AdminSection.masterUser),
            ('Aplikasi SIMRS', _AdminSection.masterAplikasi),
          ]
        : const [
            ('Dashboard Komplain', _AdminSection.dashboardKomplain),
            ('List Permintaan', _AdminSection.listPermintaan),
            ('Monitoring Smart', _AdminSection.monitoringSmart),
            ('Monitoring Serenic', _AdminSection.monitoringSerenic),
            ('Laporan Komplain', _AdminSection.laporanKomplain),
          ];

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
              _selectSection(_AdminSection.dashboardKomplain);
              break;
            case 1:
              _selectSection(_AdminSection.listPermintaan);
              break;
            case 2:
              _selectSection(_AdminSection.monitoringSmart);
              break;
            case 3:
              _selectSection(_AdminSection.masterUser);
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
                                    return const SizedBox(width: 80, height: 36);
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
                            tooltip: 'Menu Admin',
                            semanticLabel: 'Menu Admin',
                            onTap: _showAdminMenuSheet,
                            child: Center(
                              child: Icon(
                                Icons.menu_rounded,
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
                            onTap: () {
                              LiquidHaptics.tap();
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

                  const SizedBox(height: 12),

                  // Strip Submenu Cepat (selaras dengan dropdown Dashboard & Master di web)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: quickSubmenus.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GlassChip(
                            label: entry.$1,
                            selected: _activeSection == entry.$2,
                            onSelected: (_) => _selectSection(entry.$2),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  if (_activeSection == _AdminSection.dashboardKomplain)
                    ..._buildDashboardKomplainTab(context, isDark)
                  else if (_activeSection == _AdminSection.listPermintaan)
                    ..._buildTicketsTab(context, isDark, filtered)
                  else if (_activeSection == _AdminSection.monitoringSmart)
                    ..._buildMonitoringSmartSection(context, isDark)
                  else if (_activeSection == _AdminSection.monitoringSerenic)
                    ..._buildMonitoringSerenicSection(context, isDark)
                  else if (_activeSection == _AdminSection.laporanKomplain)
                    ..._buildLaporanKomplainSection(context, isDark)
                  else if (_activeSection == _AdminSection.masterUser)
                    ..._buildMasterTab(context, isDark)
                  else
                    ..._buildMasterAplikasiSection(context, isDark),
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
                  children: [
                    picker,
                    const SizedBox(height: 10),
                    applyBtn,
                  ],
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
    required List<_TechnicianPerfRow> rows,
  }) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bar_chart_rounded, color: accent, size: 20),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Performa Teknisi - $bulanLabel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'Data berdasarkan komplain dengan status Selesai',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 36,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada data komplain selesai pada bulan ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ],
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 46,
                dataRowMinHeight: 46,
                dataRowMaxHeight: 56,
                columnSpacing: 18,
                horizontalMargin: 8,
                headingTextStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
                dataTextStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: DashboardV2Tokens.primaryText(context),
                ),
                columns: const [
                  DataColumn(label: Text('No')),
                  DataColumn(label: Text('Nama Teknisi')),
                  DataColumn(label: Text('Total Selesai'), numeric: true),
                  DataColumn(label: Text('Rating Rata-rata'), numeric: true),
                  DataColumn(label: Text('Jumlah Ulasan'), numeric: true),
                  DataColumn(label: Text('Proses < 15 Menit'), numeric: true),
                  DataColumn(label: Text('Proses ≥ 15 Menit'), numeric: true),
                  DataColumn(label: Text('Selesai < 30 Menit'), numeric: true),
                  DataColumn(label: Text('Selesai ≥ 30 Menit'), numeric: true),
                ],
                rows: List.generate(rows.length, (index) {
                  final row = rows[index];
                  return DataRow(
                    cells: [
                      DataCell(Text('${index + 1}')),
                      DataCell(
                        Text(
                          row.namaTeknisi,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text('${row.totalSelesai}')),
                      DataCell(
                        Text(
                          row.ratingRataRata == null
                              ? '-'
                              : row.ratingRataRata!.toStringAsFixed(1),
                        ),
                      ),
                      DataCell(Text('${row.jumlahUlasan}')),
                      DataCell(Text('${row.prosesUnder15}')),
                      DataCell(Text('${row.prosesOverEq15}')),
                      DataCell(Text('${row.selesaiUnder30}')),
                      DataCell(Text('${row.selesaiOverEq30}')),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildTicketsTab(
    BuildContext context,
    bool isDark,
    List<_AdminTicket> filtered,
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
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    'Semua Status',
                    ..._statusOptions,
                  ].map((st) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassChip(
                        label: st,
                        selected: _selectedStatusFilter == st,
                        onSelected: (_) {
                          setState(() => _selectedStatusFilter = st);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  GlassChip(
                    label: _selectedUnitFilter,
                    icon: Icons.apartment_rounded,
                    selected: _selectedUnitFilter != 'Semua Unit',
                    onSelected: (_) => _showUnitFilterSheet(),
                  ),
                  if (_selectedStatusFilter != 'Semua Status' ||
                      _selectedUnitFilter != 'Semua Unit' ||
                      _searchController.text.isNotEmpty)
                    TextButton.icon(
                      onPressed: _resetFilters,
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: const Text('Reset Filter'),
                    ),
                ],
              ),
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

  List<Widget> _buildMonitoringSmartSection(BuildContext context, bool isDark) {
    final nowLabel = _formatNowTime();
    final appsMap = Map<String, dynamic>.from(
      _remoteMonitoringSmart?['apps'] as Map? ?? const {},
    );
    final dbMap = Map<String, dynamic>.from(
      _remoteMonitoringSmart?['database'] as Map? ?? const {},
    );

    ({
      String title,
      String? tag,
      bool isOk,
      String statusCode,
      String latency,
      String checkedAt,
    }) parseApp(
      String key,
      String title, {
      String? tag,
      required String fallbackLatency,
    }) {
      final raw = appsMap[key];
      if (raw is Map) {
        final isOk = raw['is_ok'] == true;
        final code = raw['status_code']?.toString() ?? '-';
        final lat = raw['latency_ms'] != null ? '${raw['latency_ms']} ms' : '-';
        final checked = raw['checked_at']?.toString() ?? nowLabel;
        return (
          title: title,
          tag: tag,
          isOk: isOk,
          statusCode: code,
          latency: lat,
          checkedAt: checked,
        );
      }
      return (
        title: title,
        tag: tag,
        isOk: true,
        statusCode: '200',
        latency: fallbackLatency,
        checkedAt: nowLabel,
      );
    }

    final services = [
      parseApp(
        'smartV1',
        'Monitoring SmartV1',
        tag: 'Apache',
        fallbackLatency: '1310 ms',
      ),
      parseApp('daftarOnline', 'Monitoring DATOL', fallbackLatency: '874 ms'),
      parseApp('monitoringJavaP', 'Monitoring Java(P)', fallbackLatency: '14 ms'),
      parseApp('monitoringJavaS', 'Monitoring Java(S)', fallbackLatency: '10 ms'),
    ];

    final dbOk = dbMap.isEmpty ? true : (dbMap['ok'] == true);
    final dbLastUpdated = dbMap['last_updated']?.toString() ?? nowLabel;
    final dbActiveTotal = dbMap['active_total']?.toString() ?? '0';
    final dbOver2Min = dbMap['active_over_2min']?.toString() ?? '0';

    return [
      if (_isLoadingSectionData)
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: LinearProgressIndicator(minHeight: 3),
        ),
      // 4 Kartu Monitoring Layanan (grid 2 kolom responsif)
      LiquidStaggeredEntrance(
        index: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoCols = constraints.maxWidth >= 300;
            final cardWidth = twoCols
                ? (constraints.maxWidth - 10) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: services.map((svc) {
                final badgeBg = svc.isOk
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEE2E2);
                final badgeFg = svc.isOk
                    ? const Color(0xFF15803D)
                    : const Color(0xFFB91C1C);

                return SizedBox(
                  width: cardWidth,
                  child: GlassSurface(
                    variant: GlassSurfaceVariant.frosted,
                    tier: GlassSurfaceTier.simulated,
                    borderRadius: BorderRadius.circular(22),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          svc.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                        if (svc.tag != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              svc.tag!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                svc.isOk
                                    ? Icons.check_circle_rounded
                                    : Icons.error_rounded,
                                size: 17,
                                color: badgeFg,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    svc.isOk ? 'SEHAT' : 'GANGGUAN',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: badgeFg,
                                    ),
                                  ),
                                  Text(
                                    'Last check: ${svc.checkedAt}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: DashboardV2Tokens.subtitleText(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          color: (isDark
                                  ? Colors.white
                                  : DashboardV2Tokens.textPrimary)
                              .withValues(alpha: 0.08),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Status Code',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                            Text(
                              svc.statusCode,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Latency',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                            Text(
                              svc.latency,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),

      const SizedBox(height: 16),

      // Kartu Monitoring Database SMART (BackdropFilter aktif #1/2)
      LiquidStaggeredEntrance(
        index: 2,
        child: GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.standard,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.storage_rounded,
                    size: 20,
                    color: DashboardV2Tokens.primaryIcon(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Monitoring Database SMART',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildDbMetricTile(
                context,
                isDark: isDark,
                title: 'Cek Status',
                subtitle: 'Terakhir update: $dbLastUpdated',
                value: dbOk ? 'Normal' : 'Offline',
              ),
              const SizedBox(height: 8),
              _buildDbMetricTile(
                context,
                isDark: isDark,
                title: 'Total Koneksi Active',
                subtitle: 'Koneksi aktif PostgreSQL SMART',
                value: dbActiveTotal,
              ),
              const SizedBox(height: 8),
              _buildDbMetricTile(
                context,
                isDark: isDark,
                title: 'Query berjalan diatas 2 menit',
                subtitle: 'Long-running query terdeteksi',
                value: dbOver2Min,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    label: 'Cancel All Query > 1 Menit',
                    onPressed: () => _handleCancelSmartQuery(
                      'over_1min',
                      'Cancel All Query > 1 Menit',
                    ),
                  ),
                  GlassButton(
                    variant: GlassButtonVariant.glass,
                    label: 'Cancel All Query > 2 Menit',
                    onPressed: () => _handleCancelSmartQuery(
                      'over_2min',
                      'Cancel All Query > 2 Menit',
                    ),
                  ),
                  GlassButton(
                    variant: GlassButtonVariant.destructive,
                    label: 'Cancel All',
                    onPressed: () =>
                        _handleCancelSmartQuery('all', 'Cancel All Query'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _buildDbMetricTile(
    BuildContext context, {
    required bool isDark,
    required String title,
    required String subtitle,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (isDark ? Colors.white : DashboardV2Tokens.iconPrimary)
              .withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: DashboardV2Tokens.primaryIcon(context),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMonitoringSerenicSection(
    BuildContext context,
    bool isDark,
  ) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    return [
      LiquidStaggeredEntrance(
        index: 1,
        child: GlassSurface(
          variant: GlassSurfaceVariant.tinted,
          tier: GlassSurfaceTier.premium,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(18),
          child: const Row(
            children: [
              Icon(Icons.sync_alt_rounded, color: Colors.white, size: 28),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monitoring Integrasi Serenic',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Pantau antrean Encounter (Prerequisites, New Encounter, Completed Encounter).',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DashboardV2Tokens.tintedSubtitle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      LiquidStaggeredEntrance(
        index: 2,
        child: GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.standard,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Aksi Sinkronisasi Encounter',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.send_rounded,
                    label: 'Kirim Prerequisites',
                    onPressed: () => _handleSerenicSend(
                      'prerequisites',
                      'Serenic Prerequisites',
                    ),
                  ),
                  GlassButton(
                    variant: GlassButtonVariant.glass,
                    icon: Icons.add_task_rounded,
                    label: 'New Encounter',
                    onPressed: () => _handleSerenicSend(
                      'new-ecounter',
                      'Serenic New Encounter',
                    ),
                  ),
                  GlassButton(
                    variant: GlassButtonVariant.glass,
                    icon: Icons.task_alt_rounded,
                    label: 'Completed Encounter',
                    onPressed: () => _handleSerenicSend(
                      'completed-ecounter',
                      'Serenic Completed Encounter',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _remoteSerenicEncounters.isEmpty
                          ? 'Belum ada antrean unsent encounter hari ini.'
                          : '${_remoteSerenicEncounters.length} antrean unsent encounter siap dikirim.',
                      style: TextStyle(
                        fontSize: 12,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildLaporanKomplainSection(BuildContext context, bool isDark) {
    final bulanLabel = _formatMonthYear(_appliedMonth);
    final perfRows = _technicianPerformanceRows;

    return [
      LiquidStaggeredEntrance(
        index: 1,
        child: _buildPeriodFilterCard(context, isDark),
      ),
      const SizedBox(height: 14),
      LiquidStaggeredEntrance(
        index: 2,
        child: GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Rekap Laporan Komplain — $bulanLabel',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GlassChip(
                    label: 'Total: $_komplainTotalPeriodeCount',
                    selected: true,
                  ),
                  GlassChip(
                    label: 'Selesai: $_komplainSelesaiCount',
                    selected: false,
                  ),
                  GlassChip(
                    label: 'Proses: $_komplainProsesCount',
                    selected: false,
                  ),
                  GlassChip(
                    label: 'Pending: $_komplainPendingCount',
                    selected: false,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      LiquidStaggeredEntrance(
        index: 3,
        child: _buildTechnicianPerformanceCard(
          context,
          isDark: isDark,
          bulanLabel: bulanLabel,
          rows: perfRows,
        ),
      ),
    ];
  }

  List<Widget> _buildMasterAplikasiSection(BuildContext context, bool isDark) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final apps = _remoteAplikasi.isNotEmpty
        ? _remoteAplikasi
            .map(
              (a) => (
                nama: a['nama_aplikasi']?.toString() ?? 'Aplikasi SIMRS',
                kategori: a['url']?.toString() ?? '-',
                status: 'Aktif',
              ),
            )
            .toList()
        : const [
            (
              nama: 'SIMRS SmartV1',
              kategori: 'Core Hospital System',
              status: 'Aktif',
            ),
            (
              nama: 'Portal Permintaan & Komplain IT',
              kategori: 'Helpdesk & Ticketing',
              status: 'Aktif',
            ),
            (
              nama: 'DATOL RSAB Harapan Kita',
              kategori: 'Data Online & Integrasi',
              status: 'Aktif',
            ),
            (
              nama: 'Serenic SatuSehat Bridge',
              kategori: 'Interoperabilitas Kemenkes',
              status: 'Aktif',
            ),
          ];

    return [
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
              Row(
                children: [
                  Icon(Icons.apps_rounded, color: accent, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Daftar Aplikasi SIMRS (${apps.length})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...apps.map(
                (app) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: (isDark
                                ? Colors.white
                                : DashboardV2Tokens.textPrimary)
                            .withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.web_asset_rounded, color: accent, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.nama,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: DashboardV2Tokens.primaryText(context),
                                ),
                              ),
                              Text(
                                app.kategori,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: DashboardV2Tokens.subtitleText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            app.status,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildMasterTab(BuildContext context, bool isDark) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final units = _unitFilterOptions.where((u) => u != 'Semua Unit').toList();
    final teknisiList = _remoteUsers.isNotEmpty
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

    return [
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
              Row(
                children: [
                  Icon(Icons.engineering_outlined, color: accent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Master Teknisi IT (${teknisiList.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...teknisiList.map(
                (tech) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 16,
                        color: accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tech,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      LiquidStaggeredEntrance(
        index: 2,
        child: GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(24),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.apartment_rounded, color: accent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Master Unit Kerja (${units.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: units
                    .map(
                      (u) => GlassChip(
                        label: u,
                        selected: false,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _buildTicketCard(_AdminTicket ticket) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isPermintaan = ticket.jenis == 'Permintaan';

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Jenis, Nomor Tiket, Prioritas, Status
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: (isPermintaan
                          ? DashboardV2Tokens.iconPrimary
                          : const Color(0xFF0D9488))
                      .withValues(alpha: isDark ? 0.25 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.jenis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPermintaan
                        ? accent
                        : (isDark
                            ? const Color(0xFF5EEAD4)
                            : const Color(0xFF0F766E)),
                  ),
                ),
              ),
              Text(
                '#${ticket.ticketNo}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _priorityBgColor(ticket.prioritas),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.prioritas,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _priorityTextColor(ticket.prioritas),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusBgColor(ticket.status),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _statusTextColor(ticket.status),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Judul & Keterangan
          Text(
            ticket.judul,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ticket.keterangan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: DashboardV2Tokens.subtitleText(context),
              height: 1.35,
            ),
          ),

          const SizedBox(height: 12),

          // Metadata pelapor, unit & teknisi
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _buildMetaChip(Icons.person_outline_rounded, ticket.pelapor),
              _buildMetaChip(Icons.apartment_rounded, ticket.unitKerja),
              _buildMetaChip(Icons.schedule_rounded, ticket.tanggal),
              _buildMetaChip(
                Icons.engineering_outlined,
                'Teknisi: ${ticket.teknisi ?? 'Belum Ditugaskan'}',
                highlighted: ticket.teknisi != null,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Tombol Aksi (responsif untuk skala teks 1.5x pada 360dp)
          LayoutBuilder(
            builder: (context, constraints) {
              final largeText =
                  MediaQuery.textScalerOf(context).scale(14) > 17.5;
              if (constraints.maxWidth < 300 || largeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.edit_note_rounded,
                      label: 'Tindak Lanjut',
                      onPressed: () => _showTindakLanjutSheet(ticket),
                    ),
                    const SizedBox(height: 8),
                    GlassButton(
                      variant: GlassButtonVariant.glass,
                      icon: Icons.history_rounded,
                      label: 'Detail & Histori',
                      onPressed: () => _showDetailHistoriDialog(ticket),
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.edit_note_rounded,
                      label: 'Tindak Lanjut',
                      onPressed: () => _showTindakLanjutSheet(ticket),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.glass,
                      icon: Icons.history_rounded,
                      label: 'Detail & Histori',
                      onPressed: () => _showDetailHistoriDialog(ticket),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(
    IconData icon,
    String text, {
    bool highlighted = false,
  }) {
    final color = highlighted
        ? DashboardV2Tokens.primaryIcon(context)
        : DashboardV2Tokens.subtitleText(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _TindakLanjutResult {
  final String status;
  final String? teknisi;
  final String prioritas;
  final String catatan;

  const _TindakLanjutResult({
    required this.status,
    required this.teknisi,
    required this.prioritas,
    required this.catatan,
  });
}

class _TindakLanjutSheet extends StatefulWidget {
  final _AdminTicket ticket;
  final List<String> statusOptions;
  final List<String> daftarTeknisi;
  final List<String> prioritasOptions;

  const _TindakLanjutSheet({
    required this.ticket,
    required this.statusOptions,
    required this.daftarTeknisi,
    required this.prioritasOptions,
  });

  @override
  State<_TindakLanjutSheet> createState() => _TindakLanjutSheetState();
}

class _TindakLanjutSheetState extends State<_TindakLanjutSheet> {
  late String _draftStatus;
  String? _draftTeknisi;
  late String _draftPrioritas;
  final TextEditingController _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _draftStatus = widget.statusOptions.contains(widget.ticket.status)
        ? widget.ticket.status
        : 'Proses';
    _draftTeknisi = widget.ticket.teknisi ?? widget.daftarTeknisi.first;
    _draftPrioritas = widget.ticket.prioritas;
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tindak Lanjut Tiket',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '#${widget.ticket.ticketNo} • ${widget.ticket.unitKerja}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                icon: Icon(
                  Icons.close_rounded,
                  color: DashboardV2Tokens.primaryText(context),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Ubah Status
          Text(
            'Ubah Status Tiket',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.statusOptions.map((st) {
              return GlassChip(
                label: st,
                selected: _draftStatus == st,
                onSelected: (_) => setState(() => _draftStatus = st),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Assign Teknisi
          Text(
            'Assign Teknisi IT',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.daftarTeknisi.map((tech) {
              return GlassChip(
                label: tech,
                icon: Icons.engineering_outlined,
                selected: _draftTeknisi == tech,
                onSelected: (_) => setState(() => _draftTeknisi = tech),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Prioritas
          Text(
            'Prioritas Tiket',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.prioritasOptions.map((prio) {
              return GlassChip(
                label: prio,
                selected: _draftPrioritas == prio,
                selectedColor: prio == 'Urgent'
                    ? LiquidGlassTokens.accentRed
                    : null,
                onSelected: (_) => setState(() => _draftPrioritas = prio),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Catatan pengerjaan
          Text(
            'Catatan Pengerjaan / Solusi',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          GlassTextFormField(
            controller: _catatanController,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Tulis catatan pemeriksaan atau solusi pengerjaan...',
              prefixIcon: Icon(
                Icons.note_alt_outlined,
                size: 20,
                color: accent,
              ),
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: GlassButton(
                  variant: GlassButtonVariant.glass,
                  onPressed: () => Navigator.pop(context),
                  label: 'Batal',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GlassButton(
                  variant: GlassButtonVariant.primary,
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () => Navigator.pop(
                    context,
                    _TindakLanjutResult(
                      status: _draftStatus,
                      teknisi: _draftTeknisi,
                      prioritas: _draftPrioritas,
                      catatan: _catatanController.text.trim(),
                    ),
                  ),
                  label: 'Simpan Tindak Lanjut',
                ),
              ),
            ],
          ),
          if (!isDark) const SizedBox(height: 4),
        ],
      ),
    );
  }
}
