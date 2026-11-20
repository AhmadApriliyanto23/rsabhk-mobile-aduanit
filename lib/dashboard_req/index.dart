import 'dart:async';

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../core/ui/components/components.dart';
import '../core/ui/glass/liquid_glass_surface.dart';
import '../core/ui/shell/glass_app_bar.dart';
import '../core/ui/shell/glass_scaffold.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../services/api_service.dart';
import '../req_komplain/form.dart';

class DashboardReqPage extends StatefulWidget {
  const DashboardReqPage({super.key});

  @override
  State<DashboardReqPage> createState() => _DashboardReqPageState();
}

class _DashboardReqPageState extends State<DashboardReqPage> {
  final TextEditingController namaController = TextEditingController();
  DateTime? tanggalAwal;
  DateTime? tanggalAkhir;
  String? selectedStatus;
  String? selectedRuangan;
  final List<Map<String, dynamic>> _apiStatuses = [];
  List<String>? _apiRuangans;
  bool _isLoadingTickets = true;
  String? _optionsError;
  String? _ticketError;
  Timer? _filterDebounce;

  final List<String> listStatus = [
    'Dibuat',
    'Proses',
    'Pending',
    'Beri Ulasan',
    'Batal',
    'Selesai TL',
    'Selesai',
  ];

