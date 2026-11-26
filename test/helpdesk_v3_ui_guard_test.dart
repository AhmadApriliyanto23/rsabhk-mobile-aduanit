import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/auth/session_storage.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/riwayat_teknisi_page.dart';
import 'package:req_rsab/services/api_service.dart';

class _StubAdapter implements HttpClientAdapter {
  const _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> payload) {
  return ResponseBody.fromString(
    jsonEncode({'success': true, ...payload}),
    200,
    headers: {Headers.contentTypeHeader: ['application/json']},
  );
}

MobileApiClient _testClient(HttpClientAdapter adapter) => MobileApiClient(
      baseUrl: 'http://test.local/api/v1',
      httpClientAdapter: adapter,
      maxGetRetries: 0,
      enableDebugLogging: false,
    );

class _FakeSessionStorage extends SecureSessionStorage {
  _FakeSessionStorage() : super();

  StoredSession? stored;

  @override
  Future<void> save(StoredSession session) async {
    stored = session;
  }

  @override
  Future<StoredSession?> read() async => stored;

  @override
  Future<void> clear() async {
    stored = null;
  }
}

void main() {
  test('session persistence keeps profile and on-duty after restore', () async {
    final storage = _FakeSessionStorage();
    final container = ProviderContainer(
      overrides: [
        secureSessionStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);

    container.read(authSessionProvider.notifier).signIn(
          username: 'teknisi',
          displayName: 'Teknisi',
          isAdmin: false,
          isTeknisi: 1,
          token: 'rsab_test_token',
          expiresAt: DateTime.now().add(const Duration(hours: 12)),
          rememberMe: true,
        );
    expect(storage.stored, isNotNull);
    expect(storage.stored!.token, 'rsab_test_token');

    container.read(authSessionProvider.notifier).setOnDuty(true);
    expect(storage.stored!.isOnDuty, isTrue);

    container.read(authSessionProvider.notifier).updateProfile(
          const UserProfile(
            name: 'Teknisi Update',
            unitKerja: 'IT',
            profileCompleted: true,
            isOnDuty: true,
          ),
        );
    expect(storage.stored!.displayName, 'Teknisi Update');
    expect(storage.stored!.profileJson, isNotNull);

    final restored = ProviderContainer(
      overrides: [
        secureSessionStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(restored.dispose);
    expect(await restored.read(authSessionProvider.notifier).restoreSession(), isTrue);
    final session = restored.read(authSessionProvider);
    expect(session.isTechnician, isTrue);
    expect(session.isOnDuty, isTrue);
    expect(session.displayName, 'Teknisi Update');
    expect(session.profile?.profileCompleted, isTrue);

    restored.read(authSessionProvider.notifier).signOut(revokeRemote: false);
    expect(storage.stored, isNull);
  });

  test('technician history service parses tickets and rating summary', () async {
    final adapter = _StubAdapter((options) async {
      return _jsonResponse({
        'data': {
          'tickets': [
            {
              'ticket_no': 'KM-001',
              'status': 'Selesai',
              'kerusakan': 'Printer rusak',
              'unit_kerja': 'Farmasi',
              'created_at': '2026-11-01 08:00',
              'my_rating': 4,
              'my_ulasan_kategori': 'Responsif',
              'my_ulasan': 'Cepat datang',
            },
          ],
          'summary': {
            'total': 1,
            'selesai': 1,
            'hangus': 0,
            'rated': 1,
            'average_rating': 4,
          },
        },
        'meta': {'page': 1},
      });
    });
    final api = ApiService(apiClient: _testClient(adapter));

    final result = await api.getTechnicianHistory();
    expect(result.tickets, hasLength(1));
    expect(result.tickets.first['ticket_no'], 'KM-001');
    expect(result.total, 1);
    expect(result.rated, 1);
    expect(result.averageRating, 4);
    expect(result.meta['page'], 1);
  });

  testWidgets('technician sees Riwayat menu and can open history route', (
    WidgetTester tester,
  ) async {
    final adapter = _StubAdapter((options) async {
      if (options.path.endsWith('/dashboard')) {
        return _jsonResponse({
          'data': {
            'summary': {},
            'latest_komplains': [],
            'latest_permintaans': [],
          },
        });
      }
      if (options.path.endsWith('/teknisi/riwayat')) {
        return _jsonResponse({
          'data': {
            'tickets': [],
            'summary': {
              'total': 0,
              'selesai': 0,
              'hangus': 0,
              'rated': 0,
            },
          },
        });
      }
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
    container.read(authSessionProvider.notifier).signIn(
          username: 'teknisi',
          displayName: 'Teknisi IT',
          isAdmin: false,
          isTeknisi: 1,
        );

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

    // Teknisi masuk langsung ke antrean, bukan form pengajuan.
    expect(find.text('Antrean Teknisi'), findsOneWidget);

    final router = container.read(appRouterProvider);
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Permintaan'), findsNothing);

    // Menu Riwayat membuka halaman riwayat teknisi.
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    expect(find.byType(RiwayatTeknisiPage), findsOneWidget);
    expect(find.text('Riwayat Teknisi'), findsOneWidget);
    expect(
      find.text('Belum ada tiket selesai yang Anda tangani.'),
      findsOneWidget,
    );
  });

  testWidgets('reporter and admin cannot open technician history route', (
    WidgetTester tester,
  ) async {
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
          builder: (context, ref, _) =>
              MaterialApp.router(routerConfig: ref.watch(appRouterProvider)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);

    container.read(authSessionProvider.notifier).signIn(
          username: 'pelapor',
          displayName: 'Pelapor',
          isAdmin: false,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.technicianHistory);
    await tester.pumpAndSettle();
    expect(find.byType(RiwayatTeknisiPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);

    container.read(authSessionProvider.notifier).signOut(revokeRemote: false);
    container.read(authSessionProvider.notifier).signIn(
          username: 'admin.it',
          displayName: 'Admin IT',
          isAdmin: true,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.technicianHistory);
    await tester.pumpAndSettle();
    expect(find.byType(RiwayatTeknisiPage), findsNothing);
  });
}
