import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../core/ui/components/components.dart';
import '../core/ui/glass/liquid_glass_surface.dart';
import '../core/ui/shell/glass_app_bar.dart';
import '../core/ui/shell/glass_scaffold.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../services/api_service.dart';

class CekStatusPage extends StatefulWidget {
  const CekStatusPage({super.key});

  @override
  State<CekStatusPage> createState() => _CekStatusPageState();
}

class _CekStatusPageState extends State<CekStatusPage> {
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
          result = await ApiService.instance.getPermintaanStatus(code);
          detectedType = 'Permintaan';
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
          result = await ApiService.instance.getKomplainStatus(code);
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
    final titleText = ticketType == null
        ? 'Cek Status Tiket'
        : 'Cek Status $ticketType';

    return GlassScaffold(
      appBar: GlassAppBar(
        title: Text(ticketType == null ? 'Pelacakan Tiket' : 'Pelacakan $ticketType'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Search Glass Card
              LiquidStaggeredEntrance(
                index: 0,
                child: GlassCard(
                  quality: GlassQuality.premium,
                  borderRadius: LiquidGlassTokens.borderRadiusXl,
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: LiquidGlassTokens.primaryBlue
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.manage_search_rounded,
                                color: LiquidGlassTokens.primaryBlue,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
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
                                          letterSpacing: -0.3,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lacak proses tiket permohonan atau komplain',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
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
                            if (constraints.maxWidth < 320) {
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

              const SizedBox(height: 32),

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
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTextField() {
    return GlassTextFormField(
      controller: trackingController,
      decoration: const InputDecoration(
        hintText: 'Masukkan Kode Tracking',
        prefixIcon: Icon(
          Icons.qr_code_scanner_rounded,
          color: LiquidGlassTokens.primaryBlue,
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
    final statusText = isDummy
        ? 'Sedang Diproses'
        : _ticketValue(
            const ['status', 'status_name', 'nama_status'],
            'Status tidak tersedia',
          );

    return GlassCard(
      quality: GlassQuality.premium,
      borderRadius: LiquidGlassTokens.borderRadiusXl,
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
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${isDummy ? 'TKT-2026-9999' : searchedCode}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              GlassChip(
                label: statusText,
                selected: true,
                onSelected: (_) {},
                icon: Icons.lens,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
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

          if (!isDummy && (ticketDetail?.history.isNotEmpty ?? false)) ...[
            const SizedBox(height: 18),
            Divider(
              height: 1,
              color: Theme.of(context).dividerColor.withValues(alpha: 0.08),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  size: 18,
                  color: LiquidGlassTokens.primaryBlue,
                ),
                const SizedBox(width: 8),
                Text(
                  'Histori Tiket',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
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

              return LiquidStaggeredEntrance(
                index: entry.key,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surface
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.05),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 4, right: 10),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: LiquidGlassTokens.primaryBlue,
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
                                Text(
                                  status.toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                if (date.toString().isNotEmpty)
                                  Text(
                                    date.toString(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.5),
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
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.7),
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

  String _ticketValue(List<String> keys, [String fallback = 'Tidak tersedia']) {
    final detail = ticketDetail?.detail;
    for (final key in keys) {
      final value = detail?[key];
      if (value != null && value.toString().isNotEmpty) return value.toString();
    }
    return fallback;
  }

  Widget buildInfoRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: LiquidGlassTokens.primaryBlue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: LiquidGlassTokens.primaryBlue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