  final List<String> listRuangan = [
    'Semua Ruangan',
    'Ruang Tanjung',
    'Ruang Teratai',
    'Ruang Widuri',
    'Laboratorium',
    'FarmasiKlinik Terpadu Laktasi',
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
    'g IBS - Post Anesthesia Care Unit (PACU)',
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

  List<Map<String, dynamic>> displayedTiketList = [];
  bool isSortedAscending = true;

  @override
  void initState() {
    super.initState();
    _loadRemoteData();
  }

  @override
  void dispose() {
    _filterDebounce?.cancel();
    namaController.dispose();
    super.dispose();
  }

  void _scheduleFilter() {
    _filterDebounce?.cancel();
    _filterDebounce = Timer(
      const Duration(milliseconds: 400),
      () => applyFilter(),
    );
  }

  Future<void> _loadRemoteData() async {
    try {
      final options = await ApiService.instance.getOptions();
      if (mounted) {
        setState(() {
          _apiStatuses
            ..clear()
            ..addAll(options.statuses);
          _apiRuangans = options.ruangans;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _optionsError = e.message);
    } catch (e) {
      if (mounted) setState(() => _optionsError = 'Gagal memuat pilihan: $e');
    }

    await applyFilter(showError: false);
  }

  Future<void> applyFilter({bool showError = true}) async {
    if (!mounted) return;
    final queryNama = namaController.text.trim().toLowerCase();
    final selectedStatusId = _statusIdFor(selectedStatus);
    final dateStart = tanggalAwal == null ? null : _apiDate(tanggalAwal!);
    final dateEnd = tanggalAkhir == null ? null : _apiDate(tanggalAkhir!);

    setState(() {
      _isLoadingTickets = true;
    });
    try {
      final result = await ApiService.instance.getKomplainList(
        search: queryNama.isEmpty ? null : queryNama,
        statusId: selectedStatusId,
        unitKerja: selectedRuangan == null || selectedRuangan == 'Semua Ruangan'
            ? null
            : selectedRuangan,
        tanggalAwal: dateStart,
        tanggalAkhir: dateEnd,
        page: 1,
        perPage: 50,
      );
      final items = result.items.map(_toTableItem).toList();
      if (!mounted) return;
      setState(() {
        displayedTiketList = items;
        _ticketError = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _ticketError = e.message);
      if (showError) {
        showGlassSnackBar(
          context,
          message: e.message,
          icon: Icons.error_outline_rounded,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _ticketError = 'Gagal memuat data komplain: $e');
      if (showError) {
        showGlassSnackBar(
          context,
          message: 'Gagal memuat data komplain: $e',
          icon: Icons.cloud_off_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingTickets = false);
    }
  }

  int? _statusIdFor(String? label) {
    if (label == null || label == 'Semua Status') return null;
    for (final status in _apiStatuses) {
      final name = _value(status, const ['name', 'nama', 'label', 'status']);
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

  String _value(
    Map<String, dynamic> item,
    List<String> keys, [
    String fallback = '-',
  ]) {
    for (final key in keys) {
      final value = item[key];
      if (value is Map) {
        final nested = value['name'] ?? value['nama'] ?? value['label'];
        if (nested != null && nested.toString().isNotEmpty) {
          return nested.toString();
        }
      } else if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }
    return fallback;
  }

  Map<String, dynamic> _toTableItem(KomplainItem item) {
    final raw = item.raw;
    final dateValue = _value(raw, const [
      'created_at',
      'tanggal',
      'tanggal_dibuat',
    ], '');
    return {
      'noTiket': _value(raw, const ['ticket_no', 'no_tiket', 'ticketNo']),
      'namaPengusul': _value(raw, const [
        'pic_internal',
        'pic_eksternal',
        'pic',
        'nama_pengusul',
      ]),
      'ruangan': _value(raw, const [
        'unit_kerja_internal',
        'lokasi_external',
        'unit_kerja',
        'ruangan',
      ]),
      'kategori': _value(raw, const ['permintaan', 'kategori']),
      'kerusakan': _value(raw, const ['kerusakan', 'judul_kerusakan']),
      'teknisi': _value(raw, const ['teknisi', 'nama_teknisi']),
      'status': _value(raw, const ['status', 'status_name', 'nama_status']),
      'tanggal': DateTime.tryParse(dateValue),
      'keterangan': item.keterangan,
    };
  }

  Future<void> resetFilter() async {
    setState(() {
      namaController.clear();
      tanggalAwal = null;
      tanggalAkhir = null;
      selectedStatus = null;
      selectedRuangan = null;
    });
    await applyFilter();
  }

  String formatDate(DateTime? dt) {
    if (dt == null) return 'mm/dd/yyyy';
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$m/$d/${dt.year}';
  }

  Future<void> pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (tanggalAwal ?? DateTime.now())
          : (tanggalAkhir ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: LiquidGlassTokens.primaryBlue,
              onPrimary: Colors.white,
              onSurface: Color(0xFF1E293B),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          tanggalAwal = picked;
        } else {
          tanggalAkhir = picked;
        }
      });
    }
  }

  Color getStatusBgColor(String status) {
    switch (status) {
      case 'Selesai':
        return const Color(0xFFDCFCE7);
      case 'Diproses':
      case 'Proses':
        return const Color(0xFFE0F2FE);
      case 'Menunggu':
      case 'Dibuat':
        return const Color(0xFFFEF3C7);
      case 'Ditolak':
      case 'Batal':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color getStatusTextColor(String status) {
    switch (status) {
      case 'Selesai':
        return const Color(0xFF15803D); // WCAG AA >= 4.5:1 on #DCFCE7
      case 'Diproses':
      case 'Proses':
        return const Color(0xFF0369A1); // WCAG AA >= 4.5:1 on #E0F2FE
      case 'Menunggu':
      case 'Dibuat':
        return const Color(0xFF92400E); // WCAG AA >= 4.5:1 on #FEF3C7
      case 'Ditolak':
      case 'Batal':
        return const Color(0xFFB91C1C); // WCAG AA >= 4.5:1 on #FEE2E2
      default:
        return const Color(0xFF334155); // WCAG AA >= 4.5:1 on #F1F5F9
    }
  }

  void showDetailDialog(Map<String, dynamic> item) {
    final detailFuture = ApiService.instance.getKomplainStatus(
      item['noTiket'].toString(),
    );
    showGlassDialog(
      context: context,
      title: Text(item['noTiket'].toString()),
      content: FutureBuilder<TicketDetail>(
        future: detailFuture,
        builder: (context, snapshot) {
          final detail = snapshot.data?.detail ?? {};
          String read(List<String> keys, String fallback) {
            for (final key in keys) {
              final value = detail[key];
              if (value != null && value.toString().isNotEmpty) {
                if (value is Map) {
                  final nested =
                      value['name'] ?? value['nama'] ?? value['label'];
                  if (nested != null) return nested.toString();
                } else {
                  return value.toString();
                }
              }
            }
            return fallback;
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 120,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.hasError) {
            return Text('Gagal memuat detail tiket: ${snapshot.error}');
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                buildDetailRow(
                  'Nama Pengusul',
                  read(const [
                    'pic_internal',
                    'pic_eksternal',
                    'pic',
                  ], item['namaPengusul'].toString()),
                ),
                buildDetailRow(
                  'Ruangan',
                  read(const [
                    'unit_kerja_internal',
                    'lokasi_external',
                    'unit_kerja',
                  ], item['ruangan'].toString()),
                ),
                buildDetailRow(
                  'Kategori Komplain',
                  read(const [
                    'permintaan',
                    'kategori',
                  ], item['kategori'].toString()),
                ),
                buildDetailRow(
                  'Kerusakan',
                  read(const [
                    'kerusakan',
                  ], item['kerusakan'].toString()),
                ),
                buildDetailRow(
                  'Teknisi',
                  read(const [
                    'teknisi',
                    'nama_teknisi',
                  ], item['teknisi'].toString()),
                ),
                buildDetailRow(
                  'Status',
                  read(const [
                    'status',
                    'status_name',
                    'nama_status',
                  ], item['status'].toString()),
                ),
                buildDetailRow(
                  'Tanggal Dibuat',
                  read(const [
                    'created_at',
                    'tanggal',
                  ], formatDate(item['tanggal'])),
                ),
                buildDetailRow(
                  'Keterangan',
                  read(const [
                    'keterangan',
                  ], item['keterangan'].toString()),
                ),
                if (snapshot.data?.history.isNotEmpty ?? false) ...[
                  const Divider(height: 24),
                  const Text(
                    'Histori Tiket',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  ...snapshot.data!.history.map((entry) {
                    final status = entry['status'] ??
                        entry['status_name'] ??
                        entry['nama_status'] ??
                        'Pembaruan';
                    final note = entry['keterangan'] ?? entry['catatan'] ?? '';
                    final date = entry['created_at'] ?? entry['tanggal'] ?? '';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        [status, date, note]
                            .where((value) => value.toString().isNotEmpty)
                            .join(' • '),
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
                ],
              ],
            ),
          );
        },
      ),
      actions: [
        GlassButton(
          onPressed: () => Navigator.pop(context),
          label: 'Tutup',
        ),
      ],
    );
  }

  Widget buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                fontSize: 11,
                color: LiquidGlassTokens.textSecondary(context),
              )),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Daftar Komplain IT'),
      ),
      body: SafeArea(
        child: RefreshIndicator.adaptive(
          onRefresh: () => applyFilter(),
          color: LiquidGlassTokens.primaryBlue,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Logo & Judul
                LiquidStaggeredEntrance(
                  index: 0,
                  child: buildHeaderLogo(),
                ),

                if (_optionsError != null || _ticketError != null) ...[
                  const SizedBox(height: 12),
                  GlassCard(
                    quality: GlassQuality.fallback,
                    borderColor: LiquidGlassTokens.accentRed.withValues(alpha: 0.35),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: LiquidGlassTokens.accentRed,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            [_optionsError, _ticketError]
                                .whereType<String>()
                                .join('\n'),
                            style: const TextStyle(
                              color: LiquidGlassTokens.accentRed,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          tooltip: 'Muat ulang',
                          onPressed: () {
                            LiquidHaptics.tap();
                            _loadRemoteData();
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Filter Card
                LiquidStaggeredEntrance(
                  index: 1,
                  child: buildFilterCard(),
                ),

                const SizedBox(height: 16),

                // Tabel Data Komplain
                LiquidStaggeredEntrance(
                  index: 2,
                  child: buildTableCard(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 1. Header Logo (aktif glass 2/3)
  Widget buildHeaderLogo() {
    return GlassCard(
      quality: GlassQuality.standard,
      padding: const EdgeInsets.all(20),
      borderRadius: LiquidGlassTokens.borderRadiusXl,
      child: Column(
        children: [
          Image.asset(
            'assets/icons/logo-fullname.png',
            height: 48,
            cacheHeight: 144,
            semanticLabel: 'Logo RSAB Harapan Kita',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Image.asset(
                'web/icons/logo-fullname.png',
                height: 48,
                cacheHeight: 144,
                semanticLabel: 'Logo RSAB Harapan Kita',
                fit: BoxFit.contain,
              );
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'Daftar Komplain IT',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sistem Pelaporan dan Monitoring Komplain IT',
            style: TextStyle(
              fontSize: 12,
              color: LiquidGlassTokens.textSecondary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // 2. Card Filter (aktif glass 3/3)
  Widget buildFilterCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final apiStatusNames = _apiStatuses
        .map(
          (status) =>
              _value(status, const ['name', 'nama', 'label', 'status'], ''),
        )
        .where((status) => status.isNotEmpty)
        .toSet()
        .toList();
    final statusOptions = apiStatusNames.isEmpty ? listStatus : apiStatusNames;
    final ruanganOptions = _apiRuangans == null
        ? listRuangan
        : ['Semua Ruangan', ..._apiRuangans!];

    return GlassCard(
      quality: GlassQuality.standard,
      padding: const EdgeInsets.all(20),
      borderRadius: LiquidGlassTokens.borderRadiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildFieldLabel('Nama Pengusul'),
          TextFormField(
            controller: namaController,
            decoration: inputDecoration(
              'Cari nama pengusul...',
              Icons.person_search_rounded,
            ),
            onChanged: (_) => _scheduleFilter(),
          ),

          const SizedBox(height: 14),

          // Filter Tanggal Awal & Tanggal Akhir (target sentuh >= 48dp)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildFieldLabel('Tanggal Awal'),
                    Semantics(
                      button: true,
                      label: 'Pilih Tanggal Awal',
                      child: InkWell(
                        onTap: () {
                          LiquidHaptics.selection();
                          pickDate(isStart: true);
                        },
                        borderRadius:
                            BorderRadius.circular(LiquidGlassTokens.radiusMd),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF131A29)
                                    .withValues(alpha: 0.72)
                                : Colors.white.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(
                              LiquidGlassTokens.radiusMd,
                            ),
                            border: Border.all(
                              color: (isDark
                                      ? Colors.white
                                      : const Color(0xFF64748B))
                                  .withValues(alpha: isDark ? 0.22 : 0.30),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  formatDate(tanggalAwal),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tanggalAwal == null
                                        ? LiquidGlassTokens.textMuted(context)
                                        : LiquidGlassTokens.textPrimary(
                                            context,
                                          ),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 16,
                                color: LiquidGlassTokens.primaryAccent(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildFieldLabel('Tanggal Akhir'),
                    Semantics(
                      button: true,
                      label: 'Pilih Tanggal Akhir',
                      child: InkWell(
                        onTap: () {
                          LiquidHaptics.selection();
                          pickDate(isStart: false);
                        },
                        borderRadius:
                            BorderRadius.circular(LiquidGlassTokens.radiusMd),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF131A29)
                                    .withValues(alpha: 0.72)
                                : Colors.white.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.circular(
                              LiquidGlassTokens.radiusMd,
                            ),
                            border: Border.all(
                              color: (isDark
                                      ? Colors.white
                                      : const Color(0xFF64748B))
                                  .withValues(alpha: isDark ? 0.22 : 0.30),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  formatDate(tanggalAkhir),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tanggalAkhir == null
                                        ? LiquidGlassTokens.textMuted(context)
                                        : LiquidGlassTokens.textPrimary(
                                            context,
                                          ),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 16,
                                color: LiquidGlassTokens.primaryAccent(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Filter Status & Unit Kerja (Ruangan)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildFieldLabel('Status'),
                    DropdownButtonFormField<String>(
                      initialValue: selectedStatus,
                      hint: Text(
                        'Pilih Status',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: LiquidGlassTokens.textMuted(context),
                        ),
                      ),
                      decoration: dropdownDecoration(),
                      isExpanded: true,
                      items: statusOptions.map((status) {
                        return DropdownMenuItem(
                          value: status,
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        LiquidHaptics.selection();
                        setState(() {
                          selectedStatus = val;
                        });
                        applyFilter();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildFieldLabel('Unit Kerja'),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRuangan,
                      hint: Text(
                        'Pilih Ruangan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: LiquidGlassTokens.textMuted(context),
                        ),
                      ),
                      decoration: dropdownDecoration(),
                      isExpanded: true,
                      items: ruanganOptions.map((ruangan) {
                        return DropdownMenuItem(
                          value: ruangan,
                          child: Text(
                            ruangan,
                            maxLines: 1,
                            style: const TextStyle(fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        LiquidHaptics.selection();
                        setState(() {
                          selectedRuangan = val;
                        });
                        applyFilter();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Tombol Filter: Cari, Reset, + Buat Baru (Wrap + min 48x48dp aman pada font besar)
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        LiquidHaptics.tap();
                        applyFilter();
                      },
                      icon: const Icon(Icons.search, size: 16),
                      label: const Text(
                        'Cari',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LiquidGlassTokens.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        LiquidHaptics.tap();
                        resetFilter();
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Reset',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    LiquidHaptics.tap();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const KomplainFormPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text(
                    '+ Buat Baru',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LiquidGlassTokens.accentGreenAccessible,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Card Tabel Komplain IT (permukaan solid agar teks tabel padat sangat tajam)
  Widget buildTableCard() {
    return GlassCard(
      quality: GlassQuality.fallback,
      borderRadius: LiquidGlassTokens.borderRadiusXl,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Data Komplain (${displayedTiketList.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swipe_rounded,
                      size: 14,
                      color: LiquidGlassTokens.textMuted(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Geser tabel >>',
                      style: TextStyle(
                        fontSize: 11,
                        color: LiquidGlassTokens.textMuted(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: Theme.of(context).dividerColor.withValues(alpha: 0.12),
          ),

          LiquidContentTransition(
            child: _isLoadingTickets
                ? Skeletonizer(
                    key: const ValueKey('dashboard-skeleton'),
                    enabled: true,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        horizontalMargin: 16,
                        columnSpacing: 18,
                        columns: const [
                          DataColumn(label: Text('Nomor Tiket')),
                          DataColumn(label: Text('Nama Pengusul')),
                          DataColumn(label: Text('Ruangan')),
                          DataColumn(label: Text('Kategori Komplain')),
                          DataColumn(label: Text('Kerusakan')),
                          DataColumn(label: Text('Teknisi')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Tanggal Dibuat')),
                          DataColumn(label: Text('Keterangan')),
                          DataColumn(label: Text('#')),
                        ],
                        rows: List.generate(4, (index) {
                          return const DataRow(
                            cells: [
                              DataCell(Text('TKT-2026-0001')),
                              DataCell(Text('Dr. John Doe')),
                              DataCell(Text('Ruang Teratai')),
                              DataCell(Text('Hardware')),
                              DataCell(Text('Printer tidak merespon')),
                              DataCell(Text('Teknisi IT')),
                              DataCell(Text('Proses')),
                              DataCell(Text('11/20/2026')),
                              DataCell(Text('Keterangan singkat')),
                              DataCell(
                                  Icon(Icons.remove_red_eye_outlined, size: 18)),
                            ],
                          );
                        }),
                      ),
                    ),
                  )
                : displayedTiketList.isEmpty
                    ? Padding(
                        key: const ValueKey('dashboard-empty'),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 40),
                        child: Center(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: LiquidGlassTokens.primaryBlue
                                      .withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.inbox_rounded,
                                  size: 36,
                                  color: LiquidGlassTokens.primaryBlue,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Tidak ada data komplain yang sesuai',
                                style: TextStyle(
                                  color: LiquidGlassTokens.textSecondary(context),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        key: const ValueKey('dashboard-table'),
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            Theme.of(context)
                                .colorScheme
                                .surface
                                .withValues(alpha: 0.3),
                          ),
                          headingTextStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          dataTextStyle: const TextStyle(
                            fontSize: 12,
                          ),
                          horizontalMargin: 16,
                          columnSpacing: 18,
                          sortColumnIndex: 0,
                          sortAscending: isSortedAscending,
                          columns: [
                            DataColumn(
                              label: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Nomor Tiket'),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_upward,
                                    size: 12,
                                    color: LiquidGlassTokens.primaryBlue,
                                  ),
                                ],
                              ),
                              onSort: (columnIndex, ascending) {
                                LiquidHaptics.selection();
                                setState(() {
                                  isSortedAscending = !isSortedAscending;
                                  displayedTiketList.sort((a, b) {
                                    return isSortedAscending
                                        ? (a['noTiket'] as String).compareTo(
                                            b['noTiket'] as String,
                                          )
                                        : (b['noTiket'] as String).compareTo(
                                            a['noTiket'] as String,
                                          );
                                  });
                                });
                              },
                            ),
                            const DataColumn(label: Text('Nama Pengusul')),
                            const DataColumn(label: Text('Ruangan')),
                            const DataColumn(label: Text('Kategori Komplain')),
                            const DataColumn(label: Text('Kerusakan')),
                            const DataColumn(label: Text('Teknisi')),
                            const DataColumn(label: Text('Status')),
                            const DataColumn(label: Text('Tanggal Dibuat')),
                            const DataColumn(label: Text('Keterangan')),
                            const DataColumn(label: Text('#')),
                          ],
                          rows: displayedTiketList.map((item) {
                            return DataRow(
                              cells: [
                                DataCell(
                                  Text(
                                    item['noTiket'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: LiquidGlassTokens.primaryBlue,
                                    ),
                                  ),
                                  onTap: () {
                                    LiquidHaptics.tap();
                                    showDetailDialog(item);
                                  },
                                ),
                                DataCell(Text(item['namaPengusul'])),
                                DataCell(Text(item['ruangan'])),
                                DataCell(Text(item['kategori'])),
                                DataCell(
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 160),
                                    child: Text(
                                      item['kerusakan'],
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(Text(item['teknisi'])),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: getStatusBgColor(item['status']),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      item['status'],
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color:
                                            getStatusTextColor(item['status']),
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(Text(formatDate(item['tanggal']))),
                                DataCell(
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 180),
                                    child: Text(
                                      item['keterangan'],
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_red_eye_rounded,
                                      size: 18,
                                      color: LiquidGlassTokens.primaryBlue,
                                    ),
                                    tooltip: 'Lihat Detail',
                                    onPressed: () {
                                      LiquidHaptics.tap();
                                      showDetailDialog(item);
                                    },
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: LiquidGlassTokens.textSecondary(context),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: LiquidGlassTokens.textMuted(context),
        fontSize: 12.5,
      ),
      prefixIcon: Icon(
        icon,
        size: 18,
        color: LiquidGlassTokens.primaryAccent(context),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      isDense: true,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.90),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: (isDark ? Colors.white : const Color(0xFF64748B))
              .withValues(alpha: isDark ? 0.22 : 0.30),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: (isDark ? Colors.white : const Color(0xFF64748B))
              .withValues(alpha: isDark ? 0.22 : 0.30),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: LiquidGlassTokens.primaryAccent(context),
          width: 1.5,
        ),
      ),
    );
  }

  InputDecoration dropdownDecoration() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.90),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: (isDark ? Colors.white : const Color(0xFF64748B))
              .withValues(alpha: isDark ? 0.22 : 0.30),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: (isDark ? Colors.white : const Color(0xFF64748B))
              .withValues(alpha: isDark ? 0.22 : 0.30),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: LiquidGlassTokens.primaryAccent(context),
          width: 1.5,
        ),
      ),
    );
  }
}
