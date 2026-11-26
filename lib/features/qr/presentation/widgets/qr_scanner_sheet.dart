import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/services/api_service.dart';

/// Legacy: QR "Saya" teknisi tetap dapat dipindai, tetapi tidak lagi
/// membawa data pelapor. Identitas pelapor tidak pernah diambil dari QR.
class ScannedDutyOfficer {
  const ScannedDutyOfficer({required this.id, required this.name});

  final int id;
  final String name;
}

ScannedDutyOfficer? parseDutyOfficerQr(String raw) {
  try {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map) return null;
    if (decoded['type'] != 'rsab_it_duty') return null;
    final id = (decoded['teknisi_id'] as num?)?.toInt();
    final name = decoded['teknisi_name']?.toString().trim() ?? '';
    if (id == null || id <= 0 || name.isEmpty) return null;
    return ScannedDutyOfficer(id: id, name: name);
  } catch (_) {
    return null;
  }
}

/// Hasil baca lokal terhadap QR stiker ruangan statis.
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

/// Bottom sheet pemindai QR stiker ruangan (`MobileScanner`). Setelah QR terbaca,
/// payload dikirim ke server untuk divalidasi dan petugas on-duty ditentukan server.
class QrOfficerScannerSheet extends StatefulWidget {
  const QrOfficerScannerSheet({super.key});

  @override
  State<QrOfficerScannerSheet> createState() => _QrOfficerScannerSheetState();
}

class _QrOfficerScannerSheetState extends State<QrOfficerScannerSheet> {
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

  Future<void> _verifyAndPop(ScannedRoomSticker sticker) async {
    setState(() => _verifying = true);
    try {
      final result =
          await ApiService.instance.scanRoomQr(sticker.qrPayload);
      if (!mounted) return;
      _handled = true;
      LiquidHaptics.confirm();
      Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _errorText = 'QR ruangan gagal divalidasi: $e';
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || _verifying) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseRoomStickerQr(raw);
      if (parsed != null) {
        _verifyAndPop(parsed);
        return;
      }
    }
    if (mounted) {
      setState(() => _errorText = 'QR bukan stiker ruangan RSAB yang valid.');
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
      final data = await ApiService.instance.getQrOnDuty();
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
          kode: null,
          officer: officer,
          isOnDuty: true,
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
                'Scan QR Stiker Ruangan',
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
                errorBuilder: (context, error, child) {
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
