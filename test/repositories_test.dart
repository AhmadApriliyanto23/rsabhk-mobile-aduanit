import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/features/admin/data/admin_monitoring_repository.dart';
import 'package:req_rsab/features/admin/data/admin_repository.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';

typedef _MockHandler = Future<ResponseBody> Function(RequestOptions options);

class _MockDioAdapter implements HttpClientAdapter {
  _MockDioAdapter(this._handler);

  final _MockHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('Domain Repositories & MobileApiClient (Dio)', () {
    test('AuthRepository.login parses valid admin user payload', () async {
      final adapter = _MockDioAdapter((options) async {
        expect(options.uri.path, '/api/v1/auth/login');
        expect(options.method, 'POST');
        return _jsonResponse({
          'success': true,
          'message': 'Login berhasil',
          'data': {
            'id': 1,
            'name': 'Test Teknisi',
            'username': 'test',
            'email': 'test852@gmail.com',
            'role_id': 2,
            'is_teknisi': 1,
            'is_admin': true,
          },
        }, 200);
      });

      final repo = AuthRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          httpClientAdapter: adapter,
          enableDebugLogging: false,
        ),
      );
      final user = await repo.login(username: 'test', password: 'secret');
      expect(user.id, 1);
      expect(user.name, 'Test Teknisi');
      expect(user.isAdmin, isTrue);
      expect(user.isTeknisi, 1);
    });

    test(
      'AuthRepository.login throws ApiException(401) & triggers onUnauthorized',
      () async {
        var unauthorizedCalled = false;
        final adapter = _MockDioAdapter((_) async {
          return _jsonResponse({
            'success': false,
            'message': 'Username atau password salah.',
          }, 401);
        });

        final repo = AuthRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            onUnauthorized: () => unauthorizedCalled = true,
            enableDebugLogging: false,
          ),
        );

        await expectLater(
          () => repo.login(username: 'admin', password: 'wrong'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.message, 'message', contains('salah')),
          ),
        );
        expect(unauthorizedCalled, isTrue);
      },
    );

    test(
      'AdminRepository.getDashboardKomplain parses 6 stats & teknisi_performa',
      () async {
        final adapter = _MockDioAdapter((options) async {
          expect(options.uri.path, '/api/v1/admin/dashboard-komplain');
          expect(options.uri.queryParameters['bulan'], '2026-11');
          return _jsonResponse({
            'success': true,
            'message': 'Dashboard komplain admin retrieved',
            'data': {
              'bulan': '2026-11',
              'summary': {
                'dibuat': 2,
                'proses': 1,
                'pending': 1,
                'menunggu_ulasan': 3,
                'selesai': 5,
                'total': 12,
              },
              'teknisi_performa': [
                {'id': 1, 'name': 'Test Teknisi', 'total_komplain': 5},
              ],
              'teknisi_list': [
                {'id': 1, 'name': 'Test Teknisi', 'email': 'test852@gmail.com'},
              ],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
              ],
            },
          }, 200);
        });

        final repo = AdminRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            enableDebugLogging: false,
          ),
        );
        final dash = await repo.getDashboardKomplain(bulan: '2026-11');
        expect(dash.dibuat, 2);
        expect(dash.menungguUlasan, 3);
        expect(dash.selesai, 5);
        expect(dash.total, 12);
        expect(dash.teknisiPerforma.length, 1);
        expect(dash.teknisiList.first['name'], 'Test Teknisi');
      },
    );

    test(
      'AdminMonitoringRepository loads Smart, Users, and Aplikasi endpoints',
      () async {
        final adapter = _MockDioAdapter((options) async {
          if (options.uri.path.endsWith('/monitoring-smart')) {
            return _jsonResponse({
              'success': true,
              'data': {
                'apps': {
                  'smartV1': {
                    'status_code': 200,
                    'is_ok': true,
                    'latency_ms': 120,
                  },
                },
                'database': {
                  'ok': true,
                  'active_total': 4,
                  'active_over_2min': 0,
                },
              },
            }, 200);
          }
          if (options.uri.path.endsWith('/users')) {
            return _jsonResponse({
              'success': true,
              'data': [
                {'id': 1, 'name': 'Test Teknisi', 'is_active': 1},
              ],
            }, 200);
          }
          return _jsonResponse({
            'success': true,
            'data': [
              {
                'id': 10,
                'nama_aplikasi': 'SIMRS SmartV1',
                'url': 'https://smart.rsabhk.co.id',
              },
            ],
          }, 200);
        });

        final repo = AdminMonitoringRepository(
          MobileApiClient(
            baseUrl: 'http://127.0.0.1:8000/api/v1',
            httpClientAdapter: adapter,
            enableDebugLogging: false,
          ),
        );

        final smart = await repo.getMonitoringSmart();
        expect((smart['database'] as Map)['active_total'], 4);

        final users = await repo.getUsers();
        expect(users.single['name'], 'Test Teknisi');

        final apps = await repo.getAplikasi();
        expect(apps.single['nama_aplikasi'], 'SIMRS SmartV1');
      },
    );

    test(
      'MobileApiClient injects Bearer token & retries idempotent GET on connectionError',
      () async {
        var attempts = 0;
        final adapter = _MockDioAdapter((options) async {
          expect(options.headers['Authorization'], 'Bearer rsab-token-123');
          attempts++;
          if (attempts == 1) {
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'Simulated Wi-Fi drop',
            );
          }
          return _jsonResponse({'success': true, 'data': {'ok': true}}, 200);
        });

        final client = MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          httpClientAdapter: adapter,
          tokenProvider: () => 'rsab-token-123',
          enableDebugLogging: false,
        );

        final res = await client.get('ping');
        expect(attempts, 2);
        expect((res['data'] as Map)['ok'], isTrue);
      },
    );

    test(
      'MobileApiClient never retries POST requests to prevent duplicate tickets',
      () async {
        var attempts = 0;
        final adapter = _MockDioAdapter((options) async {
          attempts++;
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'Simulated Wi-Fi drop',
          );
        });

        final client = MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          httpClientAdapter: adapter,
          enableDebugLogging: false,
        );

        await expectLater(
          () => client.postJson('komplain', {'kerusakan': 'Printer offline'}),
          throwsA(
            isA<ApiException>()
                .having((e) => e.isConnectionError, 'isConnectionError', isTrue),
          ),
        );
        expect(attempts, 1);
      },
    );
  });
}
