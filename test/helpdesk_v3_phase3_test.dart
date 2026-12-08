import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/antrean_teknisi_page.dart';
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
  test('ApiService v3 workflow methods hit the right endpoints', () async {
    Map<String, dynamic>? resumePayload;
    Map<String, dynamic>? cancelPayload;

    final adapter = _StubAdapter((options) async {
      final path = options.uri.path.replaceFirst('/api/v1/', '');
      if (path == 'teknisi/antrean') {
        return _jsonResponse({
          'data': {
            'available': [
              {
                'key': 'komplain-1',
                'ticket_no': 'K001',
                'status': 'Dibuat',
                'status_id': 1,
                'can_claim': true,
              },
            ],
            'mine': [
              {
                'key': 'komplain-2',
                'ticket_no': 'K002',
                'status': 'Pending',
                'status_id': 3,
                'is_timer_paused': true,
              },
            ],
            'summary': {'available': 1, 'active': 1, 'pending': 1},
          },
          'meta': {'limit': 50},
        });
      }
      if (path == 'komplain/K001/klaim') {
        return _jsonResponse({'data': {'ticket_no': 'K001', 'status_id': 2}});
      }
      if (path == 'komplain/K002/lanjutkan') {
        resumePayload = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({'data': {'ticket_no': 'K002', 'status_id': 2}});
      }
      if (path == 'komplain/K002/batal') {
        cancelPayload = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({'data': {'ticket_no': 'K002', 'status_id': 5}});
      }
      return _jsonResponse({'data': {}}, statusCode: 404);
    });

    final api = ApiService(apiClient: _testClient(adapter, token: 'rsab_test'));

    final queue = await api.getTechnicianQueue();
    expect(queue.availableCount, 1);
    expect(queue.pendingCount, 1);
    expect(queue.mine.single['is_timer_paused'], true);
    expect(
      adapter.captured.first.headers['Authorization'],
      'Bearer rsab_test',
    );

    await api.claimKomplain('K001');
    expect(adapter.captured[1].uri.path, '/api/v1/komplain/K001/klaim');

    await api.resumeKomplain('K002', catatan: 'Suku cadang tersedia');
    expect(resumePayload, {'catatan': 'Suku cadang tersedia'});

    await api.cancelKomplain('K002', alasan: 'Tiket duplikat');
    expect(cancelPayload, {'alasan': 'Tiket duplikat'});
  });

  testWidgets('technician route is guarded by role', (WidgetTester tester) async {
    final adapter = _StubAdapter((options) async {
      return _jsonResponse({
        'data': {'available': [], 'mine': [], 'summary': {}, 'meta': {}},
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
          builder: (context, ref, _) {
            return MaterialApp.router(
              routerConfig: ref.watch(appRouterProvider),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);

    router.go(AppRoutes.technicianQueue);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    container.read(authSessionProvider.notifier).signIn(
          username: 'pelapor',
          displayName: 'Pelapor',
          isAdmin: false,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.technicianQueue);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    container.read(authSessionProvider.notifier).signOut(revokeRemote: false);
    container.read(authSessionProvider.notifier).signIn(
          username: 'teknisi',
          displayName: 'Teknisi IT',
          isAdmin: false,
          isTeknisi: 1,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.technicianQueue);
    await tester.pumpAndSettle();
    // Selaras Web RSAB: Teknisi disatukan ke Dashboard Admin (/admin).
    expect(find.byType(AdminDashboardPage), findsOneWidget);
  });

  testWidgets('technician page can claim a ticket from the queue', (
    WidgetTester tester,
  ) async {
    var claimed = false;
    final adapter = _StubAdapter((options) async {
      final path = options.uri.path;
      if (path.endsWith('/teknisi/antrean')) {
        if (!claimed) {
          return _jsonResponse({
            'data': {
              'available': [
                {
                  'key': 'komplain-9',
                  'ticket_no': 'K009',
                  'status': 'Dibuat',
                  'status_id': 1,
                  'unit_kerja': 'IGD',
                  'kerusakan': 'Printer macet',
                  'remaining_seconds': 7200,
                },
              ],
              'mine': [],
              'summary': {'available': 1, 'active': 0, 'pending': 0},
            },
            'meta': {},
          });
        }
        return _jsonResponse({
          'data': {
            'available': [],
            'mine': [
              {
                'key': 'komplain-9',
                'ticket_no': 'K009',
                'status': 'Proses',
                'status_id': 2,
                'unit_kerja': 'IGD',
                'kerusakan': 'Printer macet',
                'remaining_seconds': 7200,
              },
            ],
            'summary': {'available': 0, 'active': 1, 'pending': 0},
          },
          'meta': {},
        });
      }
      if (path.endsWith('/klaim')) {
        claimed = true;
        return _jsonResponse({
          'data': {'ticket_no': 'K009', 'status_id': 2},
        });
      }
      return _jsonResponse({'data': {}}, statusCode: 404);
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
        child: const MaterialApp(home: AntreanTeknisiPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#K009'), findsOneWidget);
    expect(find.text('Klaim Tiket'), findsOneWidget);

    await tester.tap(find.text('Klaim Tiket'));
    await tester.pumpAndSettle();

    expect(
      adapter.captured.any((r) => r.uri.path.endsWith('/komplain/K009/klaim')),
      isTrue,
    );
    expect(find.text('Tiket #K009 berhasil diklaim.'), findsOneWidget);
    expect(find.text('Saya (1)'), findsOneWidget);
  });
}
