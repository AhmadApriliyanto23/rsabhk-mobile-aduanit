import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/features/admin/data/admin_monitoring_repository.dart';
import 'package:req_rsab/features/admin/data/admin_repository.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';

void main() {
  group('Domain Repositories & MobileApiClient', () {
    test('AuthRepository.login parses valid admin user payload', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/login');
        expect(request.method, 'POST');
        return http.Response(
          jsonEncode({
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
          }),
          200,
        );
      });

      final repo = AuthRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          client: client,
        ),
      );
      final user = await repo.login(username: 'test', password: 'secret');
      expect(user.id, 1);
      expect(user.name, 'Test Teknisi');
      expect(user.isAdmin, isTrue);
      expect(user.isTeknisi, 1);
    });

    test('AuthRepository.login throws ApiException(401) on invalid credentials', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Username atau password salah.',
          }),
          401,
        );
      });

      final repo = AuthRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          client: client,
        ),
      );

      expect(
        () => repo.login(username: 'admin', password: 'wrong'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', contains('salah')),
        ),
      );
    });

    test('AdminRepository.getDashboardKomplain parses 6 stats & teknisi_performa', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/admin/dashboard-komplain');
        expect(request.url.queryParameters['bulan'], '2026-11');
        return http.Response(
          jsonEncode({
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
          }),
          200,
        );
      });

      final repo = AdminRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          client: client,
        ),
      );
      final dash = await repo.getDashboardKomplain(bulan: '2026-11');
      expect(dash.dibuat, 2);
      expect(dash.menungguUlasan, 3);
      expect(dash.selesai, 5);
      expect(dash.total, 12);
      expect(dash.teknisiPerforma.length, 1);
      expect(dash.teknisiList.first['name'], 'Test Teknisi');
    });

    test('AdminMonitoringRepository loads Smart, Users, and Aplikasi endpoints', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/monitoring-smart')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'apps': {
                  'smartV1': {'status_code': 200, 'is_ok': true, 'latency_ms': 120},
                },
                'database': {'ok': true, 'active_total': 4, 'active_over_2min': 0},
              },
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/users')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {'id': 1, 'name': 'Test Teknisi', 'is_active': 1},
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {'id': 10, 'nama_aplikasi': 'SIMRS SmartV1', 'url': 'https://smart.rsabhk.co.id'},
            ],
          }),
          200,
        );
      });

      final repo = AdminMonitoringRepository(
        MobileApiClient(
          baseUrl: 'http://127.0.0.1:8000/api/v1',
          client: client,
        ),
      );

      final smart = await repo.getMonitoringSmart();
      expect((smart['database'] as Map)['active_total'], 4);

      final users = await repo.getUsers();
      expect(users.single['name'], 'Test Teknisi');

      final apps = await repo.getAplikasi();
      expect(apps.single['nama_aplikasi'], 'SIMRS SmartV1');
    });
  });
}
