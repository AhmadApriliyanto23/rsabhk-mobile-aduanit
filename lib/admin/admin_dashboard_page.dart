import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../auth/login.dart';
import '../core/ui/components/components.dart';
import '../core/ui/shell/glass_floating_nav_bar.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../services/api_service.dart';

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
    this.teknisi,
    this.prioritas = 'Normal',
    List<_AdminLogEntry>? logs,
  }) : logs = logs ?? [];

  final String ticketNo;
  final String jenis; // 'Permintaan' atau 'Komplain'
  final String unitKerja;
  final String pelapor;
  final String noTelepon;
  final String judul;
  final String keterangan;
  final String tanggal;
  String status;
  String? teknisi;
  String prioritas;
  final List<_AdminLogEntry> logs;
}

/// Panel Admin IT (Liquid Glass v2) untuk manajemen & tindak lanjut tiket
/// Permintaan maupun Komplain tanpa mengubah [ApiService].
class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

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

  final TextEditingController _searchController = TextEditingController();

  int _currentTabIndex = 0; // 0: Semua, 1: Permintaan, 2: Komplain, 3: Tindak Lanjut
  bool _isNavVisible = true;
  bool _logoPrecached = false;
  bool _isRefreshing = false;
  bool _syncedFromApi = false;
  String _selectedStatusFilter = 'Semua Status';
  String _selectedUnitFilter = 'Semua Unit';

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
      ]);

      final listResult = results[0] as KomplainListResult;
      final options = results[1] as FormOptions;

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

  bool _isNeedAction(String status) {
    final s = status.toLowerCase();
    return s == 'dibuat' || s == 'menunggu' || s == 'pending';
  }

  bool _isInProgress(String status) {
    final s = status.toLowerCase();
    return s == 'proses' || s == 'diproses';
  }

  bool _isDone(String status) {
    final s = status.toLowerCase();
    return s == 'selesai' || s == 'selesai tl';
  }

  int get _needActionCount =>
      _tickets.where((t) => _isNeedAction(t.status)).length;

  int get _inProgressCount =>
      _tickets.where((t) => _isInProgress(t.status)).length;

  int get _doneCount => _tickets.where((t) => _isDone(t.status)).length;

  int get _openFollowUpCount => _tickets.where((t) {
        final s = t.status.toLowerCase();
        return s != 'selesai' && s != 'batal';
      }).length;

  List<_AdminTicket> get _filteredTickets {
    final query = _searchController.text.trim().toLowerCase();

    return _tickets.where((ticket) {
      if (_currentTabIndex == 1 && ticket.jenis != 'Permintaan') return false;
      if (_currentTabIndex == 2 && ticket.jenis != 'Komplain') return false;
      if (_currentTabIndex == 3) {
        final s = ticket.status.toLowerCase();
        if (s == 'selesai' || s == 'batal') return false;
      }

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

  void _applyKpiFilter({required String statusFilter, int tabIndex = 0}) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentTabIndex = tabIndex;
      _selectedStatusFilter = statusFilter;
    });
  }

  void _resetFilters() {
    LiquidHaptics.selection();
    setState(() {
      _searchController.clear();
      _selectedStatusFilter = 'Semua Status';
      _selectedUnitFilter = 'Semua Unit';
      _currentTabIndex = 0;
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final filtered = _filteredTickets;

    final navItems = [
      const GlassNavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Semua',
      ),
      const GlassNavItem(
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
        label: 'Permintaan',
      ),
      const GlassNavItem(
        icon: Icons.build_circle_outlined,
        selectedIcon: Icons.build_circle_rounded,
        label: 'Komplain',
      ),
      GlassNavItem(
        icon: Icons.engineering_outlined,
        selectedIcon: Icons.engineering_rounded,
        label: 'Tindak Lanjut',
        badge: _openFollowUpCount > 0 ? '$_openFollowUpCount' : null,
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: GlassFloatingNavBar(
        items: navItems,
        currentIndex: _currentTabIndex,
        visible: _isNavVisible,
        onTap: (index) {
          setState(() {
            _currentTabIndex = index;
            _isNavVisible = true;
          });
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
                  // 1. Header Admin: Kapsul Logo + Muat Ulang + Keluar Admin
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: RepaintBoundary(
                          child: Container(
                            height: 56,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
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
                                  height: 38,
                                  cacheHeight: 114,
                                  fit: BoxFit.contain,
                                  semanticLabel:
                                      'Logo Kemenkes RSAB Harapan Kita',
                                  errorBuilder: (context, error, stackTrace) {
                                    return const SizedBox(width: 96, height: 38);
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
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
                          const SizedBox(width: 8),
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
                          ],
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          header: true,
                          child: Text(
                            'Manajemen & Tindak Lanjut',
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
                          'Kelola Tiket Permintaan & Komplain Layanan IT RSAB Harapan Kita',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.subheadingText(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 3. Tinted Hero KPI Summary Card (BackdropFilter aktif #1/3)
                  LiquidStaggeredEntrance(
                    index: 1,
                    child: GlassSurface(
                      variant: GlassSurfaceVariant.tinted,
                      tier: GlassSurfaceTier.premium,
                      borderRadius: BorderRadius.circular(28),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.analytics_outlined,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Ringkasan Antrean Tiket',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final tileWidth = (constraints.maxWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _buildKpiTile(
                                    width: tileWidth,
                                    label: 'Total Tiket',
                                    value: '${_tickets.length}',
                                    icon: Icons.inbox_rounded,
                                    selected:
                                        _selectedStatusFilter == 'Semua Status' &&
                                            _currentTabIndex == 0,
                                    onTap: () => _applyKpiFilter(
                                      statusFilter: 'Semua Status',
                                      tabIndex: 0,
                                    ),
                                  ),
                                  _buildKpiTile(
                                    width: tileWidth,
                                    label: 'Perlu Tindakan',
                                    value: '$_needActionCount',
                                    icon: Icons.pending_actions_rounded,
                                    selected:
                                        _selectedStatusFilter == 'Dibuat' ||
                                            _selectedStatusFilter == 'Pending',
                                    onTap: () => _applyKpiFilter(
                                      statusFilter: 'Dibuat',
                                      tabIndex: 0,
                                    ),
                                  ),
                                  _buildKpiTile(
                                    width: tileWidth,
                                    label: 'Diproses',
                                    value: '$_inProgressCount',
                                    icon: Icons.engineering_rounded,
                                    selected: _selectedStatusFilter == 'Proses',
                                    onTap: () => _applyKpiFilter(
                                      statusFilter: 'Proses',
                                      tabIndex: 0,
                                    ),
                                  ),
                                  _buildKpiTile(
                                    width: tileWidth,
                                    label: 'Selesai',
                                    value: '$_doneCount',
                                    icon: Icons.task_alt_rounded,
                                    selected:
                                        _selectedStatusFilter == 'Selesai',
                                    onTap: () => _applyKpiFilter(
                                      statusFilter: 'Selesai',
                                      tabIndex: 0,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Card Pencarian & Filter (BackdropFilter aktif #2/3)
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
                          GlassTextFormField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText:
                                  'Cari tiket, pelapor, unit, atau teknisi...',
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
                                        setState(
                                          () => _searchController.clear(),
                                        );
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
                                  _searchController.text.isNotEmpty ||
                                  _currentTabIndex != 0)
                                TextButton.icon(
                                  onPressed: _resetFilters,
                                  icon: const Icon(
                                    Icons.restart_alt_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Reset Filter'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 5. Judul Daftar Tiket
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

                  // 6. Daftar Tiket / Skeleton / Empty State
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
                                      color: DashboardV2Tokens.primaryIcon(
                                        context,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Tidak ada tiket sesuai filter',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: DashboardV2Tokens.primaryText(
                                          context,
                                        ),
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
                                key: ValueKey(
                                  'admin-list-$_currentTabIndex-${filtered.length}',
                                ),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKpiTile({
    required double width,
    required String label,
    required String value,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: width,
      child: LiquidTapScale(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 74),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: selected ? 0.28 : 0.15),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: selected ? 0.85 : 0.30),
                width: selected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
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
      ),
    );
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
