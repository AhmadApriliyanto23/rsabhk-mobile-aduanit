import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/dashboard_req/presentation/providers/dashboard_req_controller.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/services/api_service.dart';

class DashboardReqPage extends StatelessWidget {
  const DashboardReqPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(
      child: _DashboardReqView(),
    );
  }
}

class _DashboardReqView extends ConsumerStatefulWidget {
  const _DashboardReqView();

  @override
  ConsumerState<_DashboardReqView> createState() => _DashboardReqViewState();
}

class _DashboardReqViewState extends ConsumerState<_DashboardReqView> {
  final TextEditingController namaController = TextEditingController();
  Timer? _filterDebounce;
  bool _logoPrecached = false;

  static const String _logoAsset = 'icons/logo-fullname.png';

  DashboardReqController get _controller =>
      ref.read(dashboardReqControllerProvider.notifier);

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
    Future.microtask(() {
      if (mounted) {
        _controller.loadInitialData();
      }
    });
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
      () => _applyFilter(),
    );
  }

  Future<void> _applyFilter({bool showError = true}) async {
    final errorMsg = await _controller.applyFilter();
    if (errorMsg != null && showError && mounted) {
      showGlassSnackBar(
        context,
        message: errorMsg,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  Future<void> _resetFilter() async {
    namaController.clear();
    final errorMsg = await _controller.resetFilter();
    if (errorMsg != null && mounted) {
      showGlassSnackBar(
        context,
        message: errorMsg,
        icon: Icons.error_outline_rounded,
      );
    }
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
    if (dt == null) return 'Pilih Tanggal';
    return formatIndonesianDate(dt);
  }

  Future<void> pickDate({
    required bool isStart,
    required DashboardReqState reqState,
  }) async {
    final now = DateTime.now();
    final initial = isStart
        ? (reqState.tanggalAwal ?? now)
        : (reqState.tanggalAkhir ?? reqState.tanggalAwal ?? now);
    final firstDate =
        isStart ? DateTime(2020, 1, 1) : (reqState.tanggalAwal ?? DateTime(2020, 1, 1));

    final picked = await showCalendarDatePicker(
      context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: isStart ? 'Pilih Tanggal Awal' : 'Pilih Tanggal Akhir',
    );

    if (picked != null && mounted) {
      if (isStart) {
        _controller.setTanggalAwal(picked);
        if (reqState.tanggalAkhir != null &&
            reqState.tanggalAkhir!.isBefore(picked)) {
          _controller.setTanggalAkhir(picked);
        }
      } else {
        _controller.setTanggalAkhir(picked);
      }
      _applyFilter();
    }
  }

  void _applyDatePreset(DateTime start, DateTime end) {
    LiquidHaptics.selection();
    _controller.setTanggalAwal(start);
    _controller.setTanggalAkhir(end);
    _applyFilter();
  }

  void _clearDateRange() {
    LiquidHaptics.selection();
    _controller.setTanggalAwal(null);
    _controller.setTanggalAkhir(null);
    _applyFilter();
  }

  Widget _buildDatePresetChip({
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDestructive
        ? (isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C))
        : DashboardV2Tokens.primaryIcon(context);

    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: accent,
        ),
      ),
      onPressed: onTap,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.compact,
      backgroundColor: isDestructive
          ? accent.withValues(alpha: isDark ? 0.16 : 0.08)
          : accent.withValues(alpha: isDark ? 0.14 : 0.07),
      side: BorderSide(
        color: accent.withValues(alpha: isDark ? 0.36 : 0.25),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  void showDetailDialog(Map<String, dynamic> item) {
    final ticketNo = item['noTiket'].toString();
    final isPermintaan = item['jenis'] == 'Permintaan';
    final detailFuture = _controller.fetchTicketDetail(
      ticketNo: ticketNo,
      isPermintaan: isPermintaan,
    );
    showGlassDialog(
      context: context,
      title: Text(ticketNo),
      content: FutureBuilder<TicketDetail>(
        future: detailFuture,
        builder: (context, snapshot) {
          final detail = snapshot.data?.detail ?? {};
          String read(List<String> keys, String fallback) {
            return DashboardReqController.extractValue(detail, keys, fallback);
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
                  isPermintaan ? 'Jenis Permintaan' : 'Kategori Komplain',
                  read(const [
                    'permintaan',
                    'kategori',
                  ], item['kategori'].toString()),
                ),
                if (!isPermintaan) ...[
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
                ],
                buildDetailRow(
                  'Status',
                  () {
                    final fromDetail = extractStatusLabel(
                      detail['display_status'] ??
                          detail['status'] ??
                          detail['status_name'] ??
                          detail['nama_status'],
                    );
                    if (fromDetail.isNotEmpty) return fromDetail;
                    final fromItem = extractStatusLabel(item['status']);
                    if (fromItem.isNotEmpty && fromItem != '-') return fromItem;
                    return isPermintaan
                        ? DashboardReqController.permintaanStatusLabelFromId(
                            detail['status_form'] ?? detail['status_id'],
                          )
                        : DashboardReqController.statusLabelFromId(
                            detail['status_id'],
                          );
                  }(),
                ),
                buildDetailRow(
                  'Tanggal Dibuat',
                  read(const [
                    'created_at',
                    'tanggal',
                  ], formatDate(item['tanggal'] as DateTime?)),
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
                    final status = extractStatusLabel(
                      entry['status'] ??
                          entry['status_name'] ??
                          entry['nama_status'],
                      fallback: 'Pembaruan',
                    );
                    final note = DashboardReqController.extractValue(
                      entry,
                      const ['keterangan', 'catatan'],
                      '',
                    );
                    final date = DashboardReqController.extractValue(
                      entry,
                      const ['created_at', 'tanggal'],
                      '',
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: DashboardV2Tokens.primaryText(context)
                            .withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: DashboardV2Tokens.primaryText(context)
                              .withValues(alpha: 0.08),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        DashboardV2Tokens.primaryText(context),
                                  ),
                                ),
                              ),
                              if (date.isNotEmpty)
                                Text(
                                  date,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (note.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              note,
                              style: TextStyle(
                                fontSize: 12,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ],
                        ],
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
    final reqState = ref.watch(dashboardReqControllerProvider);

    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Daftar Komplain IT'),
      ),
      body: SafeArea(
        child: RefreshIndicator.adaptive(
          onRefresh: () => _applyFilter(),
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

                if (reqState.optionsError != null ||
                    reqState.ticketError != null) ...[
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
                            [reqState.optionsError, reqState.ticketError]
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
                            _controller.loadInitialData();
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
                  child: buildFilterCard(reqState),
                ),

                const SizedBox(height: 16),

                // Tabel Data Komplain
                LiquidStaggeredEntrance(
                  index: 2,
                  child: buildTableCard(reqState),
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
  Widget buildFilterCard(DashboardReqState reqState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final statusOptions = reqState.statusOptions;
    final ruanganOptions = reqState.ruanganOptions;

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
              onChanged: (val) {
                _controller.setSearchQuery(val);
                _scheduleFilter();
              },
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
                            pickDate(isStart: true, reqState: reqState);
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
                                    formatDate(reqState.tanggalAwal),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: reqState.tanggalAwal == null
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
                            pickDate(isStart: false, reqState: reqState);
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
                                    formatDate(reqState.tanggalAkhir),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: reqState.tanggalAkhir == null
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

          const SizedBox(height: 10),

          // Pintasan rentang kalender 1-tap (Hari Ini, 7 Hari, Bulan Ini)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildDatePresetChip(
                label: 'Hari Ini',
                onTap: () {
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  _applyDatePreset(today, today);
                },
              ),
              _buildDatePresetChip(
                label: '7 Hari',
                onTap: () {
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  _applyDatePreset(
                    today.subtract(const Duration(days: 6)),
                    today,
                  );
                },
              ),
              _buildDatePresetChip(
                label: 'Bulan Ini',
                onTap: () {
                  final now = DateTime.now();
                  _applyDatePreset(
                    DateTime(now.year, now.month, 1),
                    DateTime(now.year, now.month, now.day),
                  );
                },
              ),
              if (reqState.tanggalAwal != null || reqState.tanggalAkhir != null)
                _buildDatePresetChip(
                  label: 'Hapus Tanggal',
                  isDestructive: true,
                  onTap: _clearDateRange,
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
                      value: reqState.selectedStatus,
                      hintText: 'Pilih Status',
                      prefixIcon: Icons.flag_outlined,
                      isActive: reqState.selectedStatus != null,
                      items: statusOptions,
                      onChanged: (val) {
                        _controller.setSelectedStatus(val);
                        _applyFilter();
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
                      value: reqState.selectedRuangan,
                      hintText: 'Pilih Ruangan',
                      prefixIcon: Icons.apartment_rounded,
                      isActive: reqState.selectedRuangan != null,
                      items: ruanganOptions,
                      onChanged: (val) {
                        _controller.setSelectedRuangan(val);
                        _applyFilter();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          buildFieldLabel('Kategori Komplain'),
          GlassDropdownField<String>(
            fieldKey: const ValueKey('dashboard-req-kategori-dropdown'),
            value: reqState.selectedKategori ?? 'Semua Kategori',
            hintText: 'Pilih Kategori',
            prefixIcon: Icons.category_outlined,
            isActive: reqState.selectedKategori != null,
            items: DashboardReqState.kategoriOptions,
            onChanged: (val) {
              _controller.setSelectedKategori(val);
              _applyFilter();
            },
          ),

          const SizedBox(height: 16),

          // Tombol Filter: Cari, Reset, + Buat Baru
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
                          _applyFilter();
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
                              : LiquidGlassTokens.primaryBlue,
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
                          _resetFilter();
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
                      ).then((_) {
                        if (mounted) {
                          _applyFilter(showError: false);
                        }
                      });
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
  Widget buildTableCard(DashboardReqState reqState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final displayedTiketList = reqState.displayedTickets;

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
            child: reqState.isLoadingTickets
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
                                Icon(Icons.remove_red_eye_outlined, size: 18),
                              ),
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
                          horizontal: 20,
                          vertical: 40,
                        ),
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
                          sortAscending: reqState.isSortedAscending,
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
                                _controller.toggleSortByTicketNo();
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
                            final status = extractStatusLabel(
                              item['status'],
                              fallback: 'Dibuat',
                            );
                            final tanggal = item['tanggal'] is DateTime
                                ? item['tanggal'] as DateTime
                                : DashboardReqController.parseApiDate(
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
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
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
                                  TicketStatusBadge(
                                    status: status,
                                    compact: true,
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    _formatTableDate(
                                      tanggal,
                                      (item['tanggalRaw'] ?? '').toString(),
                                    ),
                                    style: const TextStyle(
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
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
}
