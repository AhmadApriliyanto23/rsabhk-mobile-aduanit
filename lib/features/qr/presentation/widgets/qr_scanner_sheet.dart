import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/services/api_service.dart';

class ScannedDutyOfficer {
  const ScannedDutyOfficer({
    required this.id,
    required this.name,
    this.pelaporName,
    this.unitKerja,
    this.ruangan,
    this.noTelepon,
    this.extension,
    this.jenisPelapor,
  });

  final int id;
  final String name;
  final String? pelaporName;
  final String? unitKerja;
  final String? ruangan;
  final String? noTelepon;
  final String? extension;
  final String? jenisPelapor;
}

/// Parse payload QR `rsab_it_duty` menjadi [ScannedDutyOfficer] (petugas + opsional data unit/pelapor).
ScannedDutyOfficer? parseDutyOfficerQr(String raw) {
  try {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map) return null;
    if (decoded['type'] != 'rsab_it_duty') return null;
    final id = (decoded['teknisi_id'] as num?)?.toInt();
    final name = decoded['teknisi_name']?.toString().trim() ?? '';
    if (id == null || id <= 0 || name.isEmpty) return null;
    final pelapor = decoded['pelapor'] is Map
        ? Map<String, dynamic>.from(decoded['pelapor'] as Map)
        : null;
    return ScannedDutyOfficer(
      id: id,
      name: name,
      pelaporName: pelapor?['name']?.toString(),
      unitKerja: pelapor?['unit_kerja']?.toString(),
      ruangan: pelapor?['ruangan']?.toString(),
      noTelepon: pelapor?['no_telepon']?.toString(),
      extension: pelapor?['extension']?.toString(),
      jenisPelapor: pelapor?['jenis_pelapor']?.toString(),
    );
  } catch (_) {
    return null;
  }
}

/// Bottom sheet pemindai QR Petugas On-Duty menggunakan kamera (`MobileScanner`),
/// lengkap dengan fallback sinkron petugas on-duty aktif untuk perangkat/emulator tanpa kamera.
class QrOfficerScannerSheet extends StatefulWidget {
  const QrOfficerScannerSheet({super.key});

  @override
  State<QrOfficerScannerSheet> createState() => _QrOfficerScannerSheetState();
}

class _QrOfficerScannerSheetState extends State<QrOfficerScannerSheet> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _handled = false;
  bool _fetchingFallback = false;
  String? _errorText;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      final parsed = parseDutyOfficerQr(raw);
      if (parsed != null) {
        _handled = true;
        LiquidHaptics.confirm();
        Navigator.pop(context, parsed);
        return;
      }
    }
    if (mounted) {
      setState(() => _errorText = 'QR bukan kode petugas IT RSAB yang valid.');
    }
  }

  Future<void> _fetchActiveOnDutyOfficer() async {
    setState(() {
      _fetchingFallback = true;
      _errorText = null;
    });
    try {
      final data = await ApiService.instance.getQrOnDuty();
      final payload = data['qr_payload']?.toString() ?? '';
      final parsed = parseDutyOfficerQr(payload);
      if (!mounted) return;
      if (parsed == null) {
        setState(() {
          _errorText = 'Belum ada petugas IT yang sedang bertugas.';
          _fetchingFallback = false;
        });
        return;
      }
      LiquidHaptics.confirm();
      Navigator.pop(context, parsed);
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
                'Scan QR Petugas IT',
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
            onPressed: _fetchingFallback ? null : _fetchActiveOnDutyOfficer,
            label: 'Isi Otomatis Petugas On-Duty Aktif',
          ),
        ],
      ),
    );
  }
}
