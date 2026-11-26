import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/qr/presentation/pages/qr_petugas_page.dart';
import 'package:req_rsab/features/qr/presentation/pages/qr_ruangan_page.dart';
import 'package:req_rsab/features/qr/presentation/widgets/qr_scanner_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<RequestOptions> _captured = [];
  List<RequestOptions> get captured => List.unmodifiable(_captured);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    _captured.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> payload, {int statusCode = 200}) {
  final body = statusCode >= 200 && statusCode < 300
      ? {'success': true, ...payload}
      : {'success': false, ...payload};
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {Headers.contentTypeHeader: ['application/json']},
  );
}

MobileApiClient _testClient(_StubAdapter adapter, {String? token}) {
  return MobileApiClient(
    baseUrl: 'http://test.local/api/v1',
    httpClientAdapter: adapter,
    tokenProvider: token == null ? null : () => token,
    maxGetRetries: 0,
    enableDebugLogging: false,
  );
}

void main() {
  test('QR room stickers are static and parsing ignores reporter payload', () async {
    final stickerJson = jsonEncode({
      'type': 'rsab_ruangan',
      'v': 1,
      'ruangan': 'Ruang Tanjung',
      'unit_kerja': 'IGD',
    });

    final parsed = parseRoomStickerQr(stickerJson);
    expect(parsed, isNotNull);
    expect(parsed!.ruangan, 'Ruang Tanjung');
    expect(parsed.unitKerja, 'IGD');
    expect(parsed.qrPayload, stickerJson);
    expect(parseRoomStickerQr('invalid-qr'), isNull);

    // Form QR teknisi lama dan payload dengan data pelapor bukan stiker ruangan.
    expect(
      parseRoomStickerQr(jsonEncode({
        'type': 'rsab_it_duty',
        'v': 2,
        'teknisi_id': 7,
        'teknisi_name': 'Andi',
        'pelapor': {'name': 'Pelapor Palsu'},
      })),
      isNull,
    );

    // Sedangkan parseDutyOfficerQr mengenali QR petugas on-duty (rsab_it_duty).
    final dutyParsed = parseDutyOfficerQr(jsonEncode({
      'type': 'rsab_it_duty',
      'v': 2,
      'teknisi_id': 7,
      'teknisi_name': 'Andi Pratama',
    }));
    expect(dutyParsed, isNotNull);
    expect(dutyParsed!.teknisiId, 7);
    expect(dutyParsed.teknisiName, 'Andi Pratama');
  });

  test('ApiService uses room QR endpoints and never sends technician id', () async {
    Map<String, dynamic>? scanPayload;
    Map<String, dynamic>? complaintPayload;

    final adapter = _StubAdapter((options) async {
      final path = options.uri.path.replaceFirst('/api/v1/', '');
      if (path == 'qr/ruangan') {
        return _jsonResponse({
          'data': {
            'rooms': [
              {
                'kode': 'A1B2C3D4',
                'ruangan': 'Ruang Tanjung',
                'unit_kerja': 'IGD',
                'qr_payload':
                    '{"type":"rsab_ruangan","v":1,"ruangan":"Ruang Tanjung"}',
              },
            ],
          },
          'meta': {'count': 1},
        });
      }
      if (path == 'qr/ruangan/scan') {
        scanPayload = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({
          'data': {
            'ruangan': 'Ruang Tanjung',
            'unit_kerja': '',
            'kode': 'A1B2C3D4',
            'officer': {'id': 7, 'name': 'Andi'},
            'is_on_duty': true,
          },
        });
      }
      if (path == 'komplain') {
        complaintPayload = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({'data': {'ticket_no': 'A00000001'}}, statusCode: 201);
      }
      return _jsonResponse({'data': {}}, statusCode: 404);
    });

    final api = ApiService(apiClient: _testClient(adapter, token: 'rsab_test'));

    final rooms = await api.getQrRooms(unit: 'IGD');
    expect(rooms.single.ruangan, 'Ruang Tanjung');
    expect(rooms.single.kode, 'A1B2C3D4');
    expect(adapter.captured.first.uri.queryParameters['unit'], 'IGD');

    final scan = await api.scanRoomQr('{"type":"rsab_ruangan"}');
    expect(scanPayload, isA<Map<String, dynamic>>());
    expect(scan.officerId, 7);
    expect(scan.officerName, 'Andi');
    expect(scan.isOnDuty, isTrue);

    await api.submitKomplainInternal(
      unitKerjaInternal: 'IGD',
      picInternal: 'Ns. Uji',
      permintaan: 'Hardware',
      noTelepon: '081234567890',
      ruangan: 'Ruang Tanjung',
      kerusakan: 'Printer macet',
      keterangan: 'Uji QR ruangan',
    );
    expect(complaintPayload, isNot(contains('assigned_teknisi_id')));
    expect(complaintPayload!['ruangan'], 'Ruang Tanjung');
  });

  testWidgets('QR ruangan route is admin only', (WidgetTester tester) async {
    final adapter = _StubAdapter((options) async {
      return _jsonResponse({
        'data': {
          'rooms': [],
        },
      });
    });
    final container = ProviderContainer(
      overrides: [
        apiServiceProvider.overrideWithValue(
          ApiService(apiClient: _testClient(adapter)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) =>
              MaterialApp.router(routerConfig: ref.watch(appRouterProvider)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);

    router.go(AppRoutes.qrRuangan);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    container.read(authSessionProvider.notifier).signIn(
          username: 'pelapor',
          displayName: 'Pelapor',
          isAdmin: false,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.qrRuangan);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    container.read(authSessionProvider.notifier).signOut(revokeRemote: false);
    container.read(authSessionProvider.notifier).signIn(
          username: 'admin',
          displayName: 'Admin IT',
          isAdmin: true,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.qrRuangan);
    await tester.pumpAndSettle();
    expect(find.byType(QrRuanganPage), findsOneWidget);
  });

  testWidgets('technician QR page ignores pelapor data from server', (
    WidgetTester tester,
  ) async {
    final adapter = _StubAdapter((options) async {
      return _jsonResponse({
        'data': {
          'qr_payload': '{"type":"rsab_it_duty","v":2}',
          'primary_officer': {'id': 7, 'name': 'Andi'},
          'on_duty_officers': [
            {'id': 7, 'name': 'Andi'},
          ],
          // Server lama mungkin masih mengirim pelapor; UI tidak boleh menampilkannya.
          'pelapor': {'name': 'Pelapor Palsu', 'unit_kerja': 'IGD'},
        },
      });
    });
    final container = ProviderContainer(
      overrides: [
        apiServiceProvider.overrideWithValue(
          ApiService(apiClient: _testClient(adapter)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: QrPetugasPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data Unit Termuat Otomatis di QR:'), findsNothing);
    expect(find.text('Pelapor Palsu'), findsNothing);
    expect(find.text('Andi'), findsWidgets);
  });

  testWidgets('home QR shortcut is technician only', (WidgetTester tester) async {
    final adapter = _StubAdapter((options) async {
      return _jsonResponse({'data': {}});
    });
    final container = ProviderContainer(
      overrides: [
        apiServiceProvider.overrideWithValue(
          ApiService(apiClient: _testClient(adapter)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final isTeknisi = ref.watch(authSessionProvider).isTechnician;
            return MaterialApp(
              home: HomePage(key: ValueKey('home-$isTeknisi')),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('QR Saya (Teknisi)'), findsNothing);

    container.read(authSessionProvider.notifier).signIn(
          username: 'teknisi',
          displayName: 'Teknisi IT',
          isAdmin: false,
          isTeknisi: 1,
        );
    await tester.pumpAndSettle();
    expect(find.byTooltip('QR Saya (Teknisi)'), findsOneWidget);
  });
}
