import 'dart:async';

import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/services/api_service.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';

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

  List<Map<String, dynamic>> displayedTiketList = [];
  bool isSortedAscending = true;
  bool _logoPrecached = false;

  static const String _logoAsset = 'icons/logo-fullname.png';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logoPrecached) {
      _logoPrecached = true;
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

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

      // Sertakan tiket dari tabel `permintaans` (GET /api/v1/dashboard) agar
      // tiket yang baru disubmit lewat Form Permintaan IT juga tampil di sini.
      try {
        final dash = await ApiService.instance.getDashboard();
        final rawPermintaans = dash.raw['latest_permintaans'];
        if (rawPermintaans is List) {
          for (final entry in rawPermintaans) {
            if (entry is! Map) continue;
            final raw = Map<String, dynamic>.from(entry);
            final ticketNo = raw['ticket_no']?.toString() ?? '-';
            final nama = raw['pic']?.toString() ?? '-';
            final unit = raw['unit_kerja']?.toString() ?? '-';
            final statusText = (raw['status']?.toString().trim().isNotEmpty ?? false)
                ? raw['status'].toString().trim()
                : _statusLabelFromId(raw['status_id']);

            if (queryNama.isNotEmpty &&
                !nama.toLowerCase().contains(queryNama) &&
                !ticketNo.toLowerCase().contains(queryNama) &&
                !unit.toLowerCase().contains(queryNama)) {
              continue;
            }
            if (selectedStatus != null &&
                selectedStatus != 'Semua Status' &&
                statusText.toLowerCase() != selectedStatus!.toLowerCase()) {
              continue;
            }
            if (selectedRuangan != null &&
                selectedRuangan != 'Semua Ruangan' &&
                unit.toLowerCase() != selectedRuangan!.toLowerCase()) {
              continue;
            }

            final rawDate = raw['created_at']?.toString() ?? '';
            items.add({
              'noTiket': ticketNo,
              'jenis': 'Permintaan',
              'namaPengusul': nama,
              'ruangan': unit,
              'kategori': raw['permintaan']?.toString() ?? 'Permintaan IT',
              'kerusakan': raw['permintaan']?.toString() ?? 'Permintaan Layanan IT',
              'teknisi': '-',
              'status': statusText,
              'tanggal': _parseApiDate(rawDate),
              'tanggalRaw': rawDate,
              'keterangan': raw['keterangan']?.toString() ?? '-',
            });
          }
        }
      } catch (_) {}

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

  DateTime? _parseApiDate(String rawDate) {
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

  String _value(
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
                return (e['name'] ?? e['nama'] ?? e['label'] ?? '')
                    .toString()
                    .trim();
              }
              return e?.toString().trim() ?? '';
            })
            .where((e) => e.isNotEmpty)
            .toList();
        if (names.isNotEmpty) return names.join(', ');
      } else if (value is Map) {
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
      'jenis': 'Komplain',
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
      'tanggal': _parseApiDate(dateValue),
      'tanggalRaw': dateValue,
      'keterangan': item.keterangan.isNotEmpty ? item.keterangan : '-',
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

  String _formatTableDate(DateTime? dt, String rawFallback) {
    if (dt != null) {
      final d = dt.day.toString().padLeft(2, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      final hasTime = dt.hour != 0 || dt.minute != 0;
      return hasTime ? '$d/$m/${dt.year} $hh:$mm' : '$d/$m/${dt.year}';
    }
    final cleaned = rawFallback.trim();
    return cleaned.isNotEmpty ? cleaned : '-';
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

  String _statusLabelFromId(dynamic statusId) {
    return switch (int.tryParse(statusId?.toString() ?? '')) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 => 'Pending',
      4 => 'Selesai',
      5 => 'Batal',
      7 => 'Selesai TL',
      _ => 'Dibuat',
    };
  }

  void showDetailDialog(Map<String, dynamic> item) {
    final ticketNo = item['noTiket'].toString();
    final isPermintaan = item['jenis'] == 'Permintaan';
    final detailFuture = isPermintaan
        ? ApiService.instance.getPermintaanStatus(ticketNo)
        : ApiService.instance.getKomplainStatus(ticketNo);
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
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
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
    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Daftar Komplain IT'),
      ),
      body: SafeArea(
        child: RefreshIndicator.adaptive(
          onRefresh: () => applyFilter(),
          color: DashboardV2Tokens.primaryIcon(context),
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
                    borderRadius: BorderRadius.circular(20),
                    borderColor:
                        LiquidGlassTokens.accentRed.withValues(alpha: 0.35),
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
      borderRadius: BorderRadius.circular(28),
      child: Column(
        children: [
          RepaintBoundary(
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
                boxShadow: const [DashboardV2Tokens.logoCapsuleShadow],
              ),
              child: Center(
                widthFactor: 1.0,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Image.asset(
                    _logoAsset,
                    height: 38,
                    cacheHeight: 114,
                    semanticLabel: 'Logo Kemenkes RSAB Harapan Kita',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(width: 96, height: 38);
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Daftar Komplain IT',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sistem Pelaporan dan Monitoring Komplain IT',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: DashboardV2Tokens.subheadingText(context),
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
    final accent = DashboardV2Tokens.primaryIcon(context);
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

    const filterFieldRadius = BorderRadius.all(Radius.circular(16));

    return GlassCard(
      quality: GlassQuality.standard,
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildFieldLabel('Nama Pengusul'),
          LiquidFocusGlow(
            child: TextFormField(
              controller: namaController,
              decoration: inputDecoration(
                'Cari nama pengusul...',
                Icons.person_search_rounded,
              ),
              onChanged: (_) => _scheduleFilter(),
            ),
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
                      child: LiquidTapScale(
                        child: InkWell(
                          onTap: () {
                            LiquidHaptics.selection();
                            pickDate(isStart: true);
                          },
                          borderRadius: filterFieldRadius,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF131A29)
                                      .withValues(alpha: 0.78)
                                  : Colors.white.withValues(alpha: 0.86),
                              borderRadius: filterFieldRadius,
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : DashboardV2Tokens.textPrimary
                                        .withValues(alpha: 0.14),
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
                                          ? DashboardV2Tokens.chevronColor(
                                              context,
                                            )
                                          : DashboardV2Tokens.primaryText(
                                              context,
                                            ),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: accent,
                                ),
                              ],
                            ),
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
                      child: LiquidTapScale(
                        child: InkWell(
                          onTap: () {
                            LiquidHaptics.selection();
                            pickDate(isStart: false);
                          },
                          borderRadius: filterFieldRadius,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF131A29)
                                      .withValues(alpha: 0.78)
                                  : Colors.white.withValues(alpha: 0.86),
                              borderRadius: filterFieldRadius,
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.22)
                                    : DashboardV2Tokens.textPrimary
                                        .withValues(alpha: 0.14),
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
                                          ? DashboardV2Tokens.chevronColor(
                                              context,
                                            )
                                          : DashboardV2Tokens.primaryText(
                                              context,
                                            ),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: accent,
                                ),
                              ],
                            ),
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

          // Filter Status & Unit Kerja (Ruangan) — selaras Liquid Glass v2
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildFieldLabel('Status'),
                    GlassDropdownField<String>(
                      fieldKey: const ValueKey('dashboard-req-status-dropdown'),
                      value: selectedStatus,
                      hintText: 'Pilih Status',
                      prefixIcon: Icons.flag_outlined,
                      isActive: selectedStatus != null,
                      items: statusOptions,
                      onChanged: (val) {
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
                    GlassDropdownField<String>(
                      fieldKey: const ValueKey('dashboard-req-unit-dropdown'),
                      value: selectedRuangan,
                      hintText: 'Pilih Ruangan',
                      prefixIcon: Icons.apartment_rounded,
                      isActive: selectedRuangan != null,
                      items: ruanganOptions,
                      onChanged: (val) {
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
                    LiquidTapScale(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          LiquidHaptics.tap();
                          applyFilter();
                        },
                        icon: const Icon(Icons.search, size: 16),
                        label: const Text(
                          'Cari',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark
                              ? LiquidGlassTokens.primaryButtonDark
                              : const Color(0xFF093A80),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    LiquidTapScale(
                      child: OutlinedButton(
                        onPressed: () {
                          LiquidHaptics.tap();
                          resetFilter();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: DashboardV2Tokens.primaryText(
                            context,
                          ),
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.78),
                          side: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.24)
                                : Colors.white,
                          ),
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                LiquidTapScale(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      LiquidHaptics.tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const KomplainFormPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Buat Baru',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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
                        borderRadius: BorderRadius.circular(14),
                      ),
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

  // 3. Card Tabel Komplain IT (tier simulated - v2 frosted)
  Widget buildTableCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);

    return GlassCard(
      quality: GlassQuality.fallback,
      borderRadius: BorderRadius.circular(24),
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
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.swipe_rounded,
                      size: 14,
                      color: DashboardV2Tokens.chevronColor(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Geser tabel >>',
                      style: TextStyle(
                        fontSize: 11,
                        color: DashboardV2Tokens.chevronColor(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
                .withValues(alpha: 0.10),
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
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isDark
                                        ? [
                                            Colors.white
                                                .withValues(alpha: 0.14),
                                            Colors.white
                                                .withValues(alpha: 0.06),
                                          ]
                                        : [
                                            Colors.white
                                                .withValues(alpha: 0.96),
                                            Colors.white
                                                .withValues(alpha: 0.58),
                                          ],
                                  ),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : Colors.white,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      offset: Offset(0, 6),
                                      blurRadius: 16,
                                      color: Color.fromRGBO(30, 70, 150, 0.12),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.inbox_rounded,
                                  size: 32,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Tidak ada data komplain yang sesuai',
                                style: TextStyle(
                                  color:
                                      DashboardV2Tokens.subtitleText(context),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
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
                            accent.withValues(alpha: isDark ? 0.10 : 0.06),
                          ),
                          headingTextStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                          dataTextStyle: TextStyle(
                            fontSize: 12,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                          horizontalMargin: 16,
                          columnSpacing: 18,
                          sortColumnIndex: 0,
                          sortAscending: isSortedAscending,
                          columns: [
                            DataColumn(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Nomor Tiket'),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_upward,
                                    size: 12,
                                    color: accent,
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
                            final noTiket =
                                (item['noTiket'] ?? '-').toString();
                            final namaPengusul =
                                (item['namaPengusul'] ?? '-').toString();
                            final ruangan =
                                (item['ruangan'] ?? '-').toString();
                            final kategori =
                                (item['kategori'] ?? '-').toString();
                            final kerusakan =
                                (item['kerusakan'] ?? '-').toString();
                            final teknisi =
                                (item['teknisi'] ?? '-').toString();
                            final status =
                                (item['status'] ?? 'Dibuat').toString();
                            final tanggal = item['tanggal'] is DateTime
                                ? item['tanggal'] as DateTime
                                : _parseApiDate(
                                    item['tanggal']?.toString() ?? '',
                                  );
                            final keterangan =
                                (item['keterangan'] ?? '-').toString();

                            return DataRow(
                              cells: [
                                DataCell(
                                  Text(
                                    noTiket,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: accent,
                                    ),
                                  ),
                                  onTap: () {
                                    LiquidHaptics.tap();
                                    showDetailDialog(item);
                                  },
                                ),
                                DataCell(Text(namaPengusul)),
                                DataCell(Text(ruangan)),
                                DataCell(Text(kategori)),
                                DataCell(
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 160),
                                    child: Text(
                                      kerusakan,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(Text(teknisi)),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: getStatusBgColor(status),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: getStatusTextColor(status),
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    _formatTableDate(
                                      tanggal,
                                      (item['tanggalRaw'] ?? '').toString(),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 180),
                                    child: Text(
                                      keterangan,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  IconButton(
                                    icon: Icon(
                                      Icons.remove_red_eye_rounded,
                                      size: 18,
                                      color: accent,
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
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: DashboardV2Tokens.subtitleText(context),
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(16));
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: DashboardV2Tokens.chevronColor(context),
        fontSize: 12.5,
      ),
      prefixIcon: Icon(
        icon,
        size: 18,
        color: DashboardV2Tokens.primaryIcon(context),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      isDense: true,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.86),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: DashboardV2Tokens.primaryIcon(context),
          width: 1.6,
        ),
      ),
    );
  }

  InputDecoration dropdownDecoration() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(16));
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.86),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: DashboardV2Tokens.primaryIcon(context),
          width: 1.6,
        ),
      ),
    );
  }
}
