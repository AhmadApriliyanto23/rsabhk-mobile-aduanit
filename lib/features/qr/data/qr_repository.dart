import '../../../core/network/api_client.dart';

class RoomSticker {
  const RoomSticker({
    required this.kode,
    required this.ruangan,
    required this.unitKerja,
    required this.qrPayload,
  });

  final String kode;
  final String ruangan;
  final String unitKerja;
  final String qrPayload;

  factory RoomSticker.fromJson(Map<String, dynamic> raw) {
    return RoomSticker(
      kode: raw['kode']?.toString() ?? '',
      ruangan: raw['ruangan']?.toString() ?? '',
      unitKerja: raw['unit_kerja']?.toString() ?? '',
      qrPayload: raw['qr_payload']?.toString() ?? '',
    );
  }
}

class RoomScanResult {
  const RoomScanResult({
    required this.ruangan,
    required this.unitKerja,
    required this.kode,
    required this.officer,
    required this.isOnDuty,
    this.qrPayload,
  });

  final String ruangan;
  final String unitKerja;
  final String? kode;
  final Map<String, dynamic>? officer;
  final bool isOnDuty;
  final String? qrPayload;

  int? get officerId => (officer?['id'] as num?)?.toInt();
  String? get officerName => officer?['name']?.toString();

  factory RoomScanResult.fromJson(
    Map<String, dynamic> raw, {
    String? qrPayload,
  }) {
    final officerRaw = raw['officer'];
    return RoomScanResult(
      ruangan: raw['ruangan']?.toString() ?? '',
      unitKerja: raw['unit_kerja']?.toString() ?? '',
      kode: raw['kode']?.toString(),
      officer: officerRaw is Map ? Map<String, dynamic>.from(officerRaw) : null,
      isOnDuty: raw['is_on_duty'] == true,
      qrPayload: qrPayload ?? raw['qr_payload']?.toString(),
    );
  }
}

/// Repository domain QR Petugas On-Duty & QR Stiker Ruangan.
class QrRepository {
  QrRepository(this._api);

  final MobileApiClient _api;

  Future<Map<String, dynamic>> getQrOnDuty() async {
    final res = await _api.get('qr/on-duty');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<List<RoomSticker>> getQrRooms({String? unit, String? ruangan}) async {
    final query = <String, dynamic>{
      if (unit != null && unit.trim().isNotEmpty) 'unit': unit.trim(),
      if (ruangan != null && ruangan.trim().isNotEmpty)
        'ruangan': ruangan.trim(),
    };
    final res = await _api.get('qr/ruangan', query: query);
    final data = res['data'] as Map? ?? {};
    return (data['rooms'] as List? ?? [])
        .whereType<Map>()
        .map((e) => RoomSticker.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<RoomScanResult> scanRoomQr(String payload) async {
    final res = await _api.postJson('qr/ruangan/scan', {
      'qr_payload': payload.trim(),
    });
    return RoomScanResult.fromJson(
      Map<String, dynamic>.from(res['data'] as Map? ?? {}),
      qrPayload: payload.trim(),
    );
  }

  Future<RoomScanResult> verifyDutyQr(String payload) async {
    final res = await _api.postJson('qr/verify', {
      'qr_payload': payload.trim(),
    });
    return RoomScanResult.fromJson(
      Map<String, dynamic>.from(res['data'] as Map? ?? {}),
      qrPayload: payload.trim(),
    );
  }

  Future<Map<String, dynamic>> toggleOnDuty({
    required bool isOnDuty,
    int? userId,
  }) async {
    final res = await _api.postJson('admin/on-duty', {
      'is_on_duty': isOnDuty,
      'user_id': ?userId,
    });
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }
}
