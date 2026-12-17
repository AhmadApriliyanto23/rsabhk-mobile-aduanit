import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';
import 'package:req_rsab/features/dashboard_req/presentation/providers/dashboard_req_controller.dart';
import 'package:req_rsab/features/qr/presentation/widgets/qr_scanner_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<String> requestedPaths = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestedPaths.add('${options.method} ${options.path}');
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
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

ProviderContainer _createTestContainer(_StubAdapter adapter) {
  final client = MobileApiClient(
    baseUrl: 'http://test.local/api/v1',
    httpClientAdapter: adapter,
    maxGetRetries: 0,
    enableDebugLogging: false,
  );
  return ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(client),
      apiServiceProvider.overrideWithValue(ApiService(apiClient: client)),
    ],
  );
}

void main() {
  group('AdminDashboardController', () {
    test('loads komplain + permintaan, computes KPIs, filters & submits tindak lanjut', () async {
      final now = DateTime.now();
      final mm = now.month.toString().padLeft(2, '0');
      final todayDmy = '15-$mm-${now.year} 09:30';
      Map<String, dynamic>? postedTindakLanjut;

      var komplainStatusId = 2;
      var komplainStatusName = 'Proses';

      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'admin/komplain') {
          return _jsonResponse({
            'data': [
              {
                'id': 91,
                'no_tiket': 'KMP-2026-001',
                'pic_internal': 'Ns. Raka',
                'unit_kerja_internal': 'IGD',
                'kerusakan': 'Printer Macet',
                'keterangan': 'Kertas tersangkut',
                'status_id': komplainStatusId,
                'status': komplainStatusName,
                'teknisi': [
                  {'name': 'Andi Pratama'},
                ],
                'created_at': todayDmy,
              },
            ],
            'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
          });
        }
        if (path == 'options') {
          return _jsonResponse({
            'data': {
              'units': ['IGD', 'Farmasi'],
              'ruangans': ['Ruang Teratai'],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
                {'id': 2, 'name': 'Proses'},
                {'id': 4, 'name': 'Selesai'},
              ],
            },
          });
        }
        if (path == 'admin/komplain/dashboard') {
          return _jsonResponse({
            'data': {
              'bulan': '${now.year}-$mm',
              'summary': {
                'dibuat': 1,
                'proses': 2,
                'pending': 0,
                'menunggu_ulasan': 0,
                'selesai': 3,
                'total': 6,
              },
              'teknisi_performa': [
                {
                  'name': 'Andi Pratama',
                  'total_komplain': 3,
                  'rating_rata_rata': 4.8,
                  'jumlah_ulasan': 2,
                  'kurang_15_menit': 2,
                  'lebih_15_menit': 1,
                  'proses_kurang_30_menit': 3,
                  'proses_lebih_30_menit': 0,
                },
              ],
              'teknisi_list': [
                {'id': 7, 'name': 'Andi Pratama', 'email': 'andi@rsab.local'},
              ],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
                {'id': 2, 'name': 'Proses'},
                {'id': 4, 'name': 'Selesai'},
              ],
            },
          });
        }
        if (path == 'admin/permintaan') {
          return _jsonResponse({
            'data': {
              'data': [
                {
                  'id': 9,
                  'ticket_no': 'REQ-2026-009',
                  'pic': 'Apt. Nadia',
                  'unit_kerja': 'Farmasi',
                  'permintaan': 'Modul E-Resep',
                  'keterangan': 'Tambah validasi',
                  'status_id': 1,
                  'status': 'Dibuat',
                  'created_at': todayDmy,
                },
              ],
            },
          });
        }
        if (path == 'admin/komplain/91/status' &&
            options.method == 'PUT') {
          postedTindakLanjut = Map<String, dynamic>.from(options.data as Map);
          komplainStatusId = int.parse(postedTindakLanjut!['status_id']);
          komplainStatusName = komplainStatusId == 4 ? 'Selesai' : 'Proses';
          return _jsonResponse({'success': true, 'message': 'Tersimpan'});
        }
        return _jsonResponse({'data': {}}, statusCode: 404);
      });

      final container = _createTestContainer(adapter);
      addTearDown(container.dispose);
      final sub = container.listen(adminDashboardControllerProvider, (_, _) {});
      addTearDown(sub.close);

      final ctrl = container.read(adminDashboardControllerProvider.notifier);
      final ok = await ctrl.loadAdminData(showFeedback: false);
      expect(ok, isTrue);

      final state = container.read(adminDashboardControllerProvider);
      expect(state.syncedFromApi, isTrue);
      expect(state.tickets.length, 2);
      // KPI menggabungkan remote komplain + permintaan bulan aktif
      expect(state.dibuatCount, 2); // 1 remote komplain + 1 permintaan Dibuat
      expect(state.prosesCount, 2);
      expect(state.selesaiCount, 3);
      expect(state.totalPeriodeCount, 7); // 6 remote komplain + 1 permintaan
      expect(state.technicianPerfRows.single.namaTeknisi, 'Andi Pratama');
      expect(state.unitFilterOptions, containsAll(['Semua Unit', 'Farmasi', 'IGD']));

      // Filter by status & search query (default tab Open -> REQ-2026-009; tab Proses -> KMP-2026-001)
      ctrl.setStatusFilter('Dibuat');
      expect(
        container.read(adminDashboardControllerProvider).filteredTickets.map((t) => t.ticketNo),
        ['REQ-2026-009'],
      );
      ctrl.resetFilters();
      ctrl.setKomplainTab('proses');
      ctrl.setSearchQuery('printer');
      expect(
        container.read(adminDashboardControllerProvider).filteredTickets.map((t) => t.ticketNo),
        ['KMP-2026-001'],
      );

      // Submit tindak lanjut
      final targetTicket = state.tickets.firstWhere((t) => t.ticketNo == 'KMP-2026-001');
      final err = await ctrl.submitTindakLanjut(
        ticket: targetTicket,
        result: const TindakLanjutResult(
          status: 'Selesai',
          teknisi: 'Andi Pratama — andi@rsab.local',
          prioritas: 'Tinggi',
          catatan: 'Sudah diganti roller',
        ),
        formattedNowTime: 'Hari ini • 10:00',
      );
      expect(err, isNull);
      expect(postedTindakLanjut, isNotNull);
      expect(postedTindakLanjut!['status_id'], '4');
      expect(postedTindakLanjut!['keterangan_selesai'], 'Sudah diganti roller');
      expect(postedTindakLanjut!['assign_to'], [7]);

      // Pastikan status, prioritas, log, dan badge openFollowUpCount langsung terupdate
      final afterState = container.read(adminDashboardControllerProvider);
      final updated =
          afterState.tickets.firstWhere((t) => t.ticketNo == 'KMP-2026-001');
      expect(updated.status, 'Selesai');
      expect(updated.prioritas, 'Tinggi');
      expect(updated.logs.first.catatan, 'Sudah diganti roller');
      expect(afterState.openFollowUpCount, 1); // hanya REQ-2026-009 yang masih open
    });

    test('falls back to local seed tickets when API fails', () async {
      final adapter = _StubAdapter((options) async {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'Offline',
        );
      });

      final container = _createTestContainer(adapter);
      addTearDown(container.dispose);
      final sub = container.listen(adminDashboardControllerProvider, (_, _) {});
      addTearDown(sub.close);

      final ctrl = container.read(adminDashboardControllerProvider.notifier);
      final ok = await ctrl.loadAdminData(showFeedback: false);
      expect(ok, isFalse);

      final state = container.read(adminDashboardControllerProvider);
      expect(state.syncedFromApi, isFalse);
      expect(state.tickets, isNotEmpty);
      expect(state.unitFilterOptions.first, 'Semua Unit');
    });

    test('silent smart monitoring polling updates data without loading flash', () async {
      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'admin/monitoring-smart') {
          return _jsonResponse({
            'data': {
              'apps': {
                'smartV1': {'is_ok': true, 'status_code': 200, 'latency_ms': 42},
              },
              'database': {'ok': true, 'active_total': 3, 'active_over_2min': 0},
            },
          });
        }
        return _jsonResponse({'data': {}}, statusCode: 404);
      });

      final container = _createTestContainer(adapter);
      addTearDown(container.dispose);
      final loadingStates = <bool>[];
      final sub = container.listen(adminDashboardControllerProvider, (_, next) {
        loadingStates.add(next.isLoadingSectionData);
      });
      addTearDown(sub.close);

      final ctrl = container.read(adminDashboardControllerProvider.notifier);
      await ctrl.loadSectionData(AdminSection.monitoringSmart, silent: true);

      final state = container.read(adminDashboardControllerProvider);
      expect(loadingStates, everyElement(isFalse));
      expect(state.remoteMonitoringSmart?['database']?['active_total'], 3);
      expect(state.lastSyncedAt, isNotNull);
    });

    test('QR parser, expired ticket block, 403 non-assigned complete & pending note validation', () async {
      // 1. QR stiker ruangan parser (format lama dengan pelapor ditolak)
      final parsed = parseRoomStickerQr(
        jsonEncode({
          'type': 'rsab_ruangan',
          'v': 1,
          'ruangan': 'Ruang Tanjung',
          'unit_kerja': 'IGD',
        }),
      );
      expect(parsed?.ruangan, 'Ruang Tanjung');
      expect(parsed?.unitKerja, 'IGD');
      expect(parseRoomStickerQr('invalid-qr'), isNull);

      // 2. Non-assigned teknisi -> 403 error message propagated
      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'admin/komplain/403/status') {
          return _jsonResponse(
            {'message': 'Akses ditolak. Hanya teknisi yang ter-assign.'},
            statusCode: 403,
          );
        }
        return _jsonResponse({'data': {}});
      });
      final container = _createTestContainer(adapter);
      addTearDown(container.dispose);
      final sub = container.listen(adminDashboardControllerProvider, (_, _) {});
      addTearDown(sub.close);

      final ctrl = container.read(adminDashboardControllerProvider.notifier);
      final activeTicket = AdminTicket(
        ticketNo: 'KMP-403',
        komplainId: 403,
        jenis: 'Komplain',
        unitKerja: 'IGD',
        pelapor: 'Ns. Uji',
        noTelepon: '0812',
        judul: 'Printer',
        keterangan: 'Macet',
        tanggal: 'Hari ini',
        status: 'Proses',
      );
      final forbiddenErr = await ctrl.completeTicket(ticket: activeTicket);
      expect(forbiddenErr, contains('Akses ditolak'));

      // 3. Expired ticket blocks complete & pending note locally before hitting server
      final expiredTicket = AdminTicket(
        ticketNo: 'KMP-EXP',
        jenis: 'Komplain',
        unitKerja: 'IGD',
        pelapor: 'Ns. Uji',
        noTelepon: '0812',
        judul: 'Printer',
        keterangan: 'Macet',
        tanggal: 'Kemarin',
        status: 'Hangus/Expired',
        isExpired: true,
      );
      expect(
        await ctrl.completeTicket(ticket: expiredTicket),
        contains('hangus'),
      );
      expect(
        await ctrl.submitPendingNote(ticket: activeTicket, catatan: 'abc'),
        contains('minimal 5 karakter'),
      );
    });
  });

  group('DashboardReqController', () {
    test('loads options, merges komplain + permintaan, parses empty teknisi & sorts', () async {
      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'options') {
          return _jsonResponse({
            'data': {
              'ruangans': ['IGD', 'Ruang Teratai'],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
                {'id': 2, 'name': 'Proses'},
              ],
            },
          });
        }
        if (path == 'komplain') {
          return _jsonResponse({
            'data': [
              {
                'ticket_no': 'KMP-2026-010',
                'pic_internal': 'Dr. Bima',
                'unit_kerja_internal': 'IGD',
                'permintaan': 'Hardware',
                'kerusakan': 'PC Mati',
                'teknisi': [],
                'status': 'Proses',
                'created_at': '25-11-2026 08:15',
                'keterangan': 'Butuh cek PSU',
              },
            ],
            'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
          });
        }
        if (path == 'dashboard') {
          return _jsonResponse({
            'data': {
              'summary': {'total': 2},
              'latest_permintaans': [
                {
                  'ticket_no': 'REQ-2026-002',
                  'pic': 'Ns. Clara',
                  'unit_kerja': 'Ruang Teratai',
                  'permintaan': 'Akun SIMRS',
                  'keterangan': 'User baru',
                  'status_id': 1,
                  'created_at': '25-11-2026 09:00',
                },
              ],
            },
          });
        }
        return _jsonResponse({'data': {}}, statusCode: 404);
      });

      final container = _createTestContainer(adapter);
      addTearDown(container.dispose);
      final sub = container.listen(dashboardReqControllerProvider, (_, _) {});
      addTearDown(sub.close);

      final ctrl = container.read(dashboardReqControllerProvider.notifier);
      await ctrl.loadInitialData();

      final state = container.read(dashboardReqControllerProvider);
      expect(state.isLoadingTickets, isFalse);
      expect(state.ticketError, isNull);
      expect(state.displayedTickets.length, 2);

      final komplainRow = state.displayedTickets.first;
      expect(komplainRow['noTiket'], 'KMP-2026-010');
      expect(komplainRow['teknisi'], '-');
      expect(komplainRow['tanggal'], DateTime(2026, 11, 25, 8, 15));

      final permintaanRow = state.displayedTickets.last;
      expect(permintaanRow['noTiket'], 'REQ-2026-002');
      expect(permintaanRow['status'], 'Dibuat');
      expect(permintaanRow['namaPengusul'], 'Ns. Clara');

      // Toggle sort descending
      ctrl.toggleSortByTicketNo();
      final sorted = container.read(dashboardReqControllerProvider);
      expect(sorted.isSortedAscending, isFalse);
      expect(sorted.displayedTickets.first['noTiket'], 'REQ-2026-002');
    });
  });
}
