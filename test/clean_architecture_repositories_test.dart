import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/services/api_service.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<RequestOptions> captured = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    captured.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _ok(Map<String, dynamic> data) {
  return ResponseBody.fromString(
    jsonEncode({'success': true, ...data}),
    200,
    headers: {Headers.contentTypeHeader: ['application/json']},
  );
}

void main() {
  test('All 7 Clean Architecture domain repositories resolve via Riverpod DI', () {
    final adapter = _StubAdapter((_) async => _ok({'data': {}}));
    final testClient = MobileApiClient(
      baseUrl: 'http://test.local/api/v1',
      httpClientAdapter: adapter,
      maxGetRetries: 0,
      enableDebugLogging: false,
    );

    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(testClient)],
    );
    addTearDown(container.dispose);

    expect(container.read(authRepositoryProvider), isA<AuthRepository>());
    expect(container.read(ticketRepositoryProvider), isA<TicketRepository>());
    expect(
      container.read(technicianRepositoryProvider),
      isA<TechnicianRepository>(),
    );
    expect(container.read(qrRepositoryProvider), isA<QrRepository>());
    expect(container.read(adminRepositoryProvider), isA<AdminRepository>());
    expect(
      container.read(adminMonitoringRepositoryProvider),
      isA<AdminMonitoringRepository>(),
    );
    expect(
      container.read(notificationRepositoryProvider),
      isA<NotificationRepository>(),
    );
  });

  test('ApiService facade delegates cleanly to domain repositories', () async {
    final adapter = _StubAdapter((options) async {
      final path = options.uri.path.replaceFirst('/api/v1/', '');
      if (path == 'notifications/unread-count') {
        return _ok({'data': {'unread_count': 3}});
      }
      if (path == 'qr/on-duty') {
        return _ok({'data': {'active': true, 'qr_payload': 'RSAB|1|abc'}});
      }
      if (path == 'dashboard') {
        return _ok({'data': {'total_komplain': 12}});
      }
      if (path == 'admin/sla-alerts') {
        return _ok({'data': {'tickets': [], 'count': 0}});
      }
      return _ok({'data': {}});
    });

    final api = ApiService(
      apiClient: MobileApiClient(
        baseUrl: 'http://test.local/api/v1',
        httpClientAdapter: adapter,
        tokenProvider: () => 'tok_test',
        maxGetRetries: 0,
        enableDebugLogging: false,
      ),
    );

    final unread = await api.getNotificationUnreadCount();
    expect(unread['unread_count'], 3);
    final qr = await api.getQrOnDuty();
    expect(qr['active'], isTrue);
    final dash = await api.getDashboard();
    expect(dash['total_komplain'], 12);
    final sla = await api.getAdminSlaAlerts();
    expect(sla['count'], 0);

    final paths = adapter.captured
        .map((r) => r.uri.path.replaceFirst('/api/v1/', ''))
        .toList();
    expect(paths, [
      'notifications/unread-count',
      'qr/on-duty',
      'dashboard',
      'admin/sla-alerts',
    ]);
  });
}
