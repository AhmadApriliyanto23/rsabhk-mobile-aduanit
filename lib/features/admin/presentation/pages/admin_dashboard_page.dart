import 'dart:async';

import '../widgets/complaint_report.dart';
import '../widgets/technician_ranking_card.dart';
import '../widgets/request_detail.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../widgets/history_email_button.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/config/feature_flags.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/motion/glass_tab_transition.dart';
import 'package:req_rsab/core/ui/shell/app_glass_nav_bar.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/core/utils/display_name_formatter.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/pages/rating_report_page.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_master_sections.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_monitoring_serenic_section.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_monitoring_smart_section.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_reliability_sheets.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_technician_performance_card.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_ticket_card.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_tindak_lanjut_sheet.dart';
import 'package:req_rsab/features/notifications/presentation/widgets/notification_bell_button.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/services/api_service.dart';

/// Panel Admin IT (Liquid Glass v2) — Dashboard Monitoring Komplain IT,
/// Performa Teknisi, Master Data, & Tindak Lanjut Tiket dengan state terpusat
/// di [AdminDashboardController] (Riverpod).
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({
    super.key,
    this.adminName = 'Admin IT',
    this.initialSection = AdminSection.dashboardKomplain,
    this.initialTicketTab,
  });

  final String adminName;
  final AdminSection initialSection;
  final String? initialTicketTab;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(
      child: _AdminDashboardView(
        adminName: adminName,
        initialSection: initialSection,
        initialTicketTab: initialTicketTab,
      ),
    );
  }
}

class _AdminDashboardView extends ConsumerStatefulWidget {
  const _AdminDashboardView({
    required this.adminName,
    required this.initialSection,
    this.initialTicketTab,
  });

  final String adminName;
  final AdminSection initialSection;
  final String? initialTicketTab;

  @override
  ConsumerState<_AdminDashboardView> createState() =>
      _AdminDashboardViewState();
}

