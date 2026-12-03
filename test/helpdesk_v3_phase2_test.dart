import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/admin/presentation/pages/rating_report_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/tiket_saya/presentation/pages/my_tickets_page.dart';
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
  test('ApiService v3 methods use token, payload and query correctly', () async {
    Map<String, dynamic>? postedRating;
    Map<String, dynamic>? postedReopen;

    final adapter = _StubAdapter((options) async {
      final path = options.uri.path.replaceFirst('/api/v1/', '');
      if (path == 'my/tickets') {
        return _jsonResponse({
          'data': {
            'tickets': [
              {
                'key': 'komplain-1',
                'jenis': 'Komplain',
                'ticket_no': 'K001',
                'status': 'Selesai TL',
                'can_review': true,
                'can_reopen': true,
                'rating_teknisi': [
                  {'id': 3, 'name': 'Teknisi A'},
                ],
              },
            ],
            'summary': {'needs_rating': 1, 'in_progress': 2},
          },
          'meta': {'total': 1},
        });
      }
      if (path == 'komplain/K001/ulasan') {
        postedRating = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({'data': {'ticket_no': 'K001', 'status_id': 4}});
      }
      if (path == 'komplain/K001/buka-ulang') {
        postedReopen = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({'data': {'ticket_no': 'K001', 'status_id': 2}});
      }
      if (path == 'admin/laporan-rating') {
        return _jsonResponse({
          'data': {'bulan': '2026-11', 'total_rated': 2, 'average_rating': 4.5},
        });
      }
      return _jsonResponse({'data': {}}, statusCode: 404);
    });

    final api = ApiService(apiClient: _testClient(adapter, token: 'rsab_test'));

    final myTickets = await api.getMyTickets();
    expect(myTickets.needsRating, 1);
    expect(myTickets.tickets.single['ticket_no'], 'K001');
    expect(
      adapter.captured.first.headers['Authorization'],
      'Bearer rsab_test',
    );

    await api.submitUlasan(
      ticketNo: 'K001',
      rating: 5,
      ulasanKategori: 'Cepat & Tuntas',
      ulasan: 'Mantap',
    );
    expect(postedRating, {
      'rating': 5,
      'ulasan_kategori': 'Cepat & Tuntas',
      'ulasan': 'Mantap',
    });

    await api.reopenKomplain(ticketNo: 'K001', alasan: 'Masih bermasalah');
    expect(postedReopen, {'alasan': 'Masih bermasalah'});

    final report = await api.getRatingReport(bulan: '2026-11');
    expect(report['average_rating'], 4.5);
    final reportRequest = adapter.captured.last;
    expect(reportRequest.queryParameters['bulan'], '2026-11');
    expect(reportRequest.uri.path, '/api/v1/admin/laporan-rating');
  });

  testWidgets('v3 routes are guarded by authentication and admin role', (
    WidgetTester tester,
  ) async {
    final adapter = _StubAdapter((options) async {
      if (options.uri.path.endsWith('/my/tickets')) {
        return _jsonResponse({
          'data': {'tickets': [], 'summary': {}, 'meta': {}},
        });
      }
      if (options.uri.path.endsWith('/admin/laporan-rating')) {
        return _jsonResponse({
          'data': {'total_rated': 0, 'average_rating': 0},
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
        child: Consumer(
          builder: (context, ref, _) {
            return MaterialApp.router(routerConfig: ref.watch(appRouterProvider));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final router = container.read(appRouterProvider);

    router.go(AppRoutes.myTickets);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    container.read(authSessionProvider.notifier).signIn(
          username: 'pelapor',
          displayName: 'Pelapor',
          isAdmin: false,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.myTickets);
    await tester.pumpAndSettle();
    expect(find.byType(MyTicketsPage), findsOneWidget);

    router.go(AppRoutes.ratingReport);
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);

    container.read(authSessionProvider.notifier).signOut(revokeRemote: false);
    container.read(authSessionProvider.notifier).signIn(
          username: 'admin',
          displayName: 'Admin IT',
          isAdmin: true,
        );
    await tester.pumpAndSettle();
    router.go(AppRoutes.ratingReport);
    await tester.pumpAndSettle();
    expect(find.byType(RatingReportPage), findsOneWidget);
  });

  testWidgets('Tiket Saya shows rating banner and rating dialog', (
    WidgetTester tester,
  ) async {
    final adapter = _StubAdapter((options) async {
      return _jsonResponse({
        'data': {
          'tickets': [
            {
              'key': 'komplain-7',
              'jenis': 'Komplain',
              'ticket_no': 'K007',
              'status': 'Selesai TL',
              'unit_kerja': 'IGD',
              'created_at': '2026-11-26T08:00:00+07:00',
              'can_review': true,
              'can_reopen': true,
              'rating_teknisi': [
                {'id': 3, 'name': 'Teknisi A'},
              ],
            },
          ],
          'summary': {'needs_rating': 1, 'in_progress': 0},
          'meta': {},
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
        child: const MaterialApp(home: MyTicketsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#K007'), findsOneWidget);
    expect(find.text('Beri Rating'), findsOneWidget);
    expect(find.text('Belum Tuntas'), findsOneWidget);
    expect(find.textContaining('Beri penilaian Anda'), findsOneWidget);

    await tester.tap(find.text('Beri Rating'));
    await tester.pumpAndSettle();

    expect(find.text('Beri Penilaian Layanan'), findsOneWidget);
    expect(find.text('Tiket #K007'), findsOneWidget);
    expect(find.text('Teknisi A'), findsOneWidget);
    expect(find.text('Cepat & Tuntas'), findsOneWidget);
  });
}
