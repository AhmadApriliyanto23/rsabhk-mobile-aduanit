import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';

/// Halaman QR Petugas On-Duty:
/// QR otomatis memuat nama & ID petugas yang sedang bertugas dari sistem (bukan ketik manual),
/// dan ikut berubah dinamis saat petugas mengaktifkan/menonaktifkan status bertugas.
class QrPetugasPage extends StatelessWidget {
  const QrPetugasPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(child: _QrPetugasView(embedded: embedded));
  }
}

class _QrPetugasView extends ConsumerStatefulWidget {
  const _QrPetugasView({required this.embedded});

  final bool embedded;

  @override
  ConsumerState<_QrPetugasView> createState() => _QrPetugasViewState();
}

class _QrPetugasViewState extends ConsumerState<_QrPetugasView> {
  bool _isLoading = true;
  bool _isToggling = false;
  String? _error;
  String _qrPayload = '';
  Map<String, dynamic>? _primaryOfficer;
  List<Map<String, dynamic>> _onDutyOfficers = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadQr);
  }

  Future<void> _loadQr() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ref.read(apiServiceProvider).getQrOnDuty();
      if (!mounted) return;
      final primary = data['primary_officer'];
      final list = (data['on_duty_officers'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _qrPayload = data['qr_payload']?.toString() ?? '';
        _primaryOfficer =
            primary is Map ? Map<String, dynamic>.from(primary) : null;
        _onDutyOfficers = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat QR petugas: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleOnDuty(bool nextValue) async {
    setState(() => _isToggling = true);
    try {
      final res = await ref
          .read(apiServiceProvider)
          .toggleAdminOnDuty(isOnDuty: nextValue);
      if (!mounted) return;
      ref.read(authSessionProvider.notifier).setOnDuty(nextValue);
      final qr = res['qr'];
      if (qr is Map) {
        final qrMap = Map<String, dynamic>.from(qr);
        final primary = qrMap['primary_officer'];
        final list = (qrMap['on_duty_officers'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        setState(() {
          _qrPayload = qrMap['qr_payload']?.toString() ?? _qrPayload;
          _primaryOfficer =
              primary is Map ? Map<String, dynamic>.from(primary) : null;
          _onDutyOfficers = list;
        });
      } else {
        await _loadQr();
      }
      if (!mounted) return;
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: nextValue
            ? 'Status bertugas aktif — QR otomatis diperbarui.'
            : 'Status bertugas dinonaktifkan.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal mengubah status bertugas: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    final accent = DashboardV2Tokens.primaryIcon(context);
    final officerName =
        _primaryOfficer?['name']?.toString() ?? 'Belum Ada Petugas Bertugas';

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.embedded)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'QR Petugas IT',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: DashboardV2Tokens.primaryText(context),
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        'Tunjukkan QR ke pelapor di lokasi untuk auto-assign',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DashboardV2Tokens.subtitleText(context),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Muat Ulang QR',
                  icon: Icon(Icons.refresh_rounded, color: accent),
                  onPressed: _isLoading ? null : _loadQr,
                ),
              ],
            ),
          ),
        if (session.isTechnician) ...[
          GlassCard(
            quality:
                widget.embedded ? GlassQuality.fallback : GlassQuality.standard,
            borderRadius: BorderRadius.circular(24),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        session.isOnDuty
                            ? Icons.verified_user_rounded
                            : Icons.person_off_outlined,
                        color: session.isOnDuty
                            ? LiquidGlassTokens.accentGreenAccessible
                            : DashboardV2Tokens.subtitleText(context),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Status Bertugas Saya',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                            Text(
                              session.isOnDuty
                                  ? 'Aktif bertugas • nama otomatis tampil di QR'
                                  : 'Aktifkan agar nama Anda otomatis termuat di QR',
                              style: TextStyle(
                                fontSize: 12,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: session.isOnDuty,
                        onChanged: _isToggling ? null : _toggleOnDuty,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              GlassCard(
                quality: widget.embedded
                    ? GlassQuality.fallback
                    : GlassQuality.standard,
                borderRadius: BorderRadius.circular(28),
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'PETUGAS IT BERTUGAS',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: DashboardV2Tokens.eyebrow(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      officerName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_isLoading)
                      const SizedBox(
                        height: 220,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: LiquidGlassTokens.accentRed,
                          fontSize: 13,
                        ),
                      )
                    else if (_qrPayload.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            DashboardV2Tokens.logoCapsuleShadow,
                          ],
                        ),
                        child: QrImageView(
                          data: _qrPayload,
                          version: QrVersions.auto,
                          size: 220,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Color(0xFF00615C),
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Color(0xFF0A253B),
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'QR Code resmi Kemenkes RSAB ini memuat nama & ID petugas IT yang sedang bertugas secara otomatis (terverifikasi HMAC server) dan berubah dinamis sesuai shift.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                    if (_primaryOfficer != null) ...[
                      const SizedBox(height: 12),
                      Builder(
                        builder: (ctx) {
                          final primaryOnDuty =
                              _primaryOfficer!['is_on_duty'] is bool
                                  ? _primaryOfficer!['is_on_duty'] == true
                                  : session.isOnDuty;
                          final ruangan =
                              (_primaryOfficer!['ruangan']?.toString() ?? '')
                                  .trim();
                          final boxColor = primaryOnDuty
                              ? accent
                              : const Color(0xFFD97706);
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: boxColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: boxColor.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Data Tersemat pada QR (Standar Sistem):',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: boxColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '• Nama Petugas: ${_primaryOfficer!['name'] ?? '-'}\n'
                                  '• ID Petugas: #${_primaryOfficer!['id'] ?? '-'}\n'
                                  '${ruangan.isNotEmpty ? '• Lokasi Tugas: $ruangan\n' : ''}'
                                  '• Status: ${primaryOnDuty ? 'Aktif Bertugas (Terverifikasi Server)' : 'Tidak Bertugas / Off-Duty (aktifkan toggle di atas agar QR dapat di-scan)'}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    height: 1.45,
                                    color: DashboardV2Tokens.primaryText(ctx),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              if (_onDutyOfficers.isNotEmpty) ...[
                const SizedBox(height: 16),
                GlassCard(
                  quality: GlassQuality.fallback,
                  borderRadius: BorderRadius.circular(22),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Petugas Sedang Bertugas (${_onDutyOfficers.length})',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._onDutyOfficers.map(
                        (u) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Icon(Icons.badge_outlined, size: 18, color: accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${u['name'] ?? '-'}${u['id'] == session.userId ? ' (Saya)' : ''}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: DashboardV2Tokens.primaryText(context),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'Bertugas',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF15803D),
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
              ],
            ],
          );

    if (widget.embedded) {
      return content;
    }

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('QR Petugas IT'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang QR',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _isLoading ? null : _loadQr,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: content,
        ),
      ),
    );
  }
}
