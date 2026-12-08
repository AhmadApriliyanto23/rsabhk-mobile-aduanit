import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/antrean_teknisi_page.dart';
import 'package:req_rsab/main.dart';
import 'package:req_rsab/services/api_service.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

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

MobileApiClient _testClient(_StubAdapter adapter) {
  return MobileApiClient(
    baseUrl: 'http://test.local/api/v1',
    httpClientAdapter: adapter,
    maxGetRetries: 0,
    enableDebugLogging: false,
  );
}

ProviderContainer _containerWithStub() {
  final adapter = _StubAdapter((options) async {
    final path = options.uri.path;
    if (path.endsWith('/dashboard')) {
      return _jsonResponse({
        'data': {
          'summary': {},
          'latest_komplains': [],
          'latest_permintaans': [],
        },
      });
    }
    if (path.endsWith('/teknisi/antrean')) {
      return _jsonResponse({
        'data': {
          'available': [],
          'mine': [],
          'summary': {
            'available': 2,
            'active': 1,
            'pending': 0,
            'near_expired': 0,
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
  return container;
}

void main() {
  testWidgets('technician home works tickets instead of submitting requests', (
    WidgetTester tester,
  ) async {
    final container = _containerWithStub();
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
        child: const MaterialApp(home: HomePage(key: ValueKey('tech-home'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Permintaan'), findsNothing);
    expect(find.text('Komplain'), findsNothing);
    expect(find.text('Request Permintaan Baru'), findsNothing);
    expect(find.text('Dashboard Permintaan'), findsNothing);
    expect(find.text('Jawab Kendala User'), findsOneWidget);
    expect(find.text('Antrean Teknisi'), findsWidgets);
    expect(find.text('Antrean'), findsOneWidget);

    await tester.tap(find.text('Jawab Kendala User'));
    await tester.pumpAndSettle();
    expect(find.byType(AntreanTeknisiPage), findsOneWidget);
  });

  testWidgets('reporter home keeps request and complaint menus', (
    WidgetTester tester,
  ) async {
    final container = _containerWithStub();
    addTearDown(container.dispose);
    container.read(authSessionProvider.notifier).signIn(
          username: 'pelapor',
          displayName: 'Pelapor',
          isAdmin: false,
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage(key: ValueKey('user-home'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Permintaan'), findsWidgets);
    expect(find.text('Komplain'), findsWidgets);
    expect(find.text('Request Permintaan Baru'), findsOneWidget);
    expect(find.text('Dashboard Permintaan'), findsOneWidget);
    expect(find.text('Jawab Kendala User'), findsNothing);
  });

  testWidgets('admin home exposes admin panel and hides submission menus', (
    WidgetTester tester,
  ) async {
    final container = _containerWithStub();
    addTearDown(container.dispose);
    container.read(authSessionProvider.notifier).signIn(
          username: 'admin.it',
          displayName: 'Admin IT',
          isAdmin: true,
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage(key: ValueKey('admin-home'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Permintaan'), findsNothing);
    expect(find.text('Komplain'), findsNothing);
    expect(find.text('Request Permintaan Baru'), findsNothing);
    expect(find.text('Dashboard Admin IT'), findsOneWidget);
    expect(find.text('Panel Monitoring Admin'), findsOneWidget);
    expect(find.byTooltip('Panel Admin'), findsOneWidget);

    await tester.tap(find.text('Panel Monitoring Admin'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminDashboardPage), findsOneWidget);
  });

  testWidgets('router blocks technicians from request submission routes', (
    WidgetTester tester,
  ) async {
    final container = _containerWithStub();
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
          username: 'teknisi',
          displayName: 'Teknisi IT',
          isAdmin: false,
          isTeknisi: 1,
        );
    await tester.pumpAndSettle();

    for (final route in [
      AppRoutes.permintaan,
      AppRoutes.komplain,
      AppRoutes.dashboardReq,
      AppRoutes.admin,
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      expect(
        find.byType(AdminDashboardPage),
        findsOneWidget,
        reason: '$route harus diarahkan ke Dashboard Admin terpadu (Web parity)',
      );
    }
  });

  testWidgets('login fallback never treats technician username as admin', (
    WidgetTester tester,
  ) async {
    LoginPage.enableMockFallback = true;
    LoginPage.mockFallbackIsAdmin = false;
    addTearDown(() {
      LoginPage.enableMockFallback = false;
      LoginPage.mockFallbackIsAdmin = false;
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'teknisi');
    await tester.enterText(fields.at(1), 'secret123');
    final loginBtn = find.text('Masuk ke Akun');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.byType(AdminDashboardPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });
}
