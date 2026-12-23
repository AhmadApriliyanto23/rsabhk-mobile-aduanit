import 'dart:async';

import 'package:flutter/material.dart';
import 'unit_request_detail.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/services/api_service.dart';

class CekStatusPage extends ConsumerStatefulWidget {
  const CekStatusPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<CekStatusPage> createState() => _CekStatusPageState();
}

class _CekStatusPageState extends ConsumerState<CekStatusPage>
    with WidgetsBindingObserver {
  final TextEditingController trackingController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String? searchedCode;
  TicketDetail? ticketDetail;
  String? ticketType;
  bool isSearching = false;
  bool _isLoadingList = false;
  List<Map<String, dynamic>> _ticketList = const [];
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_loadTicketList);
    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _loadTicketList(silent: true),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadTicketList(silent: true);
    }
  }

  Future<void> _loadTicketList({bool silent = false}) async {
    if (!mounted) return;
    final session = ref.read(authSessionProvider);
    if (!session.isAuthenticated) return;
    if (!silent) {
      setState(() => _isLoadingList = true);
    }
    try {
      final api = ref.read(apiServiceProvider);
      final combined = <Map<String, dynamic>>[];

      if (session.isAdmin) {
        final results = await Future.wait<dynamic>([
          api.admin
              .complaints(page: 1, perPage: 50)
              .then((r) => r.items.map((e) => e.raw).toList())
              .catchError((_) => <Map<String, dynamic>>[]),
          api
              .getAdminPermintaanList()
              .catchError((_) => <Map<String, dynamic>>[]),
        ]);
        for (final row in results[0] as List<Map<String, dynamic>>) {
          combined.add({...row, 'jenis': 'Komplain'});
        }
        for (final row in results[1] as List<Map<String, dynamic>>) {
          combined.add({...row, 'jenis': 'Permintaan'});
        }
      } else {
        final res = await api.getMyTickets(
          page: 1,
          userId: session.userId,
          accountName: (session.profile?.name.isNotEmpty ?? false)
              ? session.profile!.name
              : session.displayName,
          accountPhone: session.profile?.noTelepon,
          accountEmail: (session.profile?.email.isNotEmpty ?? false)
              ? session.profile!.email
              : session.email,
          accountUsername: session.username,
        );
        combined.addAll(res.tickets);
      }

      combined.sort((a, b) {
        final da = DateTime.tryParse('${a['created_at'] ?? ''}');
        final db = DateTime.tryParse('${b['created_at'] ?? ''}');
        if (da != null && db != null) return db.compareTo(da);
        return 0;
      });

      if (!mounted) return;
      setState(() {
        _ticketList = combined;
        _isLoadingList = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingList = false);
    }
  }

  String _listStatusLabel(Map<String, dynamic> t) {
    final isPerm =
        (t['jenis']?.toString().toLowerCase() ?? '') == 'permintaan';
    final sid = int.tryParse('${t['status_id'] ?? t['status_form']}');
    if (!isPerm && sid == 4) {
      final isRated = (num.tryParse('${t['rating']}') ?? 0) > 0 ||
          (t['ulasan_at']?.toString().trim().isNotEmpty ?? false);
      return isRated ? 'Selesai' : 'Menunggu Rating';
    }
    if (!isPerm && sid == 7) return 'Selesai oleh User';
    final display = extractStatusLabel(
      t['display_status'] ?? t['status_name'] ?? t['status'],
    );
    if (display.isNotEmpty) {
      if (display.toLowerCase().contains('batal')) return 'Dibatalkan';
      return display;
    }
    return switch (sid) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 => isPerm ? 'Selesai' : 'Pending',
      4 => isPerm ? 'Ditolak' : 'Menunggu Rating',
      5 => 'Dibatalkan',
      6 => 'Hangus',
      7 => 'Selesai oleh User',
      8 => 'Ditugaskan',
      _ => '-',
    };
  }

  Future<void> _selectTicketFromList(Map<String, dynamic> ticket) async {
    final code = (ticket['ticket_no'] ?? ticket['no_tiket'] ?? '')
        .toString()
        .trim();
    if (code.isEmpty) return;
    LiquidHaptics.selection();
    trackingController.text = code;
    await submitTracking();
  }

  Future<void> submitTracking() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      setState(() {
        isSearching = true;
        searchedCode = null;
        ticketDetail = null;
        ticketType = null;
      });

      try {
        final code = trackingController.text.trim();
        late final TicketDetail result;
        late final String detectedType;
        try {
          result = await ref.read(apiServiceProvider).getPermintaanStatus(code);
          detectedType = 'Permintaan';
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
          result = await ref.read(apiServiceProvider).getKomplainStatus(code);
          detectedType = 'Komplain';
        }
        if (!mounted) return;
        setState(() {
          searchedCode = code;
          ticketDetail = result;
          ticketType = detectedType;
          isSearching = false;
        });
        LiquidHaptics.confirm();
        showGlassSnackBar(
          context,
          message: 'Data tiket $code berhasil dimuat',
          icon: Icons.check_circle_rounded,
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() {
          ticketDetail = null;
          searchedCode = null;
          isSearching = false;
        });
        showGlassSnackBar(
          context,
          message: e.message,
          icon: Icons.error_outline_rounded,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() {
          ticketDetail = null;
          searchedCode = null;
          isSearching = false;
        });
        showGlassSnackBar(
          context,
          message: 'Gagal terhubung ke server: $e',
          icon: Icons.cloud_off_rounded,
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    trackingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final titleText = ticketType == null
        ? 'Cek Status Tiket'
        : 'Cek Status $ticketType';

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search Glass Card (aktif glass 2/2)
        LiquidStaggeredEntrance(
          index: 0,
          child: GlassCard(
            quality: widget.embedded
                ? GlassQuality.fallback
                : GlassQuality.standard,
            borderRadius: BorderRadius.circular(28),
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: isDark
                                      ? [
                                          Colors.white.withValues(alpha: 0.16),
                                          Colors.white.withValues(alpha: 0.06),
                                        ]
                                      : [
                                          Colors.white.withValues(alpha: 0.96),
                                          Colors.white.withValues(alpha: 0.55),
                                        ],
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.24)
                                      : Colors.white,
                                  width: 1.0,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    offset: Offset(0, 4),
                                    blurRadius: 12,
                                    color: Color.fromRGBO(30, 70, 150, 0.10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.manage_search_rounded,
                                color: accent,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    titleText,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: DashboardV2Tokens.primaryText(
                                            context,
                                          ),
                                          letterSpacing: -0.3,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lacak proses tiket permohonan atau komplain',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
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
                        const SizedBox(height: 20),

                        // Input & Submit Button
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final largeText = MediaQuery.textScalerOf(context)
                                    .scale(14) >
                                16.8;
                            if (constraints.maxWidth < 340 || largeText) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  buildTextField(),
                                  const SizedBox(height: 12),
                                  buildSubmitButton(),
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: buildTextField()),
                                const SizedBox(width: 10),
                                buildSubmitButton(),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Skeleton loading & Result transition
              LiquidContentTransition(
                child: isSearching
                    ? Padding(
                        key: const ValueKey('tracking-skeleton'),
                        padding: const EdgeInsets.only(top: 20),
                        child: Skeletonizer(
                          enabled: true,
                          child: buildTrackingResultCard(isDummy: true),
                        ),
                      )
                    : (searchedCode != null && ticketDetail != null)
                        ? Padding(
                            key: ValueKey('tracking-result-$searchedCode'),
                            padding: const EdgeInsets.only(top: 20),
                            child: buildTrackingResultCard(),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey('tracking-idle'),
                          ),
              ),

              const SizedBox(height: 18),
              _buildAutoTicketListSection(context, isDark, accent),

              if (!widget.embedded) ...[
                const SizedBox(height: 28),

                // Kembali Button
                LiquidStaggeredEntrance(
                  index: 1,
                  child: Center(
                    child: GlassButton(
                      variant: GlassButtonVariant.glass,
                      onPressed: () {
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                      label: 'Kembali',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
          );

    if (widget.embedded) {
      return content;
    }

    return GlassScaffold(
      appBar: GlassAppBar(
        title: Text(
          ticketType == null ? 'Pelacakan Tiket' : 'Pelacakan $ticketType',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: content,
        ),
      ),
    );
  }

  Widget buildTextField() {
    return GlassTextFormField(
      controller: trackingController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Masukkan nomor tiket (contoh: A00000004)',
        prefixIcon: Icon(
          Icons.qr_code_scanner_rounded,
          color: DashboardV2Tokens.primaryIcon(context),
          size: 20,
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Masukkan kode tracking';
        }
        return null;
      },
    );
  }

  Widget buildSubmitButton() {
    return GlassButton(
      onPressed: isSearching ? null : submitTracking,
      isLoading: isSearching,
      label: 'Submit',
    );
  }

  Widget buildTrackingResultCard({bool isDummy = false}) {
    if (!isDummy && ticketType == 'Permintaan' && ticketDetail != null) {
      return UnitRequestDetail(
        code: searchedCode!,
        result: ticketDetail!,
        onCancel: _canUserCancelCurrentTicket() ? _showUserCancelDialog : null,
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final statusText = isDummy
        ? 'Sedang Diproses'
        : _ticketValue(
            const ['display_status', 'status', 'status_name', 'nama_status'],
            'Status tidak tersedia',
          );

    return GlassCard(
      quality: GlassQuality.fallback,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status ${ticketType ?? 'Tiket'}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${isDummy ? 'TKT-2026-9999' : searchedCode}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              TicketStatusBadge(status: statusText),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
                .withValues(alpha: 0.10),
          ),
          const SizedBox(height: 16),
          buildInfoRow(
            Icons.calendar_today_rounded,
            'Tanggal Pengajuan',
            isDummy
                ? '20-11-2026'
                : _ticketValue(
                    const ['created_at', 'tanggal', 'tanggal_pengajuan']),
          ),
          const SizedBox(height: 12),
          buildInfoRow(
            Icons.domain_rounded,
            'Unit Kerja',
            isDummy
                ? 'Instalasi Sistem Informasi'
                : _ticketValue(const [
                    'unit_kerja',
                    'unit_kerja_internal',
                    'ruangan',
                  ]),
          ),
          const SizedBox(height: 12),
          buildInfoRow(
            Icons.assignment_turned_in_rounded,
            'Jenis Layanan',
            isDummy
                ? 'Perbaikan Jaringan'
                : _ticketValue(const ['permintaan', 'jenis_permintaan']),
          ),
          const SizedBox(height: 12),
          buildInfoRow(
            Icons.notes_rounded,
            'Keterangan',
            isDummy
                ? 'Pemeriksaan switch dan router instalasi'
                : _ticketValue(const ['keterangan', 'deskripsi']),
          ),
          if (!isDummy && ticketDetail?.detail['is_expired'] == true) ...[
            const SizedBox(height: 12),
            buildInfoRow(
              Icons.timer_off_outlined,
              'Sesi Tiket 24 Jam',
              'Hangus / Expired (melewati batas 24 jam)',
            ),
          ] else if (!isDummy &&
              ((ticketDetail?.detail['remaining_seconds'] as num?)?.toInt() ??
                      0) >
                  0) ...[
            const SizedBox(height: 12),
            Builder(
              builder: (_) {
                final sec =
                    (ticketDetail!.detail['remaining_seconds'] as num).toInt();
                final h = sec ~/ 3600;
                final m = (sec % 3600) ~/ 60;
                return buildInfoRow(
                  Icons.hourglass_bottom_rounded,
                  'Sisa Waktu Sesi 24 Jam',
                  '$h jam $m menit',
                );
              },
            ),
          ],
          if (!isDummy &&
              (ticketDetail?.detail['pending_note']?.toString().trim().isNotEmpty ??
                  false)) ...[
            const SizedBox(height: 12),
            buildInfoRow(
              Icons.report_problem_outlined,
              'Catatan Kendala (${ticketDetail?.detail['pending_note_by'] ?? 'Teknisi'})',
              '${ticketDetail!.detail['pending_note']} ${ticketDetail!.detail['pending_at'] != null ? "• ${ticketDetail!.detail['pending_at']}" : ""}',
            ),
          ],
          if (!isDummy &&
              (ticketDetail?.detail['completed_by']?.toString().trim().isNotEmpty ??
                  false)) ...[
            const SizedBox(height: 12),
            buildInfoRow(
              Icons.verified_outlined,
              'Diselesaikan Oleh',
              '${ticketDetail!.detail['completed_by']} ${ticketDetail!.detail['selesai_at'] != null ? "• ${ticketDetail!.detail['selesai_at']}" : ""}',
            ),
          ],
          if (!isDummy &&
              ticketType == 'Komplain' &&
              ticketDetail?.detail['can_review'] == true) ...[
            const SizedBox(height: 16),
            GlassButton(
              variant: GlassButtonVariant.primary,
              icon: Icons.star_rate_rounded,
              label: 'Beri Ulasan & Rating',
              onPressed: () => _showRatingDialog(),
            ),
          ],
          if (!isDummy && _canUserCancelCurrentTicket()) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _showUserCancelDialog,
                icon: const Icon(Icons.cancel_outlined, size: 19),
                label: const Text(
                  'Batalkan Tiket',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: const Color(0xFFDC2626),
                  backgroundColor: const Color(0xFFDC2626).withValues(
                    alpha: isDark ? 0.16 : 0.08,
                  ),
                  side: const BorderSide(
                    color: Color(0xFFDC2626),
                    width: 1.4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],

          if (!isDummy && (ticketDetail?.history.isNotEmpty ?? false)) ...[
            const SizedBox(height: 18),
            Divider(
              height: 1,
              color: (isDark ? Colors.white : DashboardV2Tokens.textPrimary)
                  .withValues(alpha: 0.10),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 18,
                  color: accent,
                ),
                const SizedBox(width: 8),
                Text(
                  'Histori Tiket',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...ticketDetail!.history.asMap().entries.map((entry) {
              final item = entry.value;
              final status = extractStatusLabel(
                item['status'] ?? item['status_name'] ?? item['nama_status'],
                fallback: 'Pembaruan',
              );
              final rawNote = item['keterangan'] ?? item['catatan'];
              final note = (rawNote is Map || rawNote is List)
                  ? ''
                  : (rawNote?.toString().trim() ?? '');
              final rawDate = item['created_at'] ?? item['tanggal'];
              final date = (rawDate is Map || rawDate is List)
                  ? ''
                  : (rawDate?.toString().trim() ?? '');
              final rawAuthor = item['user_name'];
              final author = (rawAuthor is Map || rawAuthor is List)
                  ? ''
                  : (rawAuthor?.toString().trim() ?? '');

              return LiquidStaggeredEntrance(
                index: entry.key,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : Colors.white)
                        .withValues(alpha: isDark ? 0.08 : 0.72),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (isDark ? Colors.white : Colors.white)
                          .withValues(alpha: isDark ? 0.16 : 0.90),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 5, right: 10),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    author.isNotEmpty
                                        ? '$status • $author'
                                        : status.toString(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: DashboardV2Tokens.primaryText(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                if (date.toString().isNotEmpty)
                                  Text(
                                    date.toString(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: DashboardV2Tokens.chevronColor(
                                        context,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (note.toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                note.toString(),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: DashboardV2Tokens.subtitleText(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  bool _canUserCancelCurrentTicket() {
    final detail = ticketDetail?.detail;
    if (detail == null) return false;
    var statusId = int.tryParse('${detail['status_id'] ?? detail['status_form']}') ?? 0;
    if (statusId == 0) {
      final st = extractStatusLabel(
        detail['display_status'] ??
            detail['status_name'] ??
            detail['nama_status'] ??
            detail['status'],
      ).toLowerCase();
      if (st.contains('batal') || st.contains('tolak')) {
        statusId = 5;
      } else if (st.contains('selesai') || st.contains('ulasan') || st.contains('dinilai')) {
        statusId = 4;
      } else if (st.contains('pending')) {
        statusId = 3;
      } else if (st.contains('tugas') || st.contains('assign')) {
        statusId = 8;
      } else if (st.contains('proses')) {
        statusId = 2;
      } else if (st.contains('buat') || st.contains('baru') || st.contains('open')) {
        statusId = 1;
      }
    }
    if (ticketType == 'Komplain') {
      return statusId == 1 || statusId == 3 || statusId == 8;
    }
    if (ticketType == 'Permintaan') {
      return statusId == 1 || statusId == 2;
    }
    return false;
  }

  Future<void> _showUserCancelDialog() async {
    final code = searchedCode;
    final detail = ticketDetail?.detail;
    if (code == null || code.isEmpty || detail == null) return;
    final phoneCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    bool isSubmitting = false;

    final cancelled = await showGlassDialog<bool>(
      context: context,
      title: Text('Batalkan $ticketType #$code'),
      content: StatefulBuilder(
        builder: (ctx, setDialogState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Masukkan 4 digit terakhir No. Telepon pelapor dan alasan pembatalan.',
              style: TextStyle(
                fontSize: 12.5,
                color: DashboardV2Tokens.subtitleText(ctx),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: '4 Digit Terakhir No. HP',
                hintText: 'Contoh: 5678',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Alasan Pembatalan',
                hintText: 'Jelaskan alasan pembatalan tiket...',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed:
                      isSubmitting ? null : () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: LiquidGlassTokens.accentRed,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final hp = phoneCtrl.text.trim();
                          final reason = reasonCtrl.text.trim();
                          if (hp.length < 4 || reason.isEmpty) {
                            showGlassSnackBar(
                              ctx,
                              message:
                                  '4 digit terakhir No. HP dan alasan wajib diisi.',
                              icon: Icons.warning_amber_rounded,
                            );
                            return;
                          }
                          final sure = await showGlassDialog<bool>(
                            context: ctx,
                            title: const Text('Konfirmasi Pembatalan'),
                            content: Text(
                              'Apakah Anda yakin ingin membatalkan $ticketType #$code? '
                              'Tiket yang sudah dibatalkan tidak dapat diproses kembali.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Kembali'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: LiquidGlassTokens.accentRed,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Ya, Batalkan'),
                              ),
                            ],
                          );
                          if (sure != true || !ctx.mounted) return;
                          setDialogState(() => isSubmitting = true);
                          try {
                            final api = ref.read(apiServiceProvider);
                            if (ticketType == 'Permintaan') {
                              await api.userCancelPermintaan(
                                ticketNo: code,
                                permintaanId:
                                    detail['permintaan_id'] ?? detail['id'],
                                validasiNohp: hp,
                                keterangan: reason,
                              );
                            } else {
                              await api.userCancelKomplain(
                                ticketNo: code,
                                komplainId:
                                    detail['komplain_id'] ?? detail['id'],
                                validasiNohp: hp,
                                keteranganBatal: reason,
                              );
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            setDialogState(() => isSubmitting = false);
                            if (ctx.mounted) {
                              showGlassSnackBar(
                                ctx,
                                message: e.message,
                                backgroundColor: LiquidGlassTokens.accentRed,
                                icon: Icons.error_outline_rounded,
                              );
                            }
                          } catch (_) {
                            setDialogState(() => isSubmitting = false);
                            if (ctx.mounted) {
                              showGlassSnackBar(
                                ctx,
                                message: 'Gagal membatalkan tiket. Coba lagi.',
                                backgroundColor: LiquidGlassTokens.accentRed,
                                icon: Icons.error_outline_rounded,
                              );
                            }
                          }
                        },
                  child: Text(
                    isSubmitting ? 'Memproses...' : 'Batalkan Tiket',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      phoneCtrl.dispose();
      reasonCtrl.dispose();
    });

    if (cancelled == true && mounted) {
      showGlassSnackBar(
        context,
        message: 'Tiket #$code berhasil dibatalkan.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      await submitTracking();
      await _loadTicketList();
    }
  }

  Widget _buildAutoTicketListSection(
    BuildContext context,
    bool isDark,
    Color accent,
  ) {
    final session = ref.watch(authSessionProvider);
    if (!session.isAuthenticated) return const SizedBox.shrink();

    final query = trackingController.text.trim().toLowerCase();
    final shown = query.isEmpty
        ? _ticketList
        : _ticketList.where((t) {
            final hay = [
              t['ticket_no'],
              t['kerusakan'],
              t['permintaan'],
              t['unit_kerja'],
              t['pic'],
              t['jenis'],
            ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
            return hay.contains(query);
          }).toList();

    final sectionTitle = session.isAdmin
        ? 'Semua Tiket (${shown.length})'
        : 'Tiket Akun Anda (${shown.length})';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                sectionTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Muat ulang daftar tiket',
              onPressed: _isLoadingList ? null : _loadTicketList,
              icon: Icon(Icons.refresh_rounded, size: 20, color: accent),
            ),
          ],
        ),
        if (_isLoadingList)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: LinearProgressIndicator(minHeight: 3),
          )
        else if (shown.isEmpty)
          GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.simulated,
            borderRadius: BorderRadius.circular(18),
            padding: const EdgeInsets.all(16),
            child: Text(
              query.isNotEmpty
                  ? 'Tidak ada tiket yang cocok dengan "$query".'
                  : (session.isAdmin
                      ? 'Belum ada data tiket.'
                      : 'Belum ada tiket yang terdaftar pada akun Anda.'),
              style: TextStyle(
                fontSize: 12.5,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          )
        else
          for (final item in shown) ...[
            Builder(
              builder: (context) {
                final isPerm =
                    (item['jenis']?.toString().toLowerCase() ?? '') ==
                        'permintaan';
                final badgeColor = isPerm
                    ? const Color(0xFF0284C7)
                    : const Color(0xFFD97706);
                final ticketNo =
                    (item['ticket_no'] ?? item['no_tiket'] ?? '-').toString();
                final judul = (item['kerusakan'] ??
                        item['judul'] ??
                        item['permintaan'] ??
                        'Tiket IT')
                    .toString();
                final unit = (item['unit_kerja'] ?? '-').toString();
                final created = (item['created_at'] ?? '').toString();
                final isActive = searchedCode == ticketNo;

                return GlassSurface(
                  variant: GlassSurfaceVariant.frosted,
                  tier: GlassSurfaceTier.simulated,
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 10),
                  onTap: () => _selectTicketFromList(item),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: badgeColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isPerm
                                      ? Icons.description_outlined
                                      : Icons.build_outlined,
                                  size: 13,
                                  color: badgeColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isPerm ? 'Permintaan' : 'Komplain',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: badgeColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '#$ticketNo',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: isActive
                                    ? accent
                                    : DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                          ),
                          TicketStatusBadge(
                            status: _listStatusLabel(item),
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [unit, if (created.isNotEmpty) created].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: DashboardV2Tokens.subtitleText(context),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
      ],
    );
  }

  Future<void> _showRatingDialog() async {
    final code = searchedCode;
    if (code == null || ticketDetail == null) return;
    final ratingTechs = (ticketDetail!.detail['rating_teknisi'] as List? ?? [])
        .whereType<Map>()
        .map((e) => e['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    // Tidak ada nilai default agar user tidak memberikan rating tanpa sadar.
    int selectedStars = 0;
    final Set<String> selectedCategories = <String>{};
    final ulasanCtrl = TextEditingController();
    bool isSubmitting = false;

    const categories = [
      'Cepat & Tuntas',
      'Responsif',
      'Ramah & Profesional',
      'Sesuai Permintaan',
      'Sesuai Estimasi',
      'Perlu Peningkatan',
    ];

    final saved = await showGlassDialog<bool>(
      context: context,
      title: Text('Beri Ulasan #$code'),
      content: StatefulBuilder(
        builder: (ctx, setModalState) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ratingTechs.length > 1
                      ? 'Teknisi yang Dinilai (${ratingTechs.length} orang):'
                      : 'Teknisi yang Dinilai:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.subtitleText(ctx),
                  ),
                ),
                const SizedBox(height: 6),
                if (ratingTechs.isEmpty)
                  Text(
                    'Tim Helpdesk IT RSAB',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryIcon(ctx),
                    ),
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ratingTechs
                        .map(
                          (name) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: DashboardV2Tokens.primaryIcon(ctx)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.primaryIcon(ctx),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    return IconButton(
                      tooltip: '$star bintang',
                      onPressed: () => setModalState(() => selectedStars = star),
                      icon: Icon(
                        star <= selectedStars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: const Color(0xFFF59E0B),
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: categories.map((cat) {
                    final isSelected = selectedCategories.contains(cat);
                    return GlassChip(
                      label: cat,
                      selected: isSelected,
                      onSelected: (_) => setModalState(() {
                        if (isSelected) {
                          selectedCategories.remove(cat);
                        } else {
                          selectedCategories.add(cat);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                GlassTextFormField(
                  controller: ulasanCtrl,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Komentar tambahan (opsional)...',
                  ),
                ),
              ],
            ),
          );
        },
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
          child: StatefulBuilder(
            builder: (ctx, setBtnState) => GlassButton(
              variant: GlassButtonVariant.primary,
              isLoading: isSubmitting,
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (selectedStars == 0) {
                        showGlassSnackBar(
                          context,
                          message: 'Pilih jumlah bintang terlebih dahulu.',
                          icon: Icons.error_outline_rounded,
                        );
                        return;
                      }
                      if (selectedCategories.isEmpty) {
                        showGlassSnackBar(
                          context,
                          message: 'Pilih minimal 1 kategori penilaian.',
                          icon: Icons.error_outline_rounded,
                        );
                        return;
                      }
                      setBtnState(() => isSubmitting = true);
                      try {
                        await ref.read(apiServiceProvider).submitUlasan(
                          ticketNo: code,
                          komplainId: ticketDetail?.detail['komplain_id'] ??
                              ticketDetail?.detail['id'],
                          rating: selectedStars,
                          ulasanKategori: selectedCategories.join(', '),
                          ulasan: ulasanCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setBtnState(() => isSubmitting = false);
                        if (mounted) {
                          showGlassSnackBar(
                            context,
                            message: 'Gagal mengirim ulasan: $e',
                            icon: Icons.error_outline_rounded,
                          );
                        }
                      }
                    },
              label: 'Kirim Ulasan',
            ),
          ),
        ),
      ],
    );
    Future.delayed(const Duration(milliseconds: 300), ulasanCtrl.dispose);

    if (saved == true && mounted) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Terima kasih! Ulasan Anda berhasil disimpan.',
        icon: Icons.check_circle_rounded,
      );
      await submitTracking();
      unawaited(_loadTicketList(silent: true));
    }
  }

  String _ticketValue(List<String> keys, [String fallback = 'Tidak tersedia']) {
    final detail = ticketDetail?.detail;
    for (final key in keys) {
      final value = detail?[key];
      if (value == null) continue;
      final text = value is Map
          ? extractStatusLabel(value)
          : value.toString().trim();
      if (text.isNotEmpty && text.toLowerCase() != 'null') return text;
    }
    return fallback;
  }

  Widget buildInfoRow(IconData icon, String title, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.06),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.96),
                      Colors.white.withValues(alpha: 0.58),
                    ],
            ),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.20)
                  : Colors.white,
            ),
            boxShadow: const [
              BoxShadow(
                offset: Offset(0, 3),
                blurRadius: 8,
                color: Color.fromRGBO(30, 70, 150, 0.08),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: 17,
            color: DashboardV2Tokens.primaryIcon(context),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
