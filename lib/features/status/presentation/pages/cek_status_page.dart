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

class _CekStatusPageState extends ConsumerState<CekStatusPage> {
  final TextEditingController trackingController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  String? searchedCode;
  TicketDetail? ticketDetail;
  String? ticketType;
  bool isSearching = false;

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
      return UnitRequestDetail(code: searchedCode!, result: ticketDetail!);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final statusText = isDummy
        ? 'Sedang Diproses'
        : _ticketValue(
            const ['status', 'status_name', 'nama_status'],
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
              GlassChip(
                label: statusText,
                selected: true,
                onSelected: null,
                icon: Icons.lens,
              ),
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
            const SizedBox(height: 12),
            GlassButton(
              variant: GlassButtonVariant.destructive,
              icon: Icons.cancel_outlined,
              label: 'Batalkan Tiket',
              onPressed: () => _showUserCancelDialog(),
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
              final status = item['status'] ??
                  item['status_name'] ??
                  item['nama_status'] ??
                  'Pembaruan';
              final note = item['keterangan'] ?? item['catatan'] ?? '';
              final date = item['created_at'] ?? item['tanggal'] ?? '';
              final author = item['user_name']?.toString().trim() ?? '';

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
    final statusId = int.tryParse('${detail['status_id']}') ?? 0;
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
    phoneCtrl.dispose();
    reasonCtrl.dispose();

    if (cancelled == true && mounted) {
      showGlassSnackBar(
        context,
        message: 'Tiket #$code berhasil dibatalkan.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
      await submitTracking();
    }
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
    }
  }

  String _ticketValue(List<String> keys, [String fallback = 'Tidak tersedia']) {
    final detail = ticketDetail?.detail;
    for (final key in keys) {
      final value = detail?[key];
      if (value != null && value.toString().isNotEmpty) return value.toString();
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
