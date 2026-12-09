import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/ticket_status_badge.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';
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

MobileApiClient _client(_StubAdapter adapter) {
  return MobileApiClient(
    baseUrl: 'http://test.local/api/v1',
    httpClientAdapter: adapter,
    tokenProvider: () => 'rsab_v4_token',
    maxGetRetries: 0,
    enableDebugLogging: false,
  );
}

void main() {
  group('Web RSAB v4 Flow Sync', () {
    test('KomplainItem & AssignRecordItem parse per-technician Web v4 fields', () {
      final item = KomplainItem(
        raw: {
          'id': 42,
          'ticket_no': 'KMP-2026-042',
          'status_id': 8,
          'status': 'Ditugaskan',
          'display_status': 'Ditugaskan',
          'permintaan': 'Hardware',
          'my_assign_id': 91,
          'my_is_end': 0,
          'can_start_process': true,
          'can_finish_my_assignment': false,
          'assign_records': [
            {
              'assign_id': 91,
              'user_id': 7,
              'name': 'Andi Pratama',
              'proses_at': null,
              'selesai_at': null,
              'is_end': 0,
            },
            {
              'assign_id': 92,
              'user_id': 8,
              'name': 'Budi Santoso',
              'proses_at': '2026-12-09 09:10:00',
              'selesai_at': '2026-12-09 09:25:00',
              'is_end': 1,
              'rating': 5,
              'ulasan': 'Cepat dan ramah',
            },
          ],
        },
      );

      expect(item.statusId, 8);
      expect(item.displayStatus, 'Ditugaskan');
      expect(item['permintaan'], 'Hardware');
      expect(item.myAssignId, 91);
      expect(item.canStartProcess, isTrue);
      expect(item.canFinishMyAssignment, isFalse);
      expect(item.assignRecords, hasLength(2));
      expect(item.assignRecords.first.name, 'Andi Pratama');
      expect(item.assignRecords.first.isFinished, isFalse);
      expect(item.assignRecords.last.isFinished, isTrue);
      expect(item.assignRecords.last.rating, 5);
    });

    test('ApiService hits Web v4 endpoints with kategori, tab, backdate, and Serenic search', () async {
      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'komplain') {
          return _jsonResponse({'data': [], 'meta': {}});
        }
        if (path == 'komplain/KMP-01/mulai-proses') {
          return _jsonResponse({'data': {'ticket_no': 'KMP-01', 'status_id': 2}});
        }
        if (path == 'admin/reports/export') {
          return _jsonResponse({'data': {'csv_content': 'a,b', 'total_tickets': 1}});
        }
        if (path == 'admin/tools/unclosed-assignments') {
          return _jsonResponse({
            'data': [
              {'komplain_id': 10, 'assign_id': 22, 'ticket_no': 'KMP-10'},
            ],
          });
        }
        if (path == 'admin/tools/finish-backdate') {
          return _jsonResponse({'message': 'Penugasan ditutup'});
        }
        if (path == 'admin/serenic/unsent-encounters') {
          return _jsonResponse({
            'data': [
              {'no_registrasi': 'REG01'},
            ],
          });
        }
        return _jsonResponse({'data': {}}, statusCode: 404);
      });

      final api = ApiService(apiClient: _client(adapter));

      await api.getKomplainList(kategori: 'Hardware', tab: 'ditugaskan');
      expect(adapter.captured.last.queryParameters['kategori'], 'Hardware');
      expect(adapter.captured.last.queryParameters['tab'], 'ditugaskan');

      await api.startProcessKomplain('KMP-01', assignId: 5);
      expect(adapter.captured.last.uri.path, '/api/v1/komplain/KMP-01/mulai-proses');
      expect(adapter.captured.last.data, {'assign_id': 5});

      await api.exportAdminMonthlyReport(bulan: '2026-12', kategori: 'Jaringan');
      expect(adapter.captured.last.queryParameters['kategori'], 'Jaringan');

      final unclosed = await api.getAdminUnclosedAssignments(search: 'KMP');
      expect(adapter.captured.last.queryParameters['search'], 'KMP');
      expect(unclosed, hasLength(1));

      await api.finishAdminBackdateAssignment(komplainId: 10, assignId: 22);
      expect(adapter.captured.last.uri.path, '/api/v1/admin/tools/finish-backdate');
      expect(adapter.captured.last.data, {'komplain_id': 10, 'assign_id': 22});

      final serenic = await api.getAdminSerenicUnsentEncounters(search: 'REG01');
      expect(adapter.captured.last.queryParameters['search'], 'REG01');
      expect(serenic.single['no_registrasi'], 'REG01');
    });

    test('AdminDashboardController filters by tab & kategori and starts KPI process', () async {
      final now = DateTime.now();
      final mm = now.month.toString().padLeft(2, '0');
      final todayDmy = '10-$mm-${now.year} 10:00';
      var started = false;

      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'komplain') {
          return _jsonResponse({
            'data': [
              {
                'no_tiket': 'KMP-V4-001',
                'pic_internal': 'Ns. Dini',
                'unit_kerja_internal': 'IGD',
                'permintaan': 'Hardware',
                'kerusakan': 'PC Tidak Menyala',
                'keterangan': 'Power mati',
                'status_id': started ? 2 : 8,
                'status': started ? 'Proses' : 'Ditugaskan',
                'display_status': started ? 'Proses' : 'Ditugaskan',
                'my_assign_id': 55,
                'can_start_process': !started,
                'can_finish_my_assignment': started,
                'teknisi': [
                  {'id': 7, 'name': 'Andi Pratama'},
                ],
                'created_at': todayDmy,
              },
              {
                'no_tiket': 'KMP-V4-002',
                'pic_internal': 'dr. Budi',
                'unit_kerja_internal': 'Farmasi',
                'permintaan': 'Jaringan',
                'kerusakan': 'WiFi Putus',
                'keterangan': 'Sinyal hilang',
                'status_id': 1,
                'status': 'Dibuat',
                'display_status': 'Dibuat',
                'created_at': todayDmy,
              },
            ],
            'meta': {'current_page': 1, 'last_page': 1, 'total': 2},
          });
        }
        if (path == 'options') {
          return _jsonResponse({
            'data': {
              'units': ['IGD', 'Farmasi'],
              'ruangans': ['IGD'],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
                {'id': 2, 'name': 'Proses'},
                {'id': 8, 'name': 'Ditugaskan'},
              ],
            },
          });
        }
        if (path == 'admin/dashboard-komplain') {
          return _jsonResponse({
            'data': {
              'bulan': '${now.year}-$mm',
              'summary': {
                'dibuat': 1,
                'ditugaskan': started ? 0 : 1,
                'proses': started ? 1 : 0,
                'pending': 0,
                'menunggu_ulasan': 0,
                'selesai': 0,
                'total': 2,
              },
              'teknisi_performa': [],
              'teknisi_list': [
                {'id': 7, 'name': 'Andi Pratama'},
              ],
              'statuses': [
                {'id': 1, 'name': 'Dibuat'},
                {'id': 8, 'name': 'Ditugaskan'},
                {'id': 2, 'name': 'Proses'},
              ],
            },
          });
        }
        if (path == 'dashboard') {
          return _jsonResponse({'data': {'latest_permintaans': []}});
        }
        if (path == 'komplain/KMP-V4-001/mulai-proses') {
          started = true;
          return _jsonResponse({'data': {'ticket_no': 'KMP-V4-001', 'status_id': 2}});
        }
        if (path == 'admin/serenic/unsent-encounters') {
          return _jsonResponse({
            'data': [
              {'no_registrasi': 'REG-999'},
            ],
          });
        }
        return _jsonResponse({'data': {}});
      });

      final client = _client(adapter);
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          apiServiceProvider.overrideWithValue(ApiService(apiClient: client)),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(adminDashboardControllerProvider, (_, __) {});
      addTearDown(sub.close);

      final ctrl = container.read(adminDashboardControllerProvider.notifier);
      final ok = await ctrl.loadAdminData(showFeedback: false, force: true);
      expect(ok, isTrue);

      var state = container.read(adminDashboardControllerProvider);
      expect(state.ditugaskanCount, 1);

      ctrl.setKomplainTab('ditugaskan');
      state = container.read(adminDashboardControllerProvider);
      expect(state.filteredTickets.map((t) => t.ticketNo), ['KMP-V4-001']);

      ctrl.setKomplainTab('semua');
      ctrl.setKategoriFilter('Jaringan');
      state = container.read(adminDashboardControllerProvider);
      expect(state.filteredTickets.map((t) => t.ticketNo), ['KMP-V4-002']);

      ctrl.resetFilters();
      final assignedTicket = container
          .read(adminDashboardControllerProvider)
          .tickets
          .firstWhere((t) => t.ticketNo == 'KMP-V4-001');
      final err = await ctrl.startProcessTicket(ticket: assignedTicket);
      expect(err, isNull);

      state = container.read(adminDashboardControllerProvider);
      expect(state.ditugaskanCount, 0);
      expect(state.prosesCount, 1);

      await ctrl.searchSerenicEncounters('REG-999');
      expect(
        container
            .read(adminDashboardControllerProvider)
            .remoteSerenicEncounters
            .single['no_registrasi'],
        'REG-999',
      );
    });

    testWidgets('TicketStatusBadge renders Web v4 statuses cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TicketStatusBadge(status: 'Ditugaskan'),
                TicketStatusBadge(status: 'Menunggu Rating'),
                TicketStatusBadge(status: 'Selesai By User'),
                TicketStatusBadge(status: 'Belum ditutup'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Ditugaskan'), findsOneWidget);
      expect(find.text('Menunggu Rating'), findsOneWidget);
      expect(find.text('Selesai By User'), findsOneWidget);
      expect(find.text('Belum ditutup'), findsOneWidget);
    });

    test('AdminTicket effectiveStatus prioritizes displayStatus', () {
      final ticket = AdminTicket(
        ticketNo: 'KMP-99',
        jenis: 'Komplain',
        unitKerja: 'IGD',
        pelapor: 'Perawat',
        noTelepon: '0812',
        judul: 'Monitor mati',
        keterangan: '-',
        tanggal: 'Hari ini',
        status: 'Selesai',
        displayStatus: 'Menunggu Rating',
        statusId: 4,
        prioritas: 'Normal',
        logs: const [],
      );
      expect(ticket.effectiveStatus, 'Menunggu Rating');
      expect(ticket.isClosedOrExpired, isTrue);
    });
  });
}
