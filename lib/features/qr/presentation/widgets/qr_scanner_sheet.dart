import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/services/api_service.dart';

/// Hasil baca lokal terhadap QR stiker ruangan statis (`type: rsab_ruangan`).
/// Belum dipercaya sebagai sumber petugas — server yang memutuskan on-duty.
class ScannedRoomSticker {
  const ScannedRoomSticker({
    required this.qrPayload,
    required this.ruangan,
    required this.unitKerja,
  });

  final String qrPayload;
  final String ruangan;
  final String unitKerja;
}

/// Hasil baca lokal terhadap QR Petugas On-Duty (`type: rsab_it_duty`),
/// yang di dalamnya otomatis memuat nama & ID petugas yang sedang jalan/bertugas.
class ScannedDutyOfficer {
  const ScannedDutyOfficer({
    required this.qrPayload,
    required this.teknisiId,
    required this.teknisiName,
  });

  final String qrPayload;
  final int? teknisiId;
  final String teknisiName;
}

ScannedRoomSticker? parseRoomStickerQr(String raw) {
  try {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map) return null;
    if (decoded['type'] != 'rsab_ruangan') return null;
    final ruangan = decoded['ruangan']?.toString().trim() ?? '';
    if (ruangan.isEmpty) return null;
    return ScannedRoomSticker(
      qrPayload: raw.trim(),
      ruangan: ruangan,
      unitKerja: decoded['unit_kerja']?.toString().trim() ?? '',
    );
  } catch (_) {
    return null;
  }
}

ScannedDutyOfficer? parseDutyOfficerQr(String raw) {
  try {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map) return null;
    if (decoded['type'] != 'rsab_it_duty') return null;
    final name = decoded['teknisi_name']?.toString().trim() ?? '';
    if (name.isEmpty) return null;
    final idRaw = decoded['teknisi_id'];
    final id = idRaw is num ? idRaw.toInt() : int.tryParse(idRaw?.toString() ?? '');
    return ScannedDutyOfficer(
      qrPayload: raw.trim(),
      teknisiId: id,
      teknisiName: name,
    );
  } catch (_) {
    return null;
  }
}

/// Bottom sheet pemindai QR Petugas On-Duty (`rsab_it_duty`) maupun QR Stiker Ruangan (`rsab_ruangan`).
/// Saat QR dipindai, data petugas yang sedang bertugas terbaca otomatis dan diverifikasi server.
class QrOfficerScannerSheet extends ConsumerStatefulWidget {
  const QrOfficerScannerSheet({super.key});

  @override
  ConsumerState<QrOfficerScannerSheet> createState() => _QrOfficerScannerSheetState();
}

class _QrOfficerScannerSheetState extends ConsumerState<QrOfficerScannerSheet> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _handled = false;
  bool _fetchingFallback = false;
  bool _verifying = false;
  String? _errorText;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _verifyAndPopPayload(String qrPayload, {ScannedDutyOfficer? fallbackDuty}) async {
    setState(() => _verifying = true);
    try {
      final result = fallbackDuty != null
          ? await ref.read(apiServiceProvider).verifyDutyQr(qrPayload)
          : await ref.read(apiServiceProvider).scanRoomQr(qrPayload);
      if (!mounted) return;
      _handled = true;
      LiquidHaptics.confirm();
      Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      if (fallbackDuty != null) {
        _handled = true;
        LiquidHaptics.confirm();
        Navigator.pop(
          context,
          RoomScanResult(
            ruangan: '',
            unitKerja: '',
            kode: 'DUTY-QR',
            officer: {
              'id': fallbackDuty.teknisiId,
              'name': fallbackDuty.teknisiName,
            },
            isOnDuty: true,
            qrPayload: qrPayload,
          ),
        );
        return;
      }
      setState(() {
        _verifying = false;
        _errorText = 'QR gagal divalidasi: $e';
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || _verifying) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      final duty = parseDutyOfficerQr(raw);
      if (duty != null) {
        _verifyAndPopPayload(duty.qrPayload, fallbackDuty: duty);
        return;
      }
      final room = parseRoomStickerQr(raw);
      if (room != null) {
        _verifyAndPopPayload(room.qrPayload);
        return;
      }
    }
    if (mounted) {
      setState(
        () => _errorText =
            'QR bukan kode Petugas IT atau Stiker Ruangan RSAB yang valid.',
      );
    }
  }

  /// Fallback untuk perangkat tanpa kamera: ambil petugas on-duty dari server.
  /// Ruangan tetap kosong dan diisi pengguna secara manual.
  Future<void> _fetchActiveOnDutyOfficer() async {
    setState(() {
      _fetchingFallback = true;
      _errorText = null;
    });
    try {
      final data = await ref.read(apiServiceProvider).getQrOnDuty();
      final officerRaw = data['primary_officer'];
      final officer = officerRaw is Map
          ? Map<String, dynamic>.from(officerRaw)
          : null;
      if (!mounted) return;
      if (officer == null || officer['id'] == null) {
        setState(() {
          _errorText = 'Belum ada petugas IT yang sedang bertugas.';
          _fetchingFallback = false;
        });
        return;
      }
      LiquidHaptics.confirm();
      Navigator.pop(
        context,
        RoomScanResult(
          ruangan: '',
          unitKerja: '',
          kode: 'DUTY-QR',
          officer: officer,
          isOnDuty: true,
          qrPayload: data['qr_payload']?.toString(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Gagal mengambil petugas bertugas: $e';
        _fetchingFallback = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Scan QR Petugas / Ruangan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              IconButton(
                tooltip: 'Tutup',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 240,
              child: MobileScanner(
                controller: _scannerController,
                onDetect: _onDetect,
                // mobile_scanner 7.x: errorBuilder(context, error) — tanpa child.
                errorBuilder: (context, error) {
                  return Container(
                    color: const Color(0xFF0F172A),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(16),
                    child: const Text(
                      'Kamera tidak tersedia pada perangkat ini.\nGunakan tombol di bawah untuk mengambil petugas on-duty aktif.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  );
                },
              ),
            ),
          ),
          if (_verifying)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (_errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorText!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: LiquidGlassTokens.accentRed,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          GlassButton(
            variant: GlassButtonVariant.glass,
            icon: Icons.badge_outlined,
            isLoading: _fetchingFallback,
            onPressed: _fetchingFallback || _verifying
                ? null
                : _fetchActiveOnDutyOfficer,
            label: 'Isi Otomatis Petugas On-Duty Aktif',
          ),
        ],
      ),
    );
  }
}