class _AdminDashboardViewState extends ConsumerState<_AdminDashboardView>
    with WidgetsBindingObserver {
  static const String _logoAsset = 'icons/logo-fullname.png';

  static const List<String> _statusOptions = [
    'Dibuat',
    'Ditugaskan',
    'Proses',
    'Pending',
    'Menunggu Rating',
    'Selesai',
    'Selesai oleh User',
    'Ditolak',
    'Batal',
  ];

  static const List<String> _kategoriOptions = [
    'Semua Kategori',
    'Hardware',
    'Jaringan',
    'Software',
    'Sistem Aplikasi',
  ];

  static const List<String> _prioritasOptions = [
    'Normal',
    'Tinggi',
    'Urgent',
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

  static final AdminTicket _skeletonPlaceholderTicket = AdminTicket(
    ticketNo: 'KMP-2026-0000',
    jenis: 'Komplain',
    unitKerja: 'Unit Layanan RSAB',
    pelapor: 'Memuat data tiket...',
    noTelepon: '-',
    judul: 'Memuat daftar tiket masuk',
    keterangan: 'Sinkronisasi data dari server...',
    tanggal: 'Hari ini',
    status: 'Proses',
    prioritas: 'Normal',
    logs: const [],
  );

  final TextEditingController _searchController = TextEditingController();

  int _currentTabIndex = 0; // 0: Dashboard, 1: Permintaan, 2: Monitoring, 3: Master
  AdminSection _activeSection = AdminSection.dashboardKomplain;
  bool _isNavVisible = true;
  bool _logoPrecached = false;
  bool _isAppForeground = true;
  bool _isLivePollingEnabled = true;
  Timer? _livePollingTimer;
  int _slaAlertCount = 0;

  Future<void> _loadSlaAlertBadge() async {
    if (!FeatureFlags.enableSlaAlerts) return;
    try {
      final data =
          await ref.read(apiServiceProvider).getAdminSlaAlerts(thresholdMinutes: 240);
      if (!mounted) return;
      setState(() {
        _slaAlertCount = (data['total'] as num?)?.toInt() ?? 0;
      });
    } catch (_) {
      // Abaikan jika offline / fallback mock
    }
  }

  AdminDashboardController get _controller =>
      ref.read(adminDashboardControllerProvider.notifier);

  Duration? get _activePollingInterval => switch (_activeSection) {
        AdminSection.monitoringSmart => const Duration(seconds: 20),
        AdminSection.dashboardKomplain ||
        AdminSection.listPermintaan ||
        AdminSection.monitoringSerenic ||
        AdminSection.masterUser ||
        AdminSection.masterAplikasi =>
          const Duration(seconds: 30),
        _ => null,
      };

  void _syncPollingTimer() {
    _livePollingTimer?.cancel();
    _livePollingTimer = null;

    if (!mounted || !_isAppForeground || !_isLivePollingEnabled) return;
    final synced = ref.read(adminDashboardControllerProvider).syncedFromApi;
    if (!synced) return;

    final interval = _activePollingInterval;
    if (interval == null) return;

    _livePollingTimer = Timer.periodic(interval, (_) {
      if (!mounted || !_isAppForeground || !_isLivePollingEnabled) {
        _livePollingTimer?.cancel();
        _livePollingTimer = null;
        return;
      }
      if (_activeSection == AdminSection.monitoringSmart ||
          _activeSection == AdminSection.monitoringSerenic ||
          _activeSection == AdminSection.masterUser ||
          _activeSection == AdminSection.masterAplikasi) {
        _controller.loadSectionData(_activeSection, silent: true);
      } else if (_activeSection == AdminSection.dashboardKomplain ||
          _activeSection == AdminSection.listPermintaan) {
        _controller.loadAdminData(showFeedback: false, force: true);
      }
    });
  }

  void _toggleLivePolling() {
    LiquidHaptics.selection();
    setState(() => _isLivePollingEnabled = !_isLivePollingEnabled);
    _syncPollingTimer();
  }

  @override
  void initState() {
    super.initState();
    _activeSection = widget.initialSection;
    _currentTabIndex = switch (widget.initialSection) {
      AdminSection.dashboardKomplain || AdminSection.laporanKomplain => 0,
      AdminSection.listPermintaan => 1,
      AdminSection.laporanRating => 2,
      AdminSection.monitoringSmart || AdminSection.monitoringSerenic => 3,
      AdminSection.masterUser || AdminSection.masterAplikasi => 4,
    };
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      if (!mounted) return;
      if (widget.initialTicketTab != null) {
        _controller.setKomplainTab(widget.initialTicketTab!);
      }
      await _controller.loadAdminData(showFeedback: false);
      if (mounted) {
        _syncPollingTimer();
        _loadSlaAlertBadge();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppForeground = state == AppLifecycleState.resumed;
    if (_isAppForeground && mounted) {
      _controller.loadSectionData(_activeSection, silent: true);
      _syncPollingTimer();
    } else {
      _livePollingTimer?.cancel();
      _livePollingTimer = null;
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
    _livePollingTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshAdminData({bool showFeedback = true}) async {
    final synced = await _controller.loadAdminData(showFeedback: showFeedback);
    if (!showFeedback || !mounted) return;
    if (synced) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Data tiket Admin berhasil disegarkan.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
    } else {
      showGlassSnackBar(
        context,
        message: 'Server belum terjangkau, menampilkan data lokal Admin.',
        icon: Icons.cloud_off_rounded,
      );
    }
  }

  String _formatMonthYear(DateTime dt) =>
      '${_monthNames[dt.month - 1]} ${dt.year}';

  Color _statusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'selesai tl':
      case 'selesai by user':
        return const Color(0xFFDCFCE7);
      case 'menunggu rating':
      case 'menunggu ulasan':
        return const Color(0xFFCCFBF1);
      case 'ditugaskan':
      case 'diproses':
      case 'proses':
        return const Color(0xFFE0F2FE);
      case 'menunggu':
      case 'dibuat':
      case 'pending':
      case 'belum ditutup':
        return const Color(0xFFFEF3C7);
      case 'ditolak':
      case 'batal':
      case 'hangus/expired':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _statusTextColor(String status) {
    switch (status.toLowerCase()) {
      case 'selesai':
      case 'selesai tl':
      case 'selesai by user':
        return const Color(0xFF15803D); // WCAG AA >= 4.5:1 on #DCFCE7
      case 'menunggu rating':
      case 'menunggu ulasan':
        return const Color(0xFF0F766E); // WCAG AA >= 4.5:1 on #CCFBF1
      case 'ditugaskan':
        return const Color(0xFF0E7490); // WCAG AA >= 4.5:1 on #E0F2FE
      case 'diproses':
      case 'proses':
        return const Color(0xFF0369A1); // WCAG AA >= 4.5:1 on #E0F2FE
      case 'menunggu':
      case 'dibuat':
      case 'pending':
      case 'belum ditutup':
        return const Color(0xFF92400E); // WCAG AA >= 4.5:1 on #FEF3C7
      case 'ditolak':
      case 'batal':
      case 'hangus/expired':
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
    _searchController.clear();
    _controller.resetFilters();
  }

  Future<void> _showUnitFilterSheet(AdminDashboardState adminState) async {
    final picked = await showGlassBottomSheet<String>(
      context: context,
      builder: (ctx) => _UnitFilterSheet(
        units: adminState.unitFilterOptions,
        selectedUnit: adminState.selectedUnitFilter,
      ),
    );

    if (picked != null && mounted) {
      LiquidHaptics.selection();
      _controller.setUnitFilter(picked);
    }
  }

  Future<void> _showTindakLanjutSheet(AdminTicket ticket) async {
    if (!ticket.canFollowUp) return;
    final daftarTeknisi = await _controller.ensureTeknisiLoaded();
    if (!mounted) return;
    final result = await showGlassBottomSheet<TindakLanjutResult>(
      context: context,
      builder: (_) => AdminTindakLanjutSheet(
        ticket: ticket,
        statusOptions: _statusOptions,
        daftarTeknisi: daftarTeknisi,
        prioritasOptions: _prioritasOptions,
        isAdminOnly: ref.read(authSessionProvider).isAdminOnly,
      ),
    );

    if (result == null || !mounted) return;

    final errorMessage = await _controller.submitTindakLanjut(
      ticket: ticket,
      result: result,
      formattedNowTime: _formatNowTime(),
    );

    if (!mounted) return;
    if (errorMessage != null) {
      showGlassSnackBar(
        context,
        message: errorMessage,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    LiquidHaptics.confirm();
    final successMessage = _controller.lastSubmitSuccessMessage ??
        'Tindak lanjut tiket #${ticket.ticketNo} berhasil disimpan.';
    showGlassSnackBar(
      context,
      message: successMessage,
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
    );
  }

  String _formatShortTimestamp(dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) return '';
    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      final local = parsed.toLocal();
      final dd = local.day.toString().padLeft(2, '0');
      final mm = local.month.toString().padLeft(2, '0');
      final hh = local.hour.toString().padLeft(2, '0');
      final min = local.minute.toString().padLeft(2, '0');
      return '$dd/$mm $hh:$min';
    }
    return text.length > 16 ? text.substring(0, 16) : text;
  }

  Widget _buildAssignedTechniciansSection(
    BuildContext context, {
    required AdminTicket ticket,
    required Map<String, dynamic>? remoteDetail,
    required int currentUserId,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final rawRecords = (remoteDetail?['assign_records'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final records = rawRecords.isNotEmpty ? rawRecords : ticket.assignRecords;

    final fallbackNames = <String>[];
    if (records.isEmpty) {
      final remoteTechs = remoteDetail?['teknisi'];
      if (remoteTechs is List) {
        for (final item in remoteTechs) {
          final n = item is Map
              ? (item['name']?.toString().trim() ?? '')
              : item.toString().trim();
          if (n.isNotEmpty && !fallbackNames.contains(n)) {
            fallbackNames.add(n);
          }
        }
      }
      if (fallbackNames.isEmpty) {
        fallbackNames.addAll(ticket.assignedTeknisiNames);
      }
    }

    final totalCount = records.isNotEmpty ? records.length : fallbackNames.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.groups_2_outlined, size: 16, color: accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                totalCount > 0
                    ? 'Teknisi yang Mengerjakan ($totalCount)'
                    : 'Teknisi yang Mengerjakan',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (totalCount == 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Belum ada teknisi yang ditugaskan.',
              style: TextStyle(
                fontSize: 12,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          )
        else if (records.isNotEmpty)
          ...records.map((rec) {
            final uid = int.tryParse(rec['user_id']?.toString() ?? '') ?? 0;
            final name = cleanDisplayName(
              rec['name']?.toString().trim() ?? 'Teknisi IT',
            );
            final isMe = currentUserId > 0 && uid == currentUserId;
            final isEnd = int.tryParse(rec['is_end']?.toString() ?? '0') == 1;
            final prosesAt = _formatShortTimestamp(rec['proses_at']);
            final selesaiAt = _formatShortTimestamp(rec['selesai_at']);
            final ratingVal = int.tryParse(rec['rating']?.toString() ?? '');

            final String stateLabel;
            final Color stateBg;
            final Color stateFg;
            if (isEnd) {
              stateLabel = selesaiAt.isNotEmpty ? 'Selesai • $selesaiAt' : 'Selesai';
              stateBg = isDark
                  ? const Color(0xFF15803D).withValues(alpha: 0.28)
                  : const Color(0xFFDCFCE7);
              stateFg = isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D);
            } else if (ticket.statusId == 4) {
              stateLabel = 'Belum Update Selesai';
              stateBg = isDark
                  ? const Color(0xFFD97706).withValues(alpha: 0.26)
                  : const Color(0xFFFEF3C7);
              stateFg = isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
            } else if (prosesAt.isNotEmpty) {
              stateLabel = 'Mengerjakan • $prosesAt';
              stateBg = isDark
                  ? LiquidGlassTokens.kemenkesTeal.withValues(alpha: 0.28)
                  : const Color(0xFFCCFBF1);
              stateFg = isDark
                  ? LiquidGlassTokens.kemenkesTurquoiseMedium
                  : const Color(0xFF0F766E);
            } else {
              stateLabel = 'Menunggu Mulai';
              stateBg = isDark
                  ? const Color(0xFF0284C7).withValues(alpha: 0.24)
                  : const Color(0xFFE0F2FE);
              stateFg = isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1);
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isMe
                      ? LiquidGlassTokens.kemenkesTurquoise
                          .withValues(alpha: isDark ? 0.55 : 0.45)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : const Color(0xFFE2E8F0)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.engineering_rounded, size: 16, color: accent),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ),
                      if (isMe)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: LiquidGlassTokens.kemenkesTeal
                                .withValues(alpha: isDark ? 0.30 : 0.14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'Anda',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? LiquidGlassTokens.kemenkesTurquoiseMedium
                                  : LiquidGlassTokens.kemenkesTeal,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: stateBg,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          stateLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: stateFg,
                          ),
                        ),
                      ),
                      if (ratingVal != null && ratingVal > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7)
                                .withValues(alpha: isDark ? 0.22 : 0.90),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: Color(0xFFD97706),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '$ratingVal/5',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: isDark
                                      ? const Color(0xFFFDE68A)
                                      : const Color(0xFF92400E),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            );
          })
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: fallbackNames
                .map(
                  (name) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : LiquidGlassTokens.kemenkesTurquoise
                              .withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.engineering_rounded,
                          size: 14,
                          color: accent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  Future<void> _showDetailHistoriDialog(AdminTicket ticket) async {
    final session = ref.read(authSessionProvider);
    final isKomplain = ticket.jenis == 'Komplain';
    final remoteDetailFuture = _controller.fetchTicketDetail(ticket);

    await showGlassDialog<void>(
      context: context,
      title: Row(
        children: [
          Expanded(
            child: Text(
              '#${ticket.ticketNo}',
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          TicketStatusBadge(status: ticket.effectiveStatus, compact: true),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: isKomplain
              ? 420
              : (MediaQuery.sizeOf(context).height -
                      MediaQuery.paddingOf(context).vertical - 240)
                  .clamp(80.0, 520.0)
                  .toDouble(),
        ),
        child: SingleChildScrollView(
          child: !isKomplain
              ? RequestDetail(ticket: ticket, future: remoteDetailFuture, row: _buildDialogInfoRow)
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogInfoRow(
                'Jenis & Kategori',
                ticket.kategori.trim().isNotEmpty && isKomplain
                    ? '${ticket.jenis} • ${ticket.kategori}'
                    : ticket.jenis,
              ),
              _buildDialogInfoRow('Pelapor', ticket.pelapor),
              _buildDialogInfoRow('Unit / Ruangan', ticket.unitKerja),
              _buildDialogInfoRow('No. Telepon', ticket.noTelepon),
              _buildDialogInfoRow('Tanggal Dibuat', ticket.tanggal),
              _buildDialogInfoRow('Prioritas', ticket.prioritas),
              _buildDialogInfoRow('Judul / Layanan', ticket.judul),
              if (!isKomplain)
                FutureBuilder<TicketDetail?>(
                  future: remoteDetailFuture,
                  builder: (_, snapshot) => _buildDialogInfoRow(
                    'Keterangan',
                    snapshot.data?.detail['keterangan']?.toString() ?? ticket.keterangan,
                  ),
                ),
              if (ticket.pendingNote != null &&
                  ticket.pendingNote!.trim().isNotEmpty)
                _buildDialogInfoRow(
                  'Catatan Kendala Pending',
                  '${ticket.pendingNote} (${ticket.pendingNoteBy ?? 'Teknisi'})',
                ),
              if (ticket.completedBy != null &&
                  ticket.completedBy!.trim().isNotEmpty)
                _buildDialogInfoRow(
                  'Diselesaikan Oleh',
                  '${ticket.completedBy}${ticket.selesaiAt != null ? ' • ${ticket.selesaiAt}' : ''}',
                ),
              const Divider(height: 22),
              FutureBuilder<TicketDetail?>(
                future: remoteDetailFuture,
                builder: (context, snapshot) {
                  final remoteDetail = snapshot.data?.detail;
                  final remoteHistory = snapshot.data?.history;
                  final detailFiles =
                      (remoteDetail?['file_dukung_urls'] as List? ?? [])
                          .whereType<Map>()
                          .map((e) => Map<String, dynamic>.from(e))
                          .toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isKomplain) ...[
                        _buildDialogInfoRow(
                          'Keterangan',
                          remoteDetail?['keterangan']?.toString() ?? ticket.keterangan,
                        ),
                        _buildAssignedTechniciansSection(
                          context,
                          ticket: ticket,
                          remoteDetail: remoteDetail,
                          currentUserId: session.userId,
                        ),
                        const Divider(height: 22),
                      ],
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
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? const Color(0xFF172B3F)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : const Color(0xFFCBD5E1),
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
                                  TicketStatusBadge(
                                    status: log.status,
                                    compact: true,
                                  ),
                                  Text(
                                    log.waktu,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: DashboardV2Tokens.chevronColor(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (isKomplain ||
                                  (log.teknisi.trim().isNotEmpty &&
                                      log.teknisi != 'Belum Ditugaskan')) ...[
                                const SizedBox(height: 4),
                                Text(
                                  isKomplain
                                      ? 'Teknisi: ${log.teknisi}'
                                      : 'Petugas: ${log.teknisi}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        DashboardV2Tokens.primaryText(context),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                log.catatan,
                                style: TextStyle(
                                  fontSize: 12,
                                  color:
                                      DashboardV2Tokens.subtitleText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (detailFiles.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: detailFiles.map((f) {
                            final name = f['name']?.toString() ?? 'Lampiran';
                            final url = f['url']?.toString() ?? '';
                            return ActionChip(
                              avatar: const Icon(
                                Icons.attach_file_rounded,
                                size: 15,
                              ),
                              label: Text(
                                name,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed: url.isEmpty
                                  ? null
                                  : () async {
                                      await Clipboard.setData(
                                        ClipboardData(text: url),
                                      );
                                      if (context.mounted) {
                                        showGlassSnackBar(
                                          context,
                                          message:
                                              'Tautan unduh "$name" disalin.',
                                          backgroundColor: LiquidGlassTokens
                                              .accentGreenAccessible,
                                          icon: Icons.download_rounded,
                                        );
                                      }
                                    },
                            );
                          }).toList(),
                        ),
                      ],
                      if (remoteHistory != null)
                        ...remoteHistory.map((item) {
                          final rawStatus = extractStatusLabel(
                            item['status_name'] ??
                                item['nama_status'] ??
                                item['display_status'] ??
                                item['status'],
                          );
                          final st = rawStatus.isNotEmpty
                              ? rawStatus
                              : 'Pembaruan';
                          final actor =
                              item['user_name']?.toString().trim() ?? '';
                          final note =
                              (item['keterangan'] ?? item['catatan'] ?? '')
                                  .toString()
                                  .trim();
                          final dt =
                              (item['created_at'] ?? item['tanggal'] ?? '')
                                  .toString()
                                  .trim();
                          final eta = (item['eta_form'] ??
                                  item['tanggal_estimasi'] ??
                                  item['eta'] ??
                                  '')
                              .toString()
                              .trim();
                          final histFiles =
                              (item['file_urls'] as List? ?? [])
                                  .whereType<Map>()
                                  .map((e) => Map<String, dynamic>.from(e))
                                  .toList();
                          final isDarkDialog =
                              Theme.of(context).brightness == Brightness.dark;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDarkDialog
                                  ? const Color(0xFF172B3F)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDarkDialog
                                    ? Colors.white.withValues(alpha: 0.14)
                                    : const Color(0xFFCBD5E1),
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
                                    TicketStatusBadge(
                                      status: st,
                                      compact: true,
                                    ),
                                    if (dt.isNotEmpty)
                                      Text(
                                        dt,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          color: DashboardV2Tokens.chevronColor(
                                            context,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (actor.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    isKomplain
                                        ? 'Teknisi: $actor'
                                        : 'Petugas: $actor',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: DashboardV2Tokens.primaryText(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                                if (note.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    note,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: DashboardV2Tokens.subtitleText(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                                if (eta.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Estimasi selesai: $eta',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: DashboardV2Tokens.primaryIcon(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                                if (!isKomplain)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: HistoryEmailButton(
                                      history: item,
                                      ticketNo: ticket.ticketNo,
                                    ),
                                  ),
                                if (histFiles.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: histFiles.map((f) {
                                        final name =
                                            f['name']?.toString() ?? 'Hasil';
                                        final url = f['url']?.toString() ?? '';
                                        return ActionChip(
                                          avatar: const Icon(
                                            Icons.file_present_rounded,
                                            size: 14,
                                          ),
                                          label: Text(
                                            name,
                                            style:
                                                const TextStyle(fontSize: 11),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          onPressed: url.isEmpty
                                              ? null
                                              : () async {
                                                  await Clipboard.setData(
                                                    ClipboardData(text: url),
                                                  );
                                                  if (context.mounted) {
                                                    showGlassSnackBar(
                                                      context,
                                                      message:
                                                          'Tautan unduh "$name" disalin.',
                                                      backgroundColor:
                                                          LiquidGlassTokens
                                                              .accentGreenAccessible,
                                                      icon: Icons
                                                          .download_rounded,
                                                    );
                                                  }
                                                },
                                        );
                                      }).toList(),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                    ],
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
            onPressed: () => Navigator.pop(context),
            label: 'Tutup',
          ),
        ),
      ],
    );
  }

  Future<void> _showEditKomplainDialog(AdminTicket ticket) async {
    final isPhoneMasked = ticket.noTelepon.contains('*');
    final unitCtrl = TextEditingController(text: ticket.unitKerja);
    final picCtrl = TextEditingController(text: ticket.pelapor);
    final phoneCtrl = TextEditingController(
      text: isPhoneMasked ? '' : ticket.noTelepon,
    );
    final titleCtrl = TextEditingController(text: ticket.judul);
    final descCtrl = TextEditingController(text: ticket.keterangan);
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final media = MediaQuery.of(sheetCtx);
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final surfaceColor = isDark ? const Color(0xFF0F1E2E) : Colors.white;
        final textPrimary = isDark ? Colors.white : const Color(0xFF041434);
        final textMuted =
            isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
        final fieldFill =
            isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
        final borderColor =
            isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
        final dividerColor =
            isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
        const accentTeal = Color(0xFF00796B);

        Widget buildField({
          required String label,
          required TextEditingController controller,
          required String hint,
          IconData? prefixIcon,
          int minLines = 1,
          int maxLines = 1,
          TextInputType? keyboardType,
          String? Function(String?)? validator,
          String? helperText,
        }) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: controller,
                minLines: minLines,
                maxLines: maxLines,
                keyboardType: keyboardType,
                validator: validator,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  helperText: helperText,
                  helperMaxLines: 2,
                  helperStyle: TextStyle(fontSize: 11.5, color: textMuted),
                  hintStyle: TextStyle(
                    fontSize: 13.5,
                    color: textMuted.withValues(alpha: 0.8),
                  ),
                  prefixIcon: prefixIcon != null
                      ? Icon(prefixIcon, size: 19, color: accentTeal)
                      : null,
                  filled: true,
                  fillColor: fieldFill,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor, width: 1.2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor, width: 1.2),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF00B9AD),
                      width: 1.8,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: LiquidGlassTokens.accentRed,
                      width: 1.4,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: LiquidGlassTokens.accentRed,
                      width: 1.8,
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 540,
                maxHeight: media.size.height * 0.88,
              ),
              child: Material(
                color: surfaceColor,
                elevation: 16,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: StatefulBuilder(
                  builder: (ctx, setSheetState) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drag handle
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: borderColor,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        // Sticky Header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: accentTeal.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.edit_note_rounded,
                                  color: accentTeal,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Edit Data Komplain',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            accentTeal.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '#${ticket.ticketNo}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: accentTeal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tutup',
                                onPressed: saving
                                    ? null
                                    : () => Navigator.pop(ctx, false),
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: dividerColor),
                        // Scrollable Form Body
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                            child: Form(
                              key: formKey,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = constraints.maxWidth >= 420;
                                  final unitField = buildField(
                                    label: 'Unit Kerja *',
                                    controller: unitCtrl,
                                    hint: 'Contoh: IGD / Farmasi / Poli Anak',
                                    prefixIcon: Icons.apartment_rounded,
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Unit kerja wajib diisi'
                                            : null,
                                  );
                                  final picField = buildField(
                                    label: 'Nama Pelapor *',
                                    controller: picCtrl,
                                    hint: 'Nama lengkap pelapor',
                                    prefixIcon: Icons.person_outline_rounded,
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Nama pelapor wajib diisi'
                                            : null,
                                  );

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'IDENTITAS PELAPOR',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                          color: accentTeal,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      if (wide)
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(child: unitField),
                                            const SizedBox(width: 12),
                                            Expanded(child: picField),
                                          ],
                                        )
                                      else ...[
                                        unitField,
                                        const SizedBox(height: 14),
                                        picField,
                                      ],
                                      const SizedBox(height: 14),
                                      buildField(
                                        label: isPhoneMasked
                                            ? 'No. Telepon (Opsional ubah)'
                                            : 'No. Telepon *',
                                        controller: phoneCtrl,
                                        hint: isPhoneMasked
                                            ? 'Saat ini: ${ticket.noTelepon} (kosongkan jika tetap)'
                                            : 'Contoh: 08123456789',
                                        prefixIcon: Icons.phone_outlined,
                                        keyboardType: TextInputType.phone,
                                        validator: (v) {
                                          if (isPhoneMasked) return null;
                                          return (v == null || v.trim().isEmpty)
                                              ? 'No. telepon wajib diisi'
                                              : null;
                                        },
                                      ),
                                      const SizedBox(height: 20),
                                      Divider(height: 1, color: dividerColor),
                                      const SizedBox(height: 16),
                                      Text(
                                        'DETAIL LAPORAN & AUDIT',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                          color: accentTeal,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      buildField(
                                        label: 'Judul Kerusakan *',
                                        controller: titleCtrl,
                                        hint: 'Ringkasan kendala / perangkat',
                                        prefixIcon:
                                            Icons.build_circle_outlined,
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Judul kerusakan wajib diisi'
                                                : null,
                                      ),
                                      const SizedBox(height: 14),
                                      buildField(
                                        label: 'Keterangan Detail *',
                                        controller: descCtrl,
                                        hint:
                                            'Jelaskan kronologi atau detail kendala',
                                        minLines: 3,
                                        maxLines: 5,
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Keterangan wajib diisi'
                                                : null,
                                      ),
                                      const SizedBox(height: 14),
                                      buildField(
                                        label:
                                            'Catatan / Alasan Edit (Opsional)',
                                        controller: reasonCtrl,
                                        hint:
                                            'Misal: Koreksi typo unit kerja / detail kendala',
                                        prefixIcon: Icons.history_edu_rounded,
                                        helperText:
                                            'Setiap perubahan otomatis tercatat di riwayat audit tiket.',
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        // Sticky Footer Action Bar
                        Divider(height: 1, color: dividerColor),
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: saving
                                        ? null
                                        : () => Navigator.pop(ctx, false),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      foregroundColor: textPrimary,
                                      side: BorderSide(color: borderColor),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      'Batal',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: FilledButton(
                                    onPressed: saving
                                        ? null
                                        : () async {
                                            if (!(formKey.currentState
                                                    ?.validate() ??
                                                false)) {
                                              return;
                                            }
                                            setSheetState(() => saving = true);
                                            try {
                                              final phoneToSend =
                                                  phoneCtrl.text.trim();
                                              await ref
                                                  .read(apiServiceProvider)
                                                  .updateAdminKomplain(
                                                    ticketNo: ticket.ticketNo,
                                                    unitKerja: unitCtrl.text,
                                                    pic: picCtrl.text,
                                                    noTelepon:
                                                        phoneToSend.isNotEmpty
                                                            ? phoneToSend
                                                            : null,
                                                    kerusakan: titleCtrl.text,
                                                    keterangan: descCtrl.text,
                                                    alasanEdit: reasonCtrl.text,
                                                  );
                                              if (ctx.mounted) {
                                                Navigator.pop(ctx, true);
                                              }
                                            } catch (e) {
                                              setSheetState(
                                                () => saving = false,
                                              );
                                              if (mounted) {
                                                showGlassSnackBar(
                                                  context,
                                                  message:
                                                      'Gagal memperbarui tiket: $e',
                                                  backgroundColor:
                                                      LiquidGlassTokens
                                                          .accentRed,
                                                  icon: Icons
                                                      .error_outline_rounded,
                                                );
                                              }
                                            }
                                          },
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      backgroundColor: accentTeal,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: saving
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Simpan Perubahan',
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );

    FocusManager.instance.primaryFocus?.unfocus();
    Future.delayed(const Duration(milliseconds: 400), () {
      unitCtrl.dispose();
      picCtrl.dispose();
      phoneCtrl.dispose();
      titleCtrl.dispose();
      descCtrl.dispose();
      reasonCtrl.dispose();
    });

    if (saved == true && mounted) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Data komplain #${ticket.ticketNo} berhasil diperbarui.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      await _controller.loadAdminData(showFeedback: false, force: true);
    }
  }

  Widget _buildDialogInfoRow(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showMonthPickerSheet(DateTime draftMonth) async {
    final picked = await showCalendarMonthPicker(
      context,
      initialMonth: draftMonth,
      title: 'Pilih Periode Bulan',
    );

    if (picked != null && mounted) {
      LiquidHaptics.selection();
      _controller.setDraftMonth(picked);
      await _controller.applyDraftMonth();
    }
  }

  /// Tombol "Kelola di Daftar Tiket" / "Buka Laporan Rating" dari notifikasi.
  /// Berpindah section secara utuh (bukan hanya highlight nav), mereset filter
  /// lama, lalu memilih tab yang memuat tiket tersebut agar tidak tampil kosong.
  void _openNotificationTarget(Map<String, dynamic> notif) {
    final type = notif['type']?.toString() ?? '';
    final ticketNo = notif['ticket_no']?.toString().trim() ?? '';
    if (!mounted) return;

    if (type == 'ticket_rated') {
      _selectSection(AdminSection.laporanRating);
      return;
    }

    final state = ref.read(adminDashboardControllerProvider);
    AdminTicket? target;
    for (final t in state.tickets) {
      if (t.ticketNo == ticketNo) {
        target = t;
        break;
      }
    }

    String tab;
    if (target == null) {
      tab = 'semua';
    } else if (target.isHistoryStatus) {
      tab = 'semua';
    } else if (target.statusId == 1) {
      tab = 'open';
    } else if (target.statusId == 8 || target.canStartProcess) {
      tab = 'ditugaskan';
    } else {
      tab = 'proses';
    }

    _controller.resetFilters();
    _controller.setKomplainTab(tab);
    _searchController.text = ticketNo;
    _controller.setSearchQuery(_searchController.text);
    _selectSection(AdminSection.listPermintaan);
  }

  void _openFilteredTicketsFromStat(String statusFilter) {
    LiquidHaptics.selection();
    final session = ref.read(authSessionProvider);
    final isStaff = session.isAdmin || session.isTechnician;
    _searchController.clear();
    _controller.resetFilters();
    final normalized = statusFilter.trim().toLowerCase();
    switch (normalized) {
      case 'dibuat':
        _controller.setKomplainTab('open');
        break;
      case 'ditugaskan':
        _controller.setKomplainTab('ditugaskan');
        break;
      case 'proses':
      case 'pending':
        _controller.setKomplainTab('proses');
        _controller.setStatusFilter(statusFilter);
        break;
      case 'menunggu rating':
      case 'selesai':
        _controller.setKomplainTab('semua');
        _controller.setStatusFilter(statusFilter);
        break;
      default:
        _controller.setKomplainTab(isStaff ? 'semua' : 'open');
        _controller.setStatusFilter('Semua Status');
    }
    setState(() {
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
        AdminSection.laporanRating => 2,
        AdminSection.monitoringSmart || AdminSection.monitoringSerenic => 3,
        AdminSection.masterUser || AdminSection.masterAplikasi => 4,
      };
      _isNavVisible = true;
    });
    _controller.loadSectionData(section);
    _syncPollingTimer();
  }

  Future<void> _handleCancelSmartQuery(
    String mode,
    String label, {
    int? pid,
  }) async {
    LiquidHaptics.tap();
    try {
      final res = await _controller.cancelSmartQuery(mode, pid: pid);
      if (!mounted) return;
      final count = res['canceled_count'] ?? 0;
      showGlassSnackBar(
        context,
        message: '$label selesai ($count query dibatalkan).',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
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
      await _controller.sendSerenicAction(action);
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: '$label berhasil diproses oleh server.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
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

  Future<void> _handleSerenicEncounterAction(
    String noRegistrasi, {
    required bool isUpdate,
    String? noteRujukan,
  }) async {
    LiquidHaptics.tap();
    final api = ref.read(apiServiceProvider);
    final label = isUpdate ? 'Update Encounter' : 'Post Encounter';
    try {
      final res = isUpdate
          ? await api.updateAdminSerenicEncounterById(
              encounter: noRegistrasi,
              noteRujukan: noteRujukan,
            )
          : await api.postAdminSerenicEncounter([noRegistrasi]);
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: res['message']?.toString() ??
            '$label ($noRegistrasi) berhasil diproses.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      _controller.loadSectionData(AdminSection.monitoringSerenic);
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

  Future<void> _showAplikasiFormDialog({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final namaCtrl = TextEditingController(
      text: existing?['nama_aplikasi']?.toString() ?? '',
    );
    final urlCtrl = TextEditingController(
      text: existing?['url']?.toString() ?? '',
    );
    final ketCtrl = TextEditingController(
      text: existing?['keterangan']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    PlatformFile? pickedGambar;
    PlatformFile? pickedJuknis;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (innerCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                isEdit ? 'Edit Aplikasi SIMRS' : 'Tambah Aplikasi SIMRS',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: namaCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Aplikasi *',
                          hintText: 'Contoh: SIMRS SmartV1',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama aplikasi wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: urlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'URL / Alamat Aplikasi',
                          hintText: 'https://...',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: ketCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Keterangan',
                          hintText: 'Deskripsi singkat aplikasi...',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final res = await FilePicker.platform.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
                                  withData: true,
                                );
                                if (res != null && res.files.isNotEmpty) {
                                  setDialogState(() => pickedGambar = res.files.first);
                                }
                              },
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: Text(
                          pickedGambar?.name ?? 'Pilih Gambar Thumbnail (Opsional)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final res = await FilePicker.platform.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: const ['pdf', 'doc', 'docx'],
                                  withData: true,
                                );
                                if (res != null && res.files.isNotEmpty) {
                                  setDialogState(() => pickedJuknis = res.files.first);
                                }
                              },
                        icon: const Icon(Icons.menu_book_outlined, size: 18),
                        label: Text(
                          pickedJuknis?.name ?? 'Pilih File Juknis PDF (Opsional)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      saving ? null : () => Navigator.pop(dialogCtx, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setDialogState(() => saving = true);
                          final api = ref.read(apiServiceProvider);
                          try {
                            if (isEdit) {
                              final id = int.tryParse(
                                    existing['id']?.toString() ?? '',
                                  ) ??
                                  0;
                              await api.updateAdminAplikasi(
                                id: id,
                                namaAplikasi: namaCtrl.text.trim(),
                                url: urlCtrl.text.trim(),
                                keterangan: ketCtrl.text.trim(),
                                gambarFile: pickedGambar,
                                juknisFile: pickedJuknis,
                              );
                            } else {
                              await api.createAdminAplikasi(
                                namaAplikasi: namaCtrl.text.trim(),
                                url: urlCtrl.text.trim(),
                                keterangan: ketCtrl.text.trim(),
                                gambarFile: pickedGambar,
                                juknisFile: pickedJuknis,
                              );
                            }
                            if (dialogCtx.mounted) {
                              Navigator.pop(dialogCtx, true);
                            }
                          } catch (e) {
                            setDialogState(() => saving = false);
                            if (mounted) {
                              showGlassSnackBar(
                                context,
                                message: 'Gagal menyimpan aplikasi: $e',
                                backgroundColor: LiquidGlassTokens.accentRed,
                              );
                            }
                          }
                        },
                  child: Text(saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    FocusManager.instance.primaryFocus?.unfocus();
    Future.delayed(const Duration(milliseconds: 400), () {
      namaCtrl.dispose();
      urlCtrl.dispose();
      ketCtrl.dispose();
    });

    if (saved == true && mounted) {
      _controller.loadSectionData(AdminSection.masterAplikasi);
      showGlassSnackBar(
        context,
        message: isEdit
            ? 'Aplikasi SIMRS berhasil diperbarui.'
            : 'Aplikasi SIMRS berhasil ditambahkan.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
    }
  }

  Future<void> _confirmToggleUserActive(
    int userId,
    String name,
    bool currentlyActive,
  ) async {
    final actionLabel = currentlyActive ? 'Nonaktifkan' : 'Aktifkan';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '$actionLabel Akun?',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          currentlyActive
              ? 'Akun "$name" akan dinonaktifkan dan sesi loginnya langsung dicabut.'
              : 'Akun "$name" akan diaktifkan kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: currentlyActive
                  ? const Color(0xFFDC2626)
                  : LiquidGlassTokens.kemenkesTeal,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      final res = await ref.read(apiServiceProvider).toggleAdminUserActive(userId);
      if (!mounted) return;
      _controller.loadSectionData(AdminSection.masterUser);
      showGlassSnackBar(
        context,
        message: res['message']?.toString() ??
            'Status akun "$name" berhasil diperbarui.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: e.message,
        backgroundColor: LiquidGlassTokens.accentRed,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal memperbarui status akun: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
      );
    }
  }

  Future<void> _confirmDeleteAplikasi(Map<String, dynamic> app) async {
    final id = int.tryParse(app['id']?.toString() ?? '') ?? 0;
    final nama = app['nama_aplikasi']?.toString() ?? 'Aplikasi ini';
    if (id <= 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Aplikasi SIMRS?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Aplikasi "$nama" akan dihapus dari daftar Master Aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await ref.read(apiServiceProvider).deleteAdminAplikasi(id);
      if (!mounted) return;
      _controller.loadSectionData(AdminSection.masterAplikasi);
      showGlassSnackBar(
        context,
        message: 'Aplikasi "$nama" berhasil dihapus.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal menghapus aplikasi: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminDashboardControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final session = ref.watch(authSessionProvider);
    final complaints = adminState;
    final openFollowUpCount = adminState.openFollowUpCount;

    final navItems = [
      const AppGlassNavItem(
        icon: Icons.speed_outlined,
        selectedIcon: Icons.speed_rounded,
        label: 'Dashboard',
      ),
      AppGlassNavItem(
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
        label: 'Daftar Tiket',
        badge: openFollowUpCount > 0 ? '$openFollowUpCount' : null,
      ),
      const AppGlassNavItem(
        icon: Icons.star_outline_rounded,
        selectedIcon: Icons.star_rounded,
        label: 'Rating',
      ),
      const AppGlassNavItem(
        icon: Icons.monitor_heart_outlined,
        selectedIcon: Icons.monitor_heart_rounded,
        label: 'Monitoring',
      ),
      const AppGlassNavItem(
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
        label: 'Master',
      ),
    ];

    final pageTitle = switch (_activeSection) {
      AdminSection.dashboardKomplain || AdminSection.laporanKomplain =>
        'Dashboard Komplain',
      AdminSection.listPermintaan => 'Daftar Tiket',
      AdminSection.laporanRating => 'Laporan Rating',
      AdminSection.monitoringSmart => 'Monitoring Smart',
      AdminSection.monitoringSerenic => 'Monitoring Serenic',
      AdminSection.masterUser => 'Master User',
      AdminSection.masterAplikasi => 'Aplikasi SIMRS',
    };

    // Sub-tab 2 pilihan HANYA untuk tab yang memang memiliki sub-halaman
    final List<(String, AdminSection)>? activeSubTabs = switch (_currentTabIndex) {
      3 => const [
          ('Smart', AdminSection.monitoringSmart),
          ('Serenic', AdminSection.monitoringSerenic),
        ],
      4 => const [
          ('User', AdminSection.masterUser),
          ('Aplikasi SIMRS', AdminSection.masterAplikasi),
        ],
      _ => null,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: AppGlassNavBar(
        items: navItems,
        currentIndex: _currentTabIndex,
        visible: _isNavVisible,
        onChanged: (index) {
          switch (index) {
            case 0:
              _selectSection(AdminSection.dashboardKomplain);
              break;
            case 1:
              _selectSection(AdminSection.listPermintaan);
              break;
            case 2:
              _selectSection(AdminSection.laporanRating);
              break;
            case 3:
              _selectSection(AdminSection.monitoringSmart);
              break;
            case 4:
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
            onRefresh: () => _refreshAdminData(showFeedback: true),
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
                          NotificationBellButton(
                            onNewNotification: () {
                              _refreshAdminData(showFeedback: false);
                              _loadSlaAlertBadge();
                            },
                            onNotificationTap: (notif) {
                              _refreshAdminData(showFeedback: false);
                            },
                            primaryActionLabelBuilder: (notif) {
                              final type = notif['type']?.toString() ?? '';
                              return type == 'ticket_rated'
                                  ? 'Buka Laporan Rating'
                                  : 'Kelola di Daftar Tiket';
                            },
                            onOpenTicketPage: _openNotificationTarget,
                          ),
                          const SizedBox(width: 8),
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
                              _refreshAdminData(showFeedback: true);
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
                            tooltip: session.isTechnician
                                ? 'Keluar Teknisi'
                                : 'Keluar Admin',
                            semanticLabel: session.isTechnician
                                ? 'Keluar Teknisi'
                                : 'Keluar Admin',
                            onTap: () async {
                              LiquidHaptics.tap();
                              final confirmed = await showLogoutConfirmDialog(
                                context,
                                isAdmin: true,
                              );
                              if (!confirmed || !context.mounted) return;

                              final router = GoRouter.maybeOf(context);
                              if (router != null) {
                                ref.read(authSessionProvider.notifier).signOut();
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
                              session.isTechnician
                                  ? 'PANEL TEKNISI IT'
                                  : 'PANEL ADMIN IT',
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
                                color: adminState.syncedFromApi
                                    ? const Color(0xFFDCFCE7)
                                    : Colors.white.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                adminState.syncedFromApi
                                    ? 'Live API'
                                    : 'Mode Lokal',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: adminState.syncedFromApi
                                      ? const Color(0xFF15803D)
                                      : DashboardV2Tokens.eyebrowBlue,
                                ),
                              ),
                            ),
                            if (adminState.syncedFromApi &&
                                _activePollingInterval != null)
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: _toggleLivePolling,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isLivePollingEnabled
                                        ? const Color(0xFFE0F2FE)
                                        : Colors.white.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _isLivePollingEnabled
                                            ? Icons.sensors_rounded
                                            : Icons.pause_circle_outline_rounded,
                                        size: 12,
                                        color: _isLivePollingEnabled
                                            ? const Color(0xFF0369A1)
                                            : DashboardV2Tokens.subtitleText(
                                                context,
                                              ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _isLivePollingEnabled
                                            ? 'Auto ${_activePollingInterval!.inSeconds}d'
                                            : 'Jeda',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: _isLivePollingEnabled
                                              ? const Color(0xFF0369A1)
                                              : DashboardV2Tokens.subtitleText(
                                                  context,
                                                ),
                                        ),
                                      ),
                                    ],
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
                                cleanDisplayName(widget.adminName),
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
                          ..._buildDashboardKomplainTab(
                            context,
                            isDark,
                            complaints,
                          )
                        else if (_activeSection == AdminSection.listPermintaan)
                          ..._buildTicketsTab(
                            context,
                            isDark,
                            complaints,
                            complaints.filteredTickets,
                          )
                        else if (_activeSection == AdminSection.laporanRating)
                          const RatingReportPage(embedded: true)
                        else if (_activeSection == AdminSection.monitoringSmart)
                          AdminMonitoringSmartSection(
                            isDark: isDark,
                            isLoading: adminState.isLoadingSectionData,
                            nowLabel: _formatNowTime(),
                            remoteData: adminState.remoteMonitoringSmart,
                            onCancelQuery: _handleCancelSmartQuery,
                            onCancelPid: (pid) => _handleCancelSmartQuery(
                              'pid',
                              'Cancel PID $pid',
                              pid: pid,
                            ),
                          )
                        else if (_activeSection ==
                            AdminSection.monitoringSerenic)
                          AdminMonitoringSerenicSection(
                            unsentEncounters:
                                adminState.remoteSerenicEncounters,
                            serenicLogs: adminState.remoteSerenicLogs,
                            onSendAction: _handleSerenicSend,
                            onSearch: _controller.searchSerenicEncounters,
                            onPostEncounter: (noreg) =>
                                _handleSerenicEncounterAction(
                              noreg,
                              isUpdate: false,
                            ),
                            onUpdateEncounterWithNote: (enc, note) =>
                                _handleSerenicEncounterAction(
                              enc,
                              isUpdate: true,
                              noteRujukan: note,
                            ),
                          )
                        else if (_activeSection == AdminSection.masterUser)
                          AdminMasterUserSection(
                            teknisiList: adminState.resolvedMasterUsers,
                            units: adminState.unitFilterOptions
                                .where((u) => u != 'Semua Unit')
                                .toList(),
                            remoteUsers: adminState.remoteUsers,
                            onToggleActive: FeatureFlags.enableUserMutations
                                ? _confirmToggleUserActive
                                : null,
                            onResetPassword: FeatureFlags.enableUserMutations
                                ? (id, name, email) {
                                    showResetPasswordSheet(
                                      context,
                                      api: ref.read(apiServiceProvider),
                                      userId: id,
                                      userName: name,
                                      userEmail: email,
                                    );
                                  }
                                : null,
                          )
                        else
                          AdminMasterAplikasiSection(
                            isDark: isDark,
                            remoteAplikasi: adminState.remoteAplikasi,
                            onCreateAplikasi: () => _showAplikasiFormDialog(),
                            onEditAplikasi: (app) =>
                                _showAplikasiFormDialog(existing: app),
                            onDeleteAplikasi: _confirmDeleteAplikasi,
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

  List<Widget> _buildDashboardKomplainTab(
    BuildContext context,
    bool isDark,
    AdminDashboardState adminState,
  ) {
    final bulanLabel = _formatMonthYear(adminState.appliedMonth);
    final perfRows = adminState.technicianPerfRows;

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
        child: _buildPeriodFilterCard(context, isDark, adminState),
      ),

      const SizedBox(height: 16),

      // Kartu Hero Total Periode + Grid 2×3 Status Komplain (AntiSlop: 0 orphan card, tabular-nums)
      LiquidStaggeredEntrance(
        index: 3,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoCols = constraints.maxWidth >= 280;
            final cardWidth = twoCols
                ? (constraints.maxWidth - 10) / 2
                : constraints.maxWidth;
            final totalPeriode = adminState.totalPeriodeCount;
            final selesaiCount = adminState.selesaiCount;
            final completionRatio =
                totalPeriode > 0 ? (selesaiCount / totalPeriode).clamp(0.0, 1.0) : 0.0;
            final completionPct = (completionRatio * 100).round();
            final heroAccent = DashboardV2Tokens.primaryIcon(context);

            final cards = [
              (
                label: 'Dibuat',
                value: '${adminState.dibuatCount}',
                color: const Color(0xFF0284C7),
                icon: Icons.note_add_outlined,
                filter: 'Dibuat',
              ),
              (
                label: 'Ditugaskan',
                value: '${adminState.ditugaskanCount}',
                color: const Color(0xFF0891B2),
                icon: Icons.assignment_ind_outlined,
                filter: 'Ditugaskan',
              ),
              (
                label: 'Proses',
                value: '${adminState.prosesCount}',
                color: const Color(0xFF0E7490),
                icon: Icons.settings_rounded,
                filter: 'Proses',
              ),
              (
                label: 'Pending',
                value: '${adminState.pendingCount}',
                color: const Color(0xFFD97706),
                icon: Icons.schedule_rounded,
                filter: 'Pending',
              ),
              (
                label: 'Menunggu Rating',
                value: '${adminState.menungguUlasanCount}',
                color: const Color(0xFF0F766E),
                icon: Icons.rate_review_outlined,
                filter: 'Menunggu Rating',
              ),
              (
                label: 'Selesai',
                value: '$selesaiCount',
                color: isDark
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFF15803D),
                icon: Icons.how_to_reg_rounded,
                filter: 'Selesai',
              ),
            ];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassSurface(
                  variant: GlassSurfaceVariant.frosted,
                  tier: GlassSurfaceTier.simulated,
                  borderRadius: BorderRadius.circular(22),
                  padding: const EdgeInsets.all(16),
                  onTap: () => _openFilteredTicketsFromStat('Semua Status'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: heroAccent.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.calculate_rounded,
                              color: heroAccent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Periode',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$totalPeriode',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: DashboardV2Tokens.primaryText(
                                      context,
                                    ),
                                    height: 1.08,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: (isDark
                                      ? const Color(0xFF14532D)
                                      : const Color(0xFFDCFCE7))
                                  .withValues(alpha: isDark ? 0.55 : 1.0),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 13,
                                  color: isDark
                                      ? const Color(0xFF86EFAC)
                                      : const Color(0xFF15803D),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$completionPct% Tuntas',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: isDark
                                        ? const Color(0xFF86EFAC)
                                        : const Color(0xFF15803D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: completionRatio,
                          minHeight: 6,
                          backgroundColor: heroAccent.withValues(
                            alpha: isDark ? 0.16 : 0.10,
                          ),
                          color: heroAccent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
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
                ),
              ],
            );
          },
        ),
      ),

      const SizedBox(height: 18),

      // Pusat Kendali & Keandalan Admin (SLA Alert, Export CSV, Shift, Broadcast, Audit)
      LiquidStaggeredEntrance(
        index: 4,
        child: AdminReliabilityToolsStrip(
          isDark: isDark,
          title: ref.watch(authSessionProvider).isTechnician
              ? 'Tools & Kendali Teknisi'
              : 'Pusat Kendali & Keandalan Admin',
          slaAlertCount: _slaAlertCount,
          onOpenSlaAlerts: FeatureFlags.enableSlaAlerts
              ? () {
                  LiquidHaptics.tap();
                  showSlaAlertsSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                    onEscalateTicket: (ticketNo) {
                      _searchController.text = ticketNo;
                      _controller.setSearchQuery(ticketNo);
                      _controller.setStatusFilter('Semua Status');
                      _selectSection(AdminSection.listPermintaan);
                    },
                  );
                }
              : null,
          onOpenExportCsv: null,
          onOpenImportExcel: FeatureFlags.enableImportKomplainExcel
              ? () {
                  LiquidHaptics.tap();
                  showImportKomplainExcelSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                    onImported: () =>
                        _controller.loadAdminData(showFeedback: false),
                  );
                }
              : null,
          onOpenToolsBackdate: (ref.watch(authSessionProvider).isAdmin ||
                  ref.watch(authSessionProvider).isTechnician)
              ? () {
                  LiquidHaptics.tap();
                  showToolsFinishBackdateSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                    onFinished: () =>
                        _controller.loadAdminData(showFeedback: false, force: true),
                  );
                }
              : null,
          onOpenShiftTeknisi: FeatureFlags.enableTeknisiShift
              ? () {
                  LiquidHaptics.tap();
                  showTeknisiShiftSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                  );
                }
              : null,
          onOpenQrPetugas: (FeatureFlags.enableQrFeatures &&
                  ref.watch(authSessionProvider).isTechnician)
              ? () {
                  LiquidHaptics.tap();
                  context.push(AppRoutes.qrPetugas);
                }
              : null,
          onOpenQrRuangan: FeatureFlags.enableQrFeatures
              ? () {
                  LiquidHaptics.tap();
                  context.push(AppRoutes.qrRuangan);
                }
              : null,
          onOpenBroadcast: FeatureFlags.enableAnnouncements
              ? () {
                  LiquidHaptics.tap();
                  showBroadcastManagerSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                  );
                }
              : null,
          onOpenAuditLogs: FeatureFlags.enableAuditLogs
              ? () {
                  LiquidHaptics.tap();
                  showAuditLogsSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                  );
                }
              : null,
        ),
      ),

      const SizedBox(height: 18),

      if (ref.read(authSessionProvider).isAdminOnly) ...[
        TechnicianRankingCard(
          key: ValueKey(adminState.appliedMonth),
          month: adminState.appliedMonth,
          monthLabel: bulanLabel,
          dashboard: adminState.remoteDashboard,
        ),
        const SizedBox(height: 18),
      ],

      // Performa & Ranking Teknisi - [Bulan Tahun]
      LiquidStaggeredEntrance(
        index: 5,
        child: AdminTechnicianPerformanceCard(
          isDark: isDark,
          bulanLabel: bulanLabel,
          rows: perfRows,
        ),
      ),
    ];
  }

  Widget _buildPeriodFilterCard(
    BuildContext context,
    bool isDark,
    AdminDashboardState adminState,
  ) {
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
                onTap: () => _showMonthPickerSheet(adminState.draftMonth),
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
                          _formatMonthYear(adminState.draftMonth),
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
                  _controller.applyDraftMonth();
                },
              );

              final exportBtn = GlassButton(
                variant: GlassButtonVariant.glass,
                icon: Icons.file_download_outlined,
                label: 'Export Excel',
                onPressed: () {
                  LiquidHaptics.tap();
                  final m = adminState.appliedMonth;
                  final ym =
                      '${m.year}-${m.month.toString().padLeft(2, '0')}';
                  final activeKategori =
                      adminState.selectedKategoriFilter == 'Semua Kategori'
                          ? null
                          : adminState.selectedKategoriFilter;
                  showExportMonthlyReportSheet(
                    context,
                    api: ref.read(apiServiceProvider),
                    bulan: ym,
                    bulanLabel: _formatMonthYear(m),
                    kategori: activeKategori,
                  );
                },
              );

              if (compact || constraints.maxWidth < 460) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    picker,
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: applyBtn),
                        const SizedBox(width: 8),
                        Expanded(child: exportBtn),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: picker),
                  const SizedBox(width: 10),
                  applyBtn,
                  const SizedBox(width: 8),
                  exportBtn,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accentColor, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: accentColor,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTicketsTab(
    BuildContext context,
    bool isDark,
    AdminDashboardState adminState,
    List<AdminTicket> filtered,
  ) {
    final session = ref.watch(authSessionProvider);
    final isStaff = session.isAdmin || session.isTechnician;
    final activeTab = adminState.selectedKomplainTab == 'histori'
        ? 'semua'
        : adminState.selectedKomplainTab;
    final tabOptions = <(String key, String label, int count)>[
      ('open', 'Open', adminState.openTabCount),
      ('ditugaskan', 'Ditugaskan', adminState.ditugaskanTabCount),
      ('proses', 'Proses', adminState.prosesTabCount),
      ('semua', 'Semua', adminState.allTabCount),
    ];
    final showStatusDropdown = activeTab == 'semua';

    final (listHeading, listHint) = switch (activeTab) {
      'open' => (
          'Tiket Baru (${filtered.length})',
          'Siap ditugaskan ke teknisi',
        ),
      'ditugaskan' => (
          'Tiket Ditugaskan (${filtered.length})',
          'Semua tiket ditugaskan lintas tim IT',
        ),
      'proses' => (
          'Tiket Berjalan (${filtered.length})',
          'Termasuk tiket proses & pending',
        ),
      _ => (
          'Semua Tiket (${filtered.length})',
          'Seluruh tiket & status lintas tim IT',
        ),
    };

    final emptyTitle = switch (activeTab) {
      'open' => session.isTechnician
          ? 'Belum ada tiket baru saat ini'
          : 'Belum ada tiket baru yang menunggu penugasan',
      'ditugaskan' => 'Tidak ada tiket berstatus Ditugaskan',
      'proses' => 'Tidak ada tiket yang sedang berjalan',
      _ => 'Tidak ada tiket sesuai filter',
    };

    final hasActiveCustomFilter =
        adminState.selectedJenisFilter != 'Semua' ||
            adminState.selectedStatusFilter != 'Semua Status' ||
            adminState.selectedUnitFilter != 'Semua Unit' ||
            adminState.selectedKategoriFilter != 'Semua Kategori' ||
            adminState.searchQuery.isNotEmpty;

    final jenisOptions = <(String key, String label, int count)>[
      ('Semua', 'Semua', adminState.tickets.length),
      (
        'Komplain',
        'Komplain',
        adminState.tickets.where((t) => t.jenis == 'Komplain').length,
      ),
      (
        'Permintaan',
        'Permintaan',
        adminState.tickets.where((t) => t.jenis == 'Permintaan').length,
      ),
    ];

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
                onChanged: _controller.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Cari tiket, pelapor, unit, atau teknisi...',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: DashboardV2Tokens.primaryIcon(context),
                  ),
                  suffixIcon: adminState.searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _controller.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              // Segmented Tab Jenis Tiket (Semua | Komplain | Permintaan)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : const Color(0xFF0F294A))
                      .withValues(alpha: isDark ? 0.08 : 0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: jenisOptions.map((opt) {
                    final isSelected =
                        adminState.selectedJenisFilter == opt.$1;
                    final accent = DashboardV2Tokens.primaryIcon(context);
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: isSelected,
                        label: '${opt.$2} (${opt.$3})',
                        child: GestureDetector(
                          key: ValueKey(
                            'admin-jenis-tab-${opt.$1.toLowerCase()}',
                          ),
                          onTap: () {
                            LiquidHaptics.selection();
                            _controller.setJenisFilter(opt.$1);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark
                                      ? accent.withValues(alpha: 0.28)
                                      : Colors.white)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: isSelected
                                  ? Border.all(
                                      color: accent.withValues(
                                        alpha: isDark ? 0.55 : 0.24,
                                      ),
                                    )
                                  : null,
                              boxShadow: isSelected && !isDark
                                  ? const [
                                      BoxShadow(
                                        color: Color.fromRGBO(
                                          15,
                                          41,
                                          74,
                                          0.08,
                                        ),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              '${opt.$2} (${opt.$3})',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: isSelected
                                    ? accent
                                    : DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: tabOptions.map((tab) {
                    final isSelected = activeTab == tab.$1;
                    final chipLabel = '${tab.$2} (${tab.$3})';
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassChip(
                        label: chipLabel,
                        selected: isSelected,
                        onSelected: (_) {
                          LiquidHaptics.selection();
                          _controller.setKomplainTab(tab.$1);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final unitDropdown = GlassDropdownTrigger(
                    key: const ValueKey('admin-filter-unit-dropdown'),
                    label: adminState.selectedUnitFilter,
                    prefixIcon: Icons.apartment_rounded,
                    isActive: adminState.selectedUnitFilter != 'Semua Unit',
                    semanticLabel:
                        'Filter Unit Kerja: ${adminState.selectedUnitFilter}',
                    onTap: () => _showUnitFilterSheet(adminState),
                  );

                  final seenKategori = <String>{};
                  final dynamicKategoriOptions = <String>[];
                  void addKategori(String raw) {
                    final clean = raw.trim();
                    if (clean.isEmpty || clean == '-') return;
                    if (seenKategori.add(clean.toLowerCase())) {
                      dynamicKategoriOptions.add(clean);
                    }
                  }

                  final activeJenis = adminState.selectedJenisFilter;
                  if (activeJenis == 'Permintaan') {
                    addKategori('Semua Kategori');
                  } else {
                    for (final opt in _kategoriOptions) {
                      addKategori(opt);
                    }
                    final extraKomplain = adminState.tickets
                        .where((t) => t.jenis == 'Komplain')
                        .map((t) => t.kategori.trim())
                        .where((k) => k.isNotEmpty && k != '-')
                        .toList()
                      ..sort(
                        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
                      );
                    for (final k in extraKomplain) {
                      addKategori(k);
                    }
                  }
                  if (activeJenis != 'Komplain') {
                    final extraPermintaan = adminState.tickets
                        .where((t) => t.jenis == 'Permintaan')
                        .map((t) => t.kategori.trim())
                        .where((k) => k.isNotEmpty && k != '-')
                        .toList()
                      ..sort(
                        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
                      );
                    for (final k in extraPermintaan) {
                      addKategori(k);
                    }
                  }

                  final safeKategori = dynamicKategoriOptions.firstWhere(
                    (opt) =>
                        opt.toLowerCase() ==
                        adminState.selectedKategoriFilter.trim().toLowerCase(),
                    orElse: () => 'Semua Kategori',
                  );

                  final kategoriDropdown = GlassDropdownField<String>(
                    fieldKey: const ValueKey('admin-filter-kategori-dropdown'),
                    value: safeKategori,
                    items: dynamicKategoriOptions,
                    prefixIcon: Icons.category_outlined,
                    isActive: safeKategori != 'Semua Kategori',
                    menuMaxHeight: 340,
                    onChanged: (val) {
                      if (val == null) return;
                      _controller.setKategoriFilter(val);
                    },
                  );

                  if (!showStatusDropdown) {
                    if (constraints.maxWidth < 400) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          unitDropdown,
                          const SizedBox(height: 10),
                          kategoriDropdown,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: unitDropdown),
                        const SizedBox(width: 10),
                        Expanded(child: kategoriDropdown),
                      ],
                    );
                  }

                  final statusItems = <String>[
                    'Semua Status',
                    ..._statusOptions,
                  ];
                  final safeStatus = statusItems.firstWhere(
                    (opt) =>
                        opt.toLowerCase() ==
                        adminState.selectedStatusFilter.trim().toLowerCase(),
                    orElse: () => 'Semua Status',
                  );

                  final statusDropdown = GlassDropdownField<String>(
                    fieldKey: const ValueKey('admin-filter-status-dropdown'),
                    value: safeStatus,
                    items: statusItems,
                    prefixIcon: Icons.flag_outlined,
                    isActive: safeStatus != 'Semua Status',
                    menuMaxHeight: 340,
                    onChanged: (val) {
                      if (val == null) return;
                      _controller.setStatusFilter(val);
                    },
                  );

                  if (constraints.maxWidth >= 580) {
                    return Row(
                      children: [
                        Expanded(child: statusDropdown),
                        const SizedBox(width: 10),
                        Expanded(child: unitDropdown),
                        const SizedBox(width: 10),
                        Expanded(child: kategoriDropdown),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (constraints.maxWidth < 400) ...[
                        statusDropdown,
                        const SizedBox(height: 10),
                        unitDropdown,
                      ] else
                        Row(
                          children: [
                            Expanded(child: statusDropdown),
                            const SizedBox(width: 10),
                            Expanded(child: unitDropdown),
                          ],
                        ),
                      const SizedBox(height: 10),
                      kategoriDropdown,
                    ],
                  );
                },
              ),
              if (hasActiveCustomFilter) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _resetFilters,
                    style: TextButton.styleFrom(
                      foregroundColor: DashboardV2Tokens.primaryIcon(context),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded, size: 16),
                    label: const Text(
                      'Reset Filter',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),

      const SizedBox(height: 18),

      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    listHeading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: DashboardV2Tokens.primaryText(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  listHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ],
            ),
          ),
          if (isStaff) ...[
            const SizedBox(width: 10),
            GlassChip(
              key: const ValueKey('admin-open-laporan-btn'),
              label: 'Laporan',
              icon: Icons.assessment_outlined,
              selected: false,
              onSelected: (_) => _showComplaintReportSheet(),
            ),
          ],
        ],
      ),

      const SizedBox(height: 12),

      LiquidContentTransition(
        child: adminState.isRefreshing
            ? Skeletonizer(
                key: const ValueKey('admin-skeleton'),
                enabled: true,
                child: Column(
                  children: List.generate(
                    2,
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildTicketCard(
                        adminState.tickets.isNotEmpty
                            ? adminState.tickets.first
                            : _skeletonPlaceholderTicket,
                      ),
                    ),
                  ),
                ),
              )
            : filtered.isEmpty
                ? GlassSurface(
                    key: ValueKey('admin-empty-$activeTab'),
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
                          emptyTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                        if (hasActiveCustomFilter) ...[
                          const SizedBox(height: 12),
                          GlassButton(
                            variant: GlassButtonVariant.glass,
                            onPressed: _resetFilters,
                            label: 'Reset Filter',
                          ),
                        ] else if (activeTab != 'open') ...[
                          const SizedBox(height: 12),
                          GlassButton(
                            variant: GlassButtonVariant.glass,
                            onPressed: () => _controller.setKomplainTab('open'),
                            label: 'Lihat Tiket Open',
                          ),
                        ],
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
      if (adminState.hasMoreKomplain && !adminState.isRefreshing) ...[
        const SizedBox(height: 10),
        Center(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            isLoading: adminState.isLoadingMoreTickets,
            icon: Icons.expand_more_rounded,
            label:
                'Muat Tiket Lainnya (Hal. ${adminState.komplainPage}/${adminState.komplainLastPage})',
            onPressed: adminState.isLoadingMoreTickets
                ? null
                : () => _controller.loadMoreTickets(),
          ),
        ),
      ],
    ];
  }

  Future<void> _confirmStartProcess(AdminTicket ticket) async {
    final confirmed = await showGlassDialog<bool>(
      context: context,
      title: Text('Mulai Proses #${ticket.ticketNo}?'),
      content: const Text(
        'Apakah Anda yakin memproses tiket ini? Perhitungan KPI < 15 menit akan berjalan!',
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context, false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () => Navigator.pop(context, true),
            label: 'Mulai Proses',
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;

    final err = await _controller.startProcessTicket(ticket: ticket);
    if (!mounted) return;
    if (err != null) {
      showGlassSnackBar(
        context,
        message: err,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    LiquidHaptics.confirm();
    showGlassSnackBar(
      context,
      message: 'Tiket #${ticket.ticketNo} mulai diproses. Timer KPI berjalan.',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.play_circle_outline_rounded,
    );
  }

  Future<void> _confirmCompleteTicket(AdminTicket ticket) async {
    final isClosingOwnPart =
        ticket.statusId == 4 && ticket.canFinishMyAssignment;
    final confirmed = await showGlassDialog<bool>(
      context: context,
      title: Text(
        isClosingOwnPart
            ? 'Selesaikan Bagian Anda?'
            : 'Tandai Tiket Selesai?',
      ),
      content: Text(
        isClosingOwnPart
            ? 'Tiket #${ticket.ticketNo} sudah berstatus Selesai oleh teknisi lain. Perbarui status Anda ke Selesai agar rating Anda masuk (hasil kerja tetap tercatat). Lanjutkan?'
            : 'Tiket #${ticket.ticketNo} akan ditandai Menunggu Rating. Setelah pelapor memberikan rating, tiket otomatis dinyatakan Selesai. Lanjutkan?',
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context, false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () => Navigator.pop(context, true),
            label: isClosingOwnPart ? 'Ya, Selesaikan' : 'Ya, Selesai',
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;

    final err = await _controller.completeTicket(ticket: ticket);
    if (!mounted) return;
    if (err != null) {
      showGlassSnackBar(
        context,
        message: err,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    LiquidHaptics.confirm();
    showGlassSnackBar(
      context,
      message: isClosingOwnPart
          ? 'Penugasan Anda pada tiket #${ticket.ticketNo} berhasil ditandai Selesai.'
          : 'Tiket #${ticket.ticketNo} berhasil ditandai Selesai (Menunggu Rating).',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
    );
  }

  Future<void> _showPendingNoteDialog(AdminTicket ticket) async {
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final note = await showGlassDialog<String>(
      context: context,
      title: Text('Catatan Kendala #${ticket.ticketNo}'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tuliskan alasan/kendala mengapa tiket belum terselesaikan (status akan diubah ke Pending):',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            GlassTextFormField(
              controller: noteCtrl,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Contoh: Menunggu sparepart PSU dari gudang IT...',
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty) return 'Catatan kendala wajib diisi';
                if (text.length < 5) return 'Minimal 5 karakter';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(context, noteCtrl.text.trim());
              }
            },
            label: 'Simpan Pending',
          ),
        ),
      ],
    );
    FocusManager.instance.primaryFocus?.unfocus();
    Future.delayed(const Duration(milliseconds: 400), noteCtrl.dispose);

    if (note == null || note.isEmpty || !mounted) return;
    final err = await _controller.submitPendingNote(
      ticket: ticket,
      catatan: note,
    );
    if (!mounted) return;
    if (err != null) {
      showGlassSnackBar(
        context,
        message: err,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    LiquidHaptics.confirm();
    showGlassSnackBar(
      context,
      message: 'Catatan kendala disimpan & status diubah ke Pending.',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.check_circle_rounded,
    );
  }

  Future<void> _confirmJoinTicket(AdminTicket ticket) async {
    final currentTechs = ticket.assignedTeknisiNames.isNotEmpty
        ? ticket.assignedTeknisiNames.join(', ')
        : 'Teknisi bertugas';
    final confirmed = await showGlassDialog<bool>(
      context: context,
      title: Text('Gabung Tangani #${ticket.ticketNo}?'),
      content: Text(
        'Anda akan ditambahkan ke tim penanganan tiket ini bersama $currentTechs. Lanjutkan?',
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context, false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.primary,
            icon: Icons.group_add_rounded,
            onPressed: () => Navigator.pop(context, true),
            label: 'Ya, Gabung',
          ),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;

    final err = await _controller.joinTicket(ticket: ticket);
    if (!mounted) return;
    if (err != null) {
      showGlassSnackBar(
        context,
        message: err,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }
    LiquidHaptics.confirm();
    showGlassSnackBar(
      context,
      message: 'Anda berhasil bergabung menangani tiket #${ticket.ticketNo}.',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.group_add_rounded,
    );
  }

  Future<void> _showComplaintReportSheet() async {
    LiquidHaptics.tap();
    await showGlassBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final maxH = MediaQuery.sizeOf(ctx).height * 0.88;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: ComplaintReport(
            showHeader: true,
            inModalSheet: true,
            onClose: () => Navigator.pop(ctx),
          ),
        );
      },
    );
  }

  Widget _buildTicketCard(AdminTicket ticket) {
    final session = ref.read(authSessionProvider);
    final isAdminOnly = session.isAdminOnly;
    final isKomplain = ticket.jenis == 'Komplain';
    final isMyTicket = isKomplain && ticket.isAssignedToUser(session.userId);
    final canStart = !isAdminOnly &&
        isKomplain &&
        ticket.canStartProcess &&
        !ticket.isExpired;
    // Server 8002 hanya mengizinkan tambah teknisi (status_id=8) sebelum tiket
    // masuk ke Proses (2) atau Pending (3).
    final canJoin = !isAdminOnly &&
        isKomplain &&
        !ticket.isExpired &&
        session.isTechnician &&
        !isMyTicket &&
        ticket.statusId == 8;
    final canComplete = !isAdminOnly &&
        isKomplain &&
        !canStart &&
        !canJoin &&
        (ticket.canFinishMyAssignment ||
            (!ticket.isClosedOrExpired &&
                (session.userId == 0 || isMyTicket)));
    final canPending = !isAdminOnly &&
        isKomplain &&
        (ticket.statusId == 8 || ticket.statusId == 2 || ticket.statusId == 3) &&
        !ticket.isClosedOrExpired &&
        (isMyTicket || session.userId == 0);
    // Role Admin (bukan teknisi) hanya mengatur Penugasan awal saat Komplain
    // berstatus Dibuat (status_id == 1); tidak memiliki tombol Tindak Lanjut.
    final showFollowUp = !isAdminOnly ||
        !isKomplain ||
        (ticket.statusId == 1 && !ticket.isExpired);

    return AdminTicketCard(
      ticket: ticket,
      isMyTicket: isMyTicket,
      statusBgColor: _statusBgColor(ticket.effectiveStatus),
      statusTextColor: _statusTextColor(ticket.effectiveStatus),
      priorityBgColor: _priorityBgColor(ticket.prioritas),
      priorityTextColor: _priorityTextColor(ticket.prioritas),
      onTindakLanjut: showFollowUp ? () => _showTindakLanjutSheet(ticket) : null,
      onDetailHistori: () => _showDetailHistoriDialog(ticket),
      onJoinTicket: canJoin ? () => _confirmJoinTicket(ticket) : null,
      onStartProcess: canStart ? () => _confirmStartProcess(ticket) : null,
      onMarkComplete: canComplete ? () => _confirmCompleteTicket(ticket) : null,
      onPendingNote: canPending ? () => _showPendingNoteDialog(ticket) : null,
    );
  }
}

/// Bottom sheet Filter Unit Kerja dengan fitur pencarian & kontras tinggi
/// namun tetap selaras dengan estetika Liquid Glass v2.
class _UnitFilterSheet extends StatefulWidget {
  const _UnitFilterSheet({
    required this.units,
    required this.selectedUnit,
  });

  final List<String> units;
  final String selectedUnit;

  @override
  State<_UnitFilterSheet> createState() => _UnitFilterSheetState();
}

class _UnitFilterSheetState extends State<_UnitFilterSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark
        ? LiquidGlassTokens.kemenkesTurquoiseMedium
        : LiquidGlassTokens.kemenkesTeal;
    final primaryText =
        isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final secondaryText =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final sheetFill =
        isDark ? const Color(0xED101F35) : const Color(0xF5F8FCFF);
    final itemSurface = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.82);
    final itemBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFF0F294A).withValues(alpha: 0.08);

    final q = _query.trim().toLowerCase();
    final filtered = widget.units.where((unit) {
      if (q.isEmpty) return true;
      return unit.toLowerCase().contains(q);
    }).toList();

    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.78;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          decoration: BoxDecoration(
            color: sheetFill,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.96),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.35)
                    : const Color(0xFF0F294A).withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.apartment_rounded,
                          size: 20,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Filter Unit Kerja',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${filtered.length} pilihan tersedia',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        icon: Icon(Icons.close_rounded, color: primaryText),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                // Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: GlassTextFormField(
                    key: const ValueKey('unit-filter-search-field'),
                    controller: _searchCtrl,
                    onChanged: (val) => setState(() => _query = val),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari unit kerja atau ruangan...',
                      hintStyle: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: secondaryText,
                      ),
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.white.withValues(alpha: 0.94),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: accent,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: Icon(
                                Icons.close_rounded,
                                size: 19,
                                color: secondaryText,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.22)
                              : const Color(0xFF0F294A).withValues(alpha: 0.14),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accent, width: 1.5),
                      ),
                    ),
                  ),
                ),

                Divider(height: 1, color: itemBorder),

                // List Unit Kerja
                Flexible(
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 36,
                                color: secondaryText,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Unit kerja "$_query" tidak ditemukan',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: primaryText,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton.icon(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: accent,
                                ),
                                icon: const Icon(
                                  Icons.restart_alt_rounded,
                                  size: 17,
                                ),
                                label: const Text(
                                  'Hapus Pencarian',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 6),
                          itemBuilder: (ctx, index) {
                            final unit = filtered[index];
                            final isSelected = widget.selectedUnit == unit;
                            final isAllOption = unit == 'Semua Unit';
                            return Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                splashColor: accent.withValues(alpha: 0.14),
                                onTap: () => Navigator.pop(ctx, unit),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 50,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? accent.withValues(
                                            alpha: isDark ? 0.24 : 0.13,
                                          )
                                        : itemSurface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? accent.withValues(alpha: 0.50)
                                          : itemBorder,
                                      width: isSelected ? 1.2 : 0.9,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isAllOption
                                            ? Icons.layers_outlined
                                            : Icons.apartment_rounded,
                                        size: 18,
                                        color: isSelected
                                            ? accent
                                            : secondaryText,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          unit,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            height: 1.25,
                                            color: isSelected
                                                ? (isDark
                                                    ? Colors.white
                                                    : LiquidGlassTokens
                                                        .kemenkesTeal)
                                                : primaryText,
                                          ),
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(width: 8),
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: accent,
                                          size: 20,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
