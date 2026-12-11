import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/qr/presentation/widgets/qr_scanner_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

void main() {
  test('FormOptions ruangans accepts backend rooms and legacy key', () {
    final modern = FormOptions(raw: {
      'rooms': [
        {'name': 'Ruang Tanjung'},
        {'name': 'Ruang Widuri'},
      ],
    });
    expect(modern.ruangans, ['Ruang Tanjung', 'Ruang Widuri']);

    final legacy = FormOptions(raw: {'ruangans': ['IGD']});
    expect(legacy.ruangans, ['IGD']);
  });

  test('room QR parser rejects technician QR and reporter payload', () {
    final valid = parseRoomStickerQr(jsonEncode({
      'type': 'rsab_ruangan',
      'v': 1,
      'ruangan': 'Ruang Tanjung',
      'unit_kerja': 'IGD',
    }));
    expect(valid, isNotNull);
    expect(valid!.ruangan, 'Ruang Tanjung');

    expect(
      parseRoomStickerQr(jsonEncode({
        'type': 'rsab_it_duty',
        'v': 2,
        'teknisi_id': 7,
        'teknisi_name': 'Andi',
        'pelapor': {'user_id': 99},
      })),
      isNull,
    );
    expect(
      parseRoomStickerQr(jsonEncode({
        'type': 'rsab_ruangan',
        'v': 1,
        'ruangan': '',
        'pelapor': {'name': 'Pelapor'},
      })),
      isNull,
    );
  });
}
