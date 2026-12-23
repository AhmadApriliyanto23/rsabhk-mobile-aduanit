import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/config/feature_flags.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/core/network/api_error_formatter.dart';
import 'package:req_rsab/features/admin/data/admin_monitoring_repository.dart';
import 'package:req_rsab/features/admin/data/admin_repository.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';
import 'package:req_rsab/features/komplain/data/ticket_repository.dart';
import 'package:req_rsab/features/teknisi/data/technician_repository.dart';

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

ResponseBody _ok(Object? data, {String msg = 'OK'}) {
  return ResponseBody.fromString(
    jsonEncode({'status': true, 'data': data, 'msg': msg}),
    200,
    headers: {Headers.contentTypeHeader: ['application/json']},
  );
}

MobileApiClient _client(_StubAdapter adapter) => MobileApiClient(
      baseUrl: 'http://172.16.111.205:8002/api/v1',
      httpClientAdapter: adapter,
      maxGetRetries: 0,
      enableDebugLogging: false,
    );

void main() {
  group('Server 8002 — AuthRepository', () {
    test('logout uses POST /auth/logout and getMe uses GET /auth/me', () async {
      final adapter = _StubAdapter((opt) async {
        if (opt.path == 'auth/me') {
          return _ok({
            'id': 7,
            'name': 'Admin IT',
            'username': 'admin',
            'email': 'admin@rsabhk.co.id',
            'role_id': 1,
            'is_teknisi': 0,
          });
        }
        return _ok({});
      });
      final repo = AuthRepository(_client(adapter));

      final me = await repo.getMe();
      expect(me.id, 7);
      expect(me.isAdmin, isTrue);
      expect(me.isTeknisi, 0);

      await repo.logout(token: 'tok-123');
      expect(adapter.captured.last.method, 'POST');
      expect(adapter.captured.last.path, 'auth/logout');
    });

    test('updateProfile sends integer ruangan & extension without jenis_pelapor', () async {
      final adapter = _StubAdapter((_) async => _ok({'id': 5, 'name': 'Budi'}));
      final repo = AuthRepository(_client(adapter));

      await repo.updateProfile(
        name: 'Budi',
        jenisPelapor: 'Internal',
        unitKerja: 'IGD',
        ruangan: '12',
        noTelepon: '081234567890',
        extension: '104',
      );

      final req = adapter.captured.single;
      expect(req.method, 'PUT');
      expect(req.path, 'profile');
      final body = Map<String, dynamic>.from(req.data as Map);
      expect(body['ruangan'], 12);
      expect(body['extension'], 104);
      expect(body.containsKey('jenis_pelapor'), isFalse);
    });
  });

  group('Server 8002 — TicketRepository', () {
    test('getOptions aggregates /master/* without hardcoded tipes', () async {
      final adapter = _StubAdapter((opt) async {
        if (opt.path == 'master/unit-kerja-permintaan') {
          return _ok([{'name': 'IGD'}, {'name': 'Farmasi'}]);
        }
        if (opt.path == 'master/ruangan') {
          return _ok([{'name': 'Ruang 1'}]);
        }
        return _ok([]);
      });
      final repo = TicketRepository(_client(adapter));

      final options = await repo.getOptions(forceRefresh: true);
      expect(options.units, ['IGD', 'Farmasi']);
      expect(options.ruangans, ['Ruang 1']);
      expect(options.tipes, isEmpty);
      expect(adapter.captured.any((r) => r.path == 'options'), isFalse);
    });

    test('getRuanganByUnit and getPegawaiByUnit call SMART v1 master endpoints', () async {
      final adapter = _StubAdapter((opt) async {
        if (opt.path == 'master/ruangan-by-unit') {
          return _ok([{'nama_ruangan': 'Poli Anak'}]);
        }
        if (opt.path == 'master/pegawai-by-unit') {
          return _ok([{'nama': 'dr. Rina'}]);
        }
        return _ok([]);
      });
      final repo = TicketRepository(_client(adapter));

      final rooms = await repo.getRuanganByUnit('Poli');
      final staff = await repo.getPegawaiByUnit('Poli');
      expect(rooms, ['Poli Anak']);
      expect(staff, ['dr. Rina']);
      expect(adapter.captured[0].queryParameters['unit'], 'Poli');
      expect(adapter.captured[1].queryParameters['unit'], 'Poli');
    });

    test('submitUlasan normalizes ulasan_kategori to server 8002 enum', () async {
      final adapter = _StubAdapter((_) async => _ok({}));
      final repo = TicketRepository(_client(adapter));

      await repo.submitUlasan(
        ticketNo: 'A0000001',
        komplainId: 42,
        rating: 5,
        ulasanKategori: 'Respon Cepat, Ramah',
        ulasanKategoris: const ['Respon Cepat', 'Ramah'],
        ulasan: 'Mantap',
      );

      final req = adapter.captured.single;
      expect(req.method, 'POST');
      expect(req.path, 'komplain/42/ulasan');
      final body = Map<String, dynamic>.from(req.data as Map);
      expect(body['rating'], 5);
      expect(body['ulasan_kategori'], 'Baik Sekali');
      expect(body['ulasan'], '[Respon Cepat, Ramah] Mantap');
    });

    test('userCancelKomplain & userCancelPermintaan use official /batal endpoints', () async {
      final adapter = _StubAdapter((_) async => _ok({}));
      final repo = TicketRepository(_client(adapter));

      await repo.userCancelKomplain(
        ticketNo: 'A001',
        komplainId: 42,
        validasiNohp: '5678',
        keteranganBatal: 'Sudah normal',
      );
      await repo.userCancelPermintaan(
        ticketNo: 'P001',
        permintaanId: 88,
        validasiNohp: '1234',
        keterangan: 'Tidak jadi',
      );

      expect(adapter.captured[0].method, 'POST');
      expect(adapter.captured[0].path, 'komplain/42/batal');
      expect((adapter.captured[0].data as Map)['keterangan_batal'], 'Sudah normal');
      expect(adapter.captured[1].method, 'POST');
      expect(adapter.captured[1].path, 'permintaan/88/batal');
      expect((adapter.captured[1].data as Map)['keterangan'], 'Tidak jadi');
    });
  });

  group('Server 8002 — AdminRepository & AdminMonitoringRepository', () {
    test('getRatingReport and getAssignKomplainDetail use official assign-komplain endpoints', () async {
      final adapter = _StubAdapter((opt) async {
        if (opt.path == 'admin/assign-komplain/rekap-rating') {
          expect(opt.queryParameters['tanggal_awal'], '2026-12-01');
          expect(opt.queryParameters['tanggal_akhir'], '2026-12-31');
          return _ok({
            'total_rating': 2,
            'rata_rata': 4.5,
            'belum_rating': 1,
            'sebaran': {'5': 1, '4': 1, '3': 0, '2': 0, '1': 0},
            'per_teknisi': [
              {
                'user_id': 10,
                'nama': 'Budi',
                'jumlah_rating': 2,
                'rata_rata': 4.5,
                'terendah': 4,
                'tertinggi': 5,
              },
            ],
          });
        }
        if (opt.path == 'admin/assign-komplain') {
          expect(opt.queryParameters['sudah_rating'], 'true');
          return _ok([
            {
              'id': 77,
              'komplain': {'id': 1, 'ticket_no': 'A001', 'unit_kerja': 'IGD'},
              'teknisi': {'id': 10, 'nama': 'Budi'},
              'rating': 5,
              'ulasan_kategori': 'Baik Sekali',
              'ulasan_isi': 'Cepat',
            },
          ]);
        }
        if (opt.path == 'admin/assign-komplain/77') {
          return _ok({
            'id': 77,
            'komplain': {'id': 1, 'ticket_no': 'A001', 'unit_kerja': 'IGD'},
            'teknisi': {'id': 10, 'nama': 'Budi'},
            'rating': 5,
            'ulasan_kategori': 'Baik Sekali',
            'ulasan_isi': 'Cepat',
            'durasi_menit': 12,
          });
        }
        return _ok({});
      });
      final repo = AdminRepository(_client(adapter));
      final report = await repo.getRatingReport(bulan: '2026-12');

      expect(report['total_rated'], 2);
      expect(report['average_rating'], 4.5);
      expect((report['distribution'] as Map)['5'], 1);
      expect((report['per_teknisi'] as List).single['name'], 'Budi');
      expect((report['recent'] as List).single['assign_id'], 77);

      final detail = await repo.getAssignKomplainDetail(77);
      expect(detail['id'], 77);
      expect(detail['durasi_menit'], 12);
    });

    test('monitoring SMART, Serenic, and Aplikasi match server 8002 paths & payloads', () async {
      final adapter = _StubAdapter((opt) async {
        if (opt.path == 'aplikasi') {
          return _ok([{'id': 1, 'name': 'SIMRS', 'url': 'http://simrs'}]);
        }
        if (opt.path == 'admin/serenic/logs') {
          return _ok([{'service': 'encounter', 'date': '2026-12-16', 'total': 10}]);
        }
        return _ok({});
      });
      final repo = AdminMonitoringRepository(_client(adapter));

      await repo.getMonitoringSmart();
      await repo.cancelMonitoringSmartQuery(mode: 'pid', pid: 991);
      await repo.cancelMonitoringSmartQuery(mode: 'all');
      await repo.cancelMonitoringSmartQuery(mode: 'long');
      final logs = await repo.getSerenicLogs();
      await repo.getSerenicDetail(service: 'encounter', date: '2026-12-16');
      await repo.postSerenicEncounter(['REG01']);
      await repo.updateSerenicEncounterById(
        encounter: 'ENC-1',
        noteRujukan: 'Rujuk',
      );
      final apps = await repo.getAplikasi();
      await repo.createAplikasi(namaAplikasi: 'E-Klaim', url: 'http://eklaim');

      final paths = adapter.captured.map((r) => '${r.method} ${r.path}').toList();
      expect(paths, containsAll([
        'GET admin/monitoring/health',
        'GET admin/monitoring/queries',
        'POST admin/monitoring/queries/991/cancel',
        'POST admin/monitoring/queries/cancel-all',
        'POST admin/monitoring/queries/cancel-long',
        'GET admin/serenic/logs',
        'GET admin/serenic/logs/detail',
        'POST admin/serenic/encounters',
        'POST admin/serenic/encounters/update',
        'GET aplikasi',
        'POST admin/aplikasi',
      ]));
      expect(logs.length, 1);
      expect(apps.single['nama_aplikasi'], 'SIMRS');
      expect((adapter.captured.last.data as Map)['name'], 'E-Klaim');
    });
  });

  group('Server 8002 — TechnicianRepository, FeatureFlags & Error Formatter', () {
    test('TechnicianRepository transitions route to PUT /admin/komplain/{id}/status', () async {
      final adapter = _StubAdapter((_) async => _ok({}));
      final repo = TechnicianRepository(_client(adapter));

      await repo.startProcessKomplain('A001', komplainId: 10, assignId: 3);
      await repo.completeKomplain(ticketNo: 'A001', komplainId: 10, catatan: 'Beres');
      await repo.submitPendingNote(ticketNo: 'A001', komplainId: 10, catatan: 'Tunggu part');

      expect(adapter.captured[0].method, 'PUT');
      expect(adapter.captured[0].path, 'admin/komplain/10/status');
      expect((adapter.captured[0].data as Map)['status_id'], '2');
      expect((adapter.captured[1].data as Map)['status_id'], '4');
      expect((adapter.captured[2].data as Map)['status_id'], '3');
    });

    test('FeatureFlags default false for unready endpoints & error formatter strips jargon', () {
      expect(FeatureFlags.enableNotifications, isFalse);
      expect(FeatureFlags.enableQrFeatures, isFalse);
      expect(FeatureFlags.enableSlaAlerts, isFalse);
      expect(FeatureFlags.enableUserMutations, isFalse);

      expect(
        formatUserFriendlyError(const ApiException(422, 'ApiException(422): Field wajib')),
        'Field wajib',
      );
      expect(
        formatUserFriendlyError(const ApiException(0, 'timeout', isTimeout: true)),
        contains('terlalu lama'),
      );
    });
  });

  group('Production Flows — Menunggu Rating, RBAC & Technician Ranking', () {
    test('Komplain status 4 transitions from Menunggu Rating to Selesai after rating', () {
      final unrated = AdminTicket(
        ticketNo: 'A00000010',
        jenis: 'Komplain',
        unitKerja: 'IGD',
        pelapor: 'Rina',
        noTelepon: '081234567890',
        judul: 'Printer macet',
        keterangan: 'Tidak bisa cetak',
        tanggal: '17-12-2026',
        status: 'Selesai',
        statusId: 4,
      );
      expect(unrated.isAwaitingRating, isTrue);
      expect(unrated.effectiveStatus, 'Menunggu Rating');

      final rated = AdminTicket(
        ticketNo: 'A00000010',
        jenis: 'Komplain',
        unitKerja: 'IGD',
        pelapor: 'Rina',
        noTelepon: '081234567890',
        judul: 'Printer macet',
        keterangan: 'Tidak bisa cetak',
        tanggal: '17-12-2026',
        status: 'Selesai',
        statusId: 4,
        rating: 5.0,
        ulasanAt: '2026-12-17 09:00:00',
      );
      expect(rated.isAwaitingRating, isFalse);
      expect(rated.isRated, isTrue);
      expect(rated.effectiveStatus, 'Selesai');

      final userDone = AdminTicket(
        ticketNo: 'A00000011',
        jenis: 'Komplain',
        unitKerja: 'IGD',
        pelapor: 'Rina',
        noTelepon: '081234567890',
        judul: 'Kabel longgar',
        keterangan: 'Sudah beres sendiri',
        tanggal: '17-12-2026',
        status: 'Selesai oleh User',
        statusId: 7,
      );
      expect(userDone.isAwaitingRating, isFalse);
      expect(userDone.effectiveStatus, 'Selesai oleh User');
    });

    test('AuthSession RBAC distinguishes Admin-only, Technician, and Unit cleanly', () {
      const adminOnly = AuthSession(
        isAuthenticated: true,
        isAdmin: true,
        isTeknisi: 0,
        displayName: 'Admin IT',
        username: 'admin',
      );
      const technician = AuthSession(
        isAuthenticated: true,
        isAdmin: true,
        isTeknisi: 1,
        displayName: 'Teknisi Budi',
        username: 'budi',
      );
      const unitUser = AuthSession(
        isAuthenticated: true,
        isAdmin: false,
        isTeknisi: 0,
        displayName: 'Ns. Rina',
        username: 'rina',
      );

      expect(adminOnly.isAdminOnly, isTrue);
      expect(adminOnly.isTechnician, isFalse);
      expect(technician.isAdminOnly, isFalse);
      expect(technician.isTechnician, isTrue);
      expect(unitUser.isAdminOnly, isFalse);
      expect(unitUser.isTechnician, isFalse);
    });

    test('AdminDashboardState sorts technicianPerfRows by highest rating then reviews', () {
      final state = AdminDashboardState(
        draftMonth: DateTime(2026, 12),
        appliedMonth: DateTime(2026, 12),
        syncedFromApi: true,
        remoteDashboard: const AdminDashboardKomplainData(
          bulan: '2026-12',
          dibuat: 0,
          ditugaskan: 0,
          proses: 0,
          pending: 0,
          menungguUlasan: 0,
          selesai: 5,
          total: 5,
          teknisiPerforma: [
            {
              'name': 'Teknisi C',
              'total_komplain': 10,
              'rating_rata_rata': 4.2,
              'jumlah_ulasan': 5,
            },
            {
              'name': 'Teknisi A',
              'total_komplain': 4,
              'rating_rata_rata': 5.0,
              'jumlah_ulasan': 3,
            },
            {
              'name': 'Teknisi B',
              'total_komplain': 6,
              'rating_rata_rata': 4.8,
              'jumlah_ulasan': 4,
            },
          ],
          teknisiList: [],
          statuses: [],
        ),
      );
      final ranked = state.technicianPerfRows.map((r) => r.namaTeknisi).toList();
      expect(ranked, ['Teknisi A', 'Teknisi B', 'Teknisi C']);
    });
  });
}
