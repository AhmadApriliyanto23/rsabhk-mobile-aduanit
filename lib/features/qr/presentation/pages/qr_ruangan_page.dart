import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/services/api_service.dart';

/// Helpdesk v3 Tahap 4 — Daftar QR stiker ruangan statis untuk dicetak.
/// Stiker tidak memuat identitas pelapor maupun teknisi; petugas on-duty
/// diputuskan server saat stiker dipindai.
class QrRuanganPage extends StatelessWidget {
  const QrRuanganPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _QrRuanganView());
  }
}

class _QrRuanganView extends ConsumerStatefulWidget {
  const _QrRuanganView();

  @override
  ConsumerState<_QrRuanganView> createState() => _QrRuanganViewState();
}

class _QrRuanganViewState extends ConsumerState<_QrRuanganView> {
  final _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<RoomSticker> _stickers = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final stickers = await ref.read(apiServiceProvider).getQrRooms();
      if (!mounted) return;
      setState(() {
        _stickers = stickers;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat QR ruangan: $e';
        _isLoading = false;
      });
    }
  }

  List<RoomSticker> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _stickers;
    return _stickers
        .where((s) => s.ruangan.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stickers = _filtered.take(40).toList();

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('QR Stiker Ruangan'),
        subtitle: const Text('Stiker statis • petugas ditentukan sistem'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                GlassTextFormField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Cari ruangan',
                    hintText: 'Contoh: Ruang Tanjung',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                if (_isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  )
                else if (_error != null)
                  GlassSurface(
                    variant: GlassSurfaceVariant.frosted,
                    tier: GlassSurfaceTier.simulated,
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          size: 34,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        GlassButton(
                          variant: GlassButtonVariant.glass,
                          icon: Icons.refresh_rounded,
                          onPressed: _load,
                          label: 'Coba Lagi',
                        ),
                      ],
                    ),
                  )
                else if (stickers.isEmpty)
                  GlassSurface(
                    variant: GlassSurfaceVariant.frosted,
                    tier: GlassSurfaceTier.simulated,
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 32,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 36,
                          color: DashboardV2Tokens.primaryIcon(context),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Ruangan tidak ditemukan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...stickers.map(
                    (s) => GlassSurface(
                      variant: GlassSurfaceVariant.frosted,
                      tier: GlassSurfaceTier.simulated,
                      borderRadius: BorderRadius.circular(18),
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: QrImageView(
                              data: s.qrPayload,
                              version: QrVersions.auto,
                              size: 96,
                              backgroundColor: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.ruangan,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Kode: ${s.kode.isEmpty ? '-' : s.kode}',
                                  style: TextStyle(
                                    fontSize: 11.5,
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
                          ),
                        ],
                      ),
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
