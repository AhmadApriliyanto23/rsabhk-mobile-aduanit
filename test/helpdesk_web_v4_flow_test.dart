import 'dart:convert';
import 'dart:typed_data';

import 'package:req_rsab/features/admin/presentation/widgets/history_email_button.dart';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/ticket_status_badge.dart';
import 'package:req_rsab/core/utils/display_name_formatter.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';
import 'package:req_rsab/features/auth/presentation/pages/register_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/profile/presentation/pages/profile_page.dart';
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
  test('Admin requests load list, details and history independently of complaints', () async {
    const base = '/api/v1/admin/permintaan';
    final adapter = _StubAdapter((r) async {
      if (!r.uri.path.startsWith(base)) return _jsonResponse({}, statusCode: 404);
      expect(r.method, 'GET');
      expect(r.headers['Authorization'], 'Bearer rsab_v4_token');
      if (r.uri.path == base) {
        final page = r.queryParameters['page'] ?? 1;
        return _jsonResponse({
          'data': [
            {'id': page + 40, 'ticket_no': 'R00$page', 'status_form': '2',
             'assign_to': 7, 'pic': 'Rina', 'permintaan': 'Data'},
          ],
          'meta': {'current_page': page, 'last_page': 2},
        });
      }
      if (r.uri.path == '$base/41') {
        return _jsonResponse({'data': {'keterangan': 'Data bulanan'}});
      }
      if (r.uri.path == '$base/41/history') {
        return _jsonResponse({'data': [{'history_id': 91, 'status': 'Proses'}]});
      }
      return _jsonResponse({}, statusCode: 404);
    });
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(_client(adapter)),
    ]);
    addTearDown(container.dispose);
    final sub = container.listen(adminDashboardControllerProvider, (_, __) {});
    addTearDown(sub.close);
    final ctrl = container.read(adminDashboardControllerProvider.notifier);
    expect(await ctrl.loadAdminData(showFeedback: false, force: true), isTrue);
    final items = container.read(adminDashboardControllerProvider).tickets;
    expect(items.map((t) => t.permintaanId), [41, 42]);
    expect(items.first.assignTo, 7);
    expect(items.first.status, 'Proses');
    final ticket = await ctrl.fetchTicketDetail(items.first);
    expect(ticket?.detail['keterangan'], 'Data bulanan');
    expect(ticket?.history.single['history_id'], 91);
    expect(adapter.captured.any((r) => r.uri.path == '/api/v1/dashboard'), isFalse);
  });

  test('Status multipart and email use different Admin request IDs', () async {
    const base = '/api/v1/admin/permintaan';
    final adapter = _StubAdapter((r) async {
      expect(r.method, 'POST');
      expect(r.headers['Authorization'], 'Bearer rsab_v4_token');
      if (r.uri.path == '$base/history/91/send-email') {
        return _jsonResponse({'data': null, 'msg': 'Email berhasil terkirim'});
      }
      expect(r.uri.path, '$base/41/status');
      final form = r.data as FormData;
      final fields = Map.fromEntries(form.fields);
      if (fields['status_form'] == '2') {
        expect(fields, {
          'status_form': '2', 'eta_form': '14-12-2026',
          'assign_to': '7', 'keterangan': 'Diproses',
        });
        expect(form.files, isEmpty);
        return _jsonResponse({'data': {'history_id': 91}});
      }
      if (fields['status_form'] == '3') {
        expect(form.files.single.key, 'file_upload_form');
        expect(form.files.single.value.filename, 'hasil.pdf');
      } else {
        expect(fields['status_form'], '5');
      }
      return _jsonResponse({'data': {'history_id': 92, 'email_sent': true}});
    });
    final api = ApiService(apiClient: _client(adapter));
    final result = await api.updateAdminPermintaanStatus(
      ticketNo: 'R001', permintaanId: 41, status: 'Proses',
      assignTo: 7, tanggalEstimasi: '2026-12-14', keterangan: 'Diproses',
    );
    expect(result['message'], contains('Email berhasil terkirim'));
    await api.updateAdminPermintaanStatus(
      ticketNo: 'R001', permintaanId: 41, status: 'Selesai',
      files: [PlatformFile(name: 'hasil.pdf', size: 1, bytes: Uint8List(1))],
    );
    await api.updateAdminPermintaanStatus(
      ticketNo: 'R001', permintaanId: 41, status: 'Batal', keterangan: 'Duplikat',
    );
    await expectLater(api.updateAdminPermintaanStatus(
      ticketNo: 'R001', status: 'Batal',
    ), throwsA(isA<ApiException>()));
    expect(adapter.captured, hasLength(4));
  });

  test('Failed email does not repeat a successful status update', () async {
    final adapter = _StubAdapter((r) async {
      if (r.uri.path.endsWith('/send-email')) return _jsonResponse({}, statusCode: 422);
      return _jsonResponse({'data': {'history_id': 43}});
    });
    final api = ApiService(apiClient: _client(adapter));
    final result = await api.updateAdminPermintaanStatus(
      ticketNo: 'D03', permintaanId: 3, status: 'Proses',
    );
    expect(result['message'], contains('Status tersimpan'));
    expect(adapter.captured, hasLength(2));
  });

  test('Admin complaint dashboard works without the Unit dashboard', () async {
    const root = '/api/v1/admin/komplain';
    final adapter = _StubAdapter((request) async {
      final path = request.uri.path;
      if (!path.startsWith(root)) return _jsonResponse({}, statusCode: 404);
      final data = switch (path.substring(root.length)) {
        '' => {'data': [{'id': 11, 'ticket_no': 'K11', 'status_id': '8'}]},
        '/dashboard' => {'summary': {'total': '45', 'dibuat': 12}},
        '/total' => {'total': 12},
        '/total-tugas' => 6,
        '/tugas/baru' => [{'id': 98, 'komplain_id': 11, 'ticket_no': 'K11'}],
        '/tugas/proses' => [{'id': 99, 'komplain': {'id': 12, 'ticket_no': 'K12'}}],
        '/11' => {'ticket_no': 'K11'},
        '/11/assign' => [{'name': 'Rina', 'user_id': 2}],
        '/11/keterangan' => {'keterangan': 'Layar mati'},
        _ => throw StateError(path),
      };
      return _jsonResponse({'status': true, 'data': data});
    });
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(_client(adapter)),
    ]);
    addTearDown(container.dispose);
    final sub = container.listen(adminDashboardControllerProvider, (_, __) {});
    addTearDown(sub.close);
    final ctrl = container.read(adminDashboardControllerProvider.notifier);
    expect(await ctrl.loadAdminData(showFeedback: false, force: true), isTrue);
    final state = container.read(adminDashboardControllerProvider);
    expect(state.remoteDashboard?.total, 45);
    expect(state.openTabCount, 12);
    expect(state.ditugaskanTabCount, 6);
    expect(state.tickets.map((t) => t.komplainId), [11, 12]);
    expect(state.tickets.map((t) => t.myAssignId), [98, 99]);
    final details = await ctrl.fetchTicketDetail(state.tickets.first);
    expect(details?.detail['keterangan'], 'Layar mati');
    expect(details?.detail['assign_records'].single['name'], 'Rina');
    for (final req in adapter.captured.where((r) => r.uri.path.startsWith(root))) {
      expect(req.headers['Authorization'], 'Bearer rsab_v4_token');
      expect(req.headers['Accept'], 'application/json');
      expect(req.method, 'GET');
    }
  });

  test('Admin PUT uses complaint ID, assignment and status-specific notes', () async {
    final adapter = _StubAdapter((_) async => _jsonResponse({'data': null}));
    final api = ApiService(apiClient: _client(adapter));
    const fields = {2: 'proses', 3: 'pending', 4: 'selesai', 5: 'batal'};
    for (final entry in fields.entries) {
      await api.submitAdminTindakLanjut(
        ticketNo: 'K11', komplainId: 11, assignId: 98,
        statusId: entry.key, catatan: 'Uji',
      );
      final req = adapter.captured.last;
      expect(req.method, 'PUT');
      expect(req.uri.path, '/api/v1/admin/komplain/11/status');
      expect(req.data, {
        'status_id': entry.key.toString(), 'assign_id': 98,
        'keterangan_${entry.value}': 'Uji',
      });
    }
    await api.submitAdminTindakLanjut(
      ticketNo: 'K11', komplainId: 11, statusId: 8, teknisiIds: [4, 6],
    );
    expect(adapter.captured.last.data, {'status_id': '8', 'assign_to': [4, 6]});
    await expectLater(api.submitAdminTindakLanjut(ticketNo: 'K11', statusId: 2),
        throwsA(isA<ApiException>()));
    expect(adapter.captured, hasLength(5));
  });

  test('Admin export receives Excel bytes using the session token', () async {
    final bytes = [0x50, 0x4b, 3, 4, 0xff];
    final adapter = _StubAdapter((_) async => ResponseBody.fromBytes(bytes, 200));
    final api = ApiService(apiClient: _client(adapter));
    final data = await api.exportAdminMonthlyReport(bulan: '2026-12');
    expect(adapter.captured.single.uri.path, '/api/v1/admin/komplain/export');
    expect(adapter.captured.single.headers['Authorization'], 'Bearer rsab_v4_token');
    expect(data['excel'], bytes);
    expect(data['filename'], endsWith('.xlsx'));
  });

  testWidgets('Registration displays active names and sends location IDs', (tester) async {
    final adapter = _StubAdapter((request) async {
      if (request.method == 'POST') {
        return _jsonResponse({'message': 'Test'}, statusCode: 422);
      }
      final unit = request.uri.path.endsWith('/unit-kerja');
      return _jsonResponse({
        'data': [
          {'id': 9, 'name': 'Nonaktif', 'is_active': false},
          {'id': unit ? 25 : 346, 'name': unit ? 'Bedah' : 'Alergi'},
        ],
      });
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(_client(adapter))],
      child: const MaterialApp(home: RegisterPage()),
    ));
    await tester.pumpAndSettle();
    final fields = find.byType(EditableText);
    for (final entry in ['Rina', 'rina01', 'rina@example.com', '081234567890',
      '', 'test1234', 'test1234'].indexed) {
      await tester.enterText(fields.at(entry.$1), entry.$2);
    }
    for (final item in ['Bedah', 'Alergi'].indexed) {
      final field = find.byType(DropdownButtonFormField<String>).at(item.$1);
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.text('Nonaktif'), findsNothing);
      await tester.tap(find.text(item.$2).last);
      await tester.pumpAndSettle();
    }
    final submit = find.text('Daftar & Masuk');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    final post = adapter.captured.singleWhere((r) => r.method == 'POST');
    expect(post.uri.path, '/api/v1/auth/register');
    expect(post.data['unit_kerja'], '25');
    expect(post.data['ruangan'], 346);
    expect(post.data['telephone'], '081234567890');
    expect(post.data.containsKey('no_telepon'), isFalse);
    expect(post.data.containsKey('jenis_pelapor'), isFalse);
    expect(post.data.containsKey('extension'), isFalse);
  });

  testWidgets('Only admin can confirm a history email', (tester) async {
    final adapter = _StubAdapter((_) async => _jsonResponse({
      'status': true, 'data': null, 'msg': 'Email berhasil terkirim',
    }));
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(_client(adapter)),
    ]);
    addTearDown(container.dispose);
    final auth = container.read(authSessionProvider.notifier);
    auth.signIn(username: 'unit', displayName: 'Unit', isAdmin: false);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: HistoryEmailButton(
        ticketNo: 'A123', history: {'history_id': '47', 'id': 9},
      ))),
    ));
    expect(find.text('Kirim email'), findsNothing);
    auth.signIn(username: 'it', displayName: 'IT', isAdmin: false, isTeknisi: 1);
    await tester.pumpAndSettle();
    expect(find.text('Kirim email'), findsNothing);
    auth.signIn(username: 'admin', displayName: 'Admin', isAdmin: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim email'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(adapter.captured, isEmpty);
    await tester.tap(find.text('Kirim email'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    expect(adapter.captured.single.uri.path, endsWith('/history/47/send-email'));
    expect(find.text('Email berhasil terkirim'), findsOneWidget);
  });

  test('Admin sends email by history ID and reads msg with null data', () async {
    final adapter = _StubAdapter((request) async => _jsonResponse({
      'status': true,
      'data': null,
      'msg': 'Email berhasil terkirim',
    }));
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(_client(adapter)),
    ]);
    addTearDown(container.dispose);
    final message = await container.read(adminRepositoryProvider).sendHistoryEmail(47);
    final request = adapter.captured.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/v1/admin/permintaan/history/47/send-email');
    expect(request.headers['Authorization'], 'Bearer rsab_v4_token');
    expect(message, 'Email berhasil terkirim');
  });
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
        if (path == 'admin/komplain/export') {
          return _jsonResponse({'data': {'csv_content': 'a,b', 'total_tickets': 1}});
        }
        if (path == 'admin/komplain/tugas/belum-selesai') {
          return _jsonResponse({
            'data': [
              {'komplain_id': 10, 'assign_id': 22, 'ticket_no': 'KMP-10'},
            ],
          });
        }
        if (path == 'admin/komplain/selesai-backdate') {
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
      expect(adapter.captured.last.uri.path, '/api/v1/admin/komplain/selesai-backdate');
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
        if (path == 'admin/komplain') {
          return _jsonResponse({
            'data': [
              {
                'id': 101,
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
        if (path == 'admin/komplain/dashboard') {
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
        if (path == 'admin/permintaan') {
          return _jsonResponse({'data': {'data': []}});
        }
        if (path == 'admin/komplain/101/status') {
          expect(options.method, 'PUT');
          expect(options.data['assign_id'], 55);
          expect(options.data['status_id'], '2');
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

    test('tab badge counts follow search, unit and kategori filters', () {
      AdminTicket make(String no, String unit, String kat) => AdminTicket(
            ticketNo: no,
            jenis: 'Komplain',
            unitKerja: unit,
            pelapor: 'Pelapor',
            noTelepon: '0812',
            judul: 'Judul $no',
            keterangan: '-',
            tanggal: 'Hari ini',
            status: 'Proses',
            statusId: 2,
            kategori: kat,
          );
      final state = AdminDashboardState(
        draftMonth: DateTime(2026, 12),
        appliedMonth: DateTime(2026, 12),
        tickets: [
          make('A00000008', 'OSDM', 'Hardware'),
          make('A00000007', 'Farmasi', 'Jaringan'),
        ],
        selectedKomplainTab: 'proses',
      );
      expect(state.prosesTabCount, 2);
      expect(state.filteredTickets.length, 2);

      final searched = state.copyWith(searchQuery: 'A00000008');
      expect(searched.prosesTabCount, 1);
      expect(searched.prosesTabCount, searched.filteredTickets.length);

      final byUnit = state.copyWith(selectedUnitFilter: 'Farmasi');
      expect(byUnit.prosesTabCount, 1);
      expect(byUnit.allTabCount, 1);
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

    test(
      'AdminDashboardController defaults to Open, shows ongoing tickets for all technicians to join, and scopes Histori strictly to current user',
      () async {
        final now = DateTime.now();
        final mm = now.month.toString().padLeft(2, '0');
        var joined = false;

        final adapter = _StubAdapter((options) async {
          final path = options.path.replaceFirst(RegExp(r'^/'), '');
          if (path == 'admin/komplain' && options.queryParameters['tab'] == 'histori') {
            return _jsonResponse({
              'data': [
                {
                  'id': 204,
                  'ticket_no': 'KMP-HIST-ME',
                  'unit_kerja': 'IGD',
                  'permintaan': 'Hardware',
                  'pic': 'Ns. Rini',
                  'kerusakan': 'Mouse rusak',
                  'keterangan': 'Sudah diganti',
                  'status_id': 4,
                  'status': 'Selesai',
                  'my_assign_id': 91,
                  'my_is_end': 1,
                  'assigned_teknisi_ids': [9],
                  'assign_records': [
                    {
                      'assign_id': 91,
                      'user_id': 9,
                      'name': 'Budi Santoso',
                      'proses_at': '2026-12-09T08:00:00Z',
                      'selesai_at': '2026-12-09T08:20:00Z',
                      'is_end': 1,
                    },
                  ],
                  'teknisi': [
                    {'id': 9, 'name': 'Budi Santoso'},
                  ],
                  'created_at': '${now.year}-$mm-08 08:00:00',
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
            });
          }
          if (path == 'admin/komplain') {
            return _jsonResponse({
              'data': [
                {
                  'id': 201,
                  'ticket_no': 'KMP-OPEN-1',
                  'unit_kerja': 'Poli Anak',
                  'permintaan': 'Hardware',
                  'pic': 'dr. Santi',
                  'kerusakan': 'Monitor gelap',
                  'keterangan': 'Baru dilaporkan',
                  'status_id': 1,
                  'status': 'Dibuat',
                  'assigned_teknisi_ids': [],
                  'assign_records': [],
                  'created_at': '${now.year}-$mm-09 09:00:00',
                },
                {
                  'id': 202,
                  'ticket_no': 'KMP-PROSES-OTHER',
                  'unit_kerja': 'Farmasi',
                  'permintaan': 'Jaringan',
                  'pic': 'Apt. Nia',
                  'kerusakan': 'Switch hang',
                  'keterangan': 'Sedang dicek Andi',
                  'status_id': 2,
                  'status': 'Proses',
                  'can_join': !joined,
                  'my_assign_id': joined ? 88 : null,
                  'my_is_end': joined ? 0 : null,
                  'can_finish_my_assignment': joined,
                  'assigned_teknisi_ids': joined ? [7, 9] : [7],
                  'assign_records': [
                    {
                      'assign_id': 50,
                      'user_id': 7,
                      'name': 'Andi Pratama',
                      'proses_at': '2026-12-09T09:10:00Z',
                      'is_end': 0,
                    },
                    if (joined)
                      {
                        'assign_id': 88,
                        'user_id': 9,
                        'name': 'Budi Santoso',
                        'proses_at': '2026-12-09T09:15:00Z',
                        'is_end': 0,
                      },
                  ],
                  'teknisi': [
                    {'id': 7, 'name': 'Andi Pratama'},
                    if (joined) {'id': 9, 'name': 'Budi Santoso'},
                  ],
                  'created_at': '${now.year}-$mm-09 09:05:00',
                },
                {
                  'id': 203,
                  'ticket_no': 'KMP-HIST-OTHER',
                  'unit_kerja': 'Lab',
                  'permintaan': 'Software',
                  'pic': 'Analis Lab',
                  'kerusakan': 'Login error',
                  'keterangan': 'Selesai oleh Andi',
                  'status_id': 4,
                  'status': 'Selesai',
                  'assigned_teknisi_ids': [7],
                  'assign_records': [
                    {
                      'assign_id': 60,
                      'user_id': 7,
                      'name': 'Andi Pratama',
                      'proses_at': '2026-12-09T07:00:00Z',
                      'selesai_at': '2026-12-09T07:30:00Z',
                      'is_end': 1,
                    },
                  ],
                  'teknisi': [
                    {'id': 7, 'name': 'Andi Pratama'},
                  ],
                  'created_at': '${now.year}-$mm-09 07:00:00',
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 3},
            });
          }
          if (path == 'komplain/KMP-PROSES-OTHER/join') {
            joined = true;
            return _jsonResponse({'data': {'ticket_no': 'KMP-PROSES-OTHER'}});
          }
          if (path == 'options') {
            return _jsonResponse({
              'data': {'units': ['IGD', 'Farmasi'], 'rooms': [], 'teknisi': []},
            });
          }
          if (path == 'admin/komplain/dashboard') {
            return _jsonResponse({
              'data': {
                'bulan': '${now.year}-$mm',
                'summary': {
                  'dibuat': 1,
                  'ditugaskan': 0,
                  'proses': 1,
                  'pending': 0,
                  'menunggu_ulasan': 0,
                  'selesai': 2,
                  'total': 4,
                },
                'teknisi_performa': [],
                'teknisi_list': [
                  {'id': 7, 'name': 'Andi Pratama'},
                  {'id': 9, 'name': 'Budi Santoso'},
                ],
                'statuses': [],
              },
            });
          }
          if (path == 'admin/permintaan') {
            return _jsonResponse({'data': {'data': []}});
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
        container.read(authSessionProvider.notifier).signIn(
              username: 'teknisi2',
              displayName: 'Budi Santoso',
              userId: 9,
              isAdmin: false,
              isTeknisi: 1,
              token: 'tok_budi',
              expiresAt: DateTime.now().add(const Duration(hours: 8)),
              rememberMe: false,
            );
        final sub =
            container.listen(adminDashboardControllerProvider, (_, __) {});
        addTearDown(sub.close);

        final ctrl = container.read(adminDashboardControllerProvider.notifier);
        await ctrl.loadAdminData(showFeedback: false, force: true);

        // Default tab = Open -> hanya tiket baru
        var state = container.read(adminDashboardControllerProvider);
        expect(state.selectedKomplainTab, 'open');
        expect(state.filteredTickets.map((t) => t.ticketNo), ['KMP-OPEN-1']);

        // Tab Proses -> tiket berjalan milik teknisi lain tetap tampil agar bisa Join
        ctrl.setKomplainTab('proses');
        state = container.read(adminDashboardControllerProvider);
        expect(
          state.filteredTickets.map((t) => t.ticketNo),
          ['KMP-PROSES-OTHER'],
        );
        final ongoing = state.filteredTickets.single;
        expect(ongoing.canJoin, isTrue);
        expect(ongoing.assignedTeknisiNames, ['Andi Pratama']);

        // Teknisi Budi klik Gabung -> assign_records memuat Andi & Budi
        final joinErr = await ctrl.joinTicket(ticket: ongoing);
        expect(joinErr, isNull);
        state = container.read(adminDashboardControllerProvider);
        final afterJoin = state.filteredTickets.single;
        expect(afterJoin.canJoin, isFalse);
        expect(afterJoin.isAssignedToUser(9), isTrue);
        expect(
          afterJoin.assignedTeknisiNames,
          ['Andi Pratama', 'Budi Santoso'],
        );

        // Tab Histori -> hanya tiket selesai yang pernah dikerjakan Budi, BUKAN tiket Andi
        ctrl.setKomplainTab('histori');
        await ctrl.loadMyHistoryTickets();
        state = container.read(adminDashboardControllerProvider);
        expect(state.filteredTickets.map((t) => t.ticketNo), ['KMP-HIST-ME']);
        expect(
          state.filteredTickets.any((t) => t.ticketNo == 'KMP-HIST-OTHER'),
          isFalse,
        );
      },
    );

    test(
      'cleanDisplayName strips role suffixes and Permintaan Selesai (status_id=3) is not treated as Proses/Open',
      () async {
        expect(cleanDisplayName('Budi Santoso (Teknisi IT)'), 'Budi Santoso');
        expect(cleanDisplayName('Andi Pratama (TeknisiIT)'), 'Andi Pratama');
        expect(cleanDisplayName('Ns. Rina Kusuma (Unit RS)'), 'Ns. Rina Kusuma');
        expect(cleanDisplayName('Admin IT (Mobile)'), 'Admin IT');
        expect(
          cleanDisplayNameList('Andi Pratama (Teknisi IT), Budi Santoso (Teknisi IT)'),
          'Andi Pratama, Budi Santoso',
        );

        final now = DateTime.now();
        final mm = now.month.toString().padLeft(2, '0');
        final adapter = _StubAdapter((options) async {
          final path = options.path.replaceFirst(RegExp(r'^/'), '');
          if (path == 'admin/komplain') {
            return _jsonResponse({
              'data': [],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 0},
            });
          }
          if (path == 'options') {
            return _jsonResponse({
              'data': {'units': ['Farmasi'], 'rooms': [], 'teknisi': []},
            });
          }
          if (path == 'admin/komplain/dashboard') {
            return _jsonResponse({
              'data': {
                'bulan': '${now.year}-$mm',
                'summary': {
                  'dibuat': 0,
                  'ditugaskan': 0,
                  'proses': 0,
                  'pending': 0,
                  'menunggu_ulasan': 0,
                  'selesai': 0,
                  'total': 0,
                },
                'teknisi_performa': [],
                'teknisi_list': [
                  {'id': 9, 'name': 'Budi Santoso (Teknisi IT)'},
                ],
                'statuses': [],
              },
            });
          }
          if (path == 'admin/permintaan') {
            return _jsonResponse({
              'data': {
                'data': [
                  {
                    'id': 25,
                    'ticket_no': 'R00000008',
                    'unit_kerja': 'Instalasi Farmasi',
                    'permintaan': 'Pengembangan Aplikasi',
                    'pic': 'Ns. Rina Kusuma (Unit RS)',
                    'keterangan': 'Sudah selesai',
                    'status_id': 3,
                    'status': 'Selesai',
                    'handled_by_user_ids': [9],
                    'created_at': '09-$mm-${now.year} 13:19',
                  },
                ],
              },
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
        container.read(authSessionProvider.notifier).signIn(
              username: 'teknisi2',
              displayName: 'Budi Santoso (Teknisi IT)',
              userId: 9,
              isAdmin: false,
              isTeknisi: 1,
              token: 'tok_budi',
              expiresAt: DateTime.now().add(const Duration(hours: 8)),
              rememberMe: false,
            );
        expect(container.read(authSessionProvider).displayName, 'Budi Santoso');

        final sub =
            container.listen(adminDashboardControllerProvider, (_, __) {});
        addTearDown(sub.close);

        final ctrl = container.read(adminDashboardControllerProvider.notifier);
        await ctrl.loadAdminData(showFeedback: false, force: true);

        var state = container.read(adminDashboardControllerProvider);
        expect(state.selesaiCount, 1);
        expect(state.prosesCount, 0);
        expect(state.dibuatCount, 0);
        expect(state.openFollowUpCount, 0);
        expect(state.openTabCount, 0);
        expect(state.prosesTabCount, 0);
        expect(state.myHistoryTabCount, 1);
        expect(state.tickets.single.pelapor, 'Ns. Rina Kusuma');
        expect(state.liveTeknisiList, ['Budi Santoso']);

        ctrl.setKomplainTab('histori');
        await ctrl.loadMyHistoryTickets();
        state = container.read(adminDashboardControllerProvider);
        expect(state.filteredTickets.map((t) => t.ticketNo), ['R00000008']);
      },
    );

    testWidgets('ProfilePage initial setup sends selected IDs', (tester) async {
      final adapter = _StubAdapter((request) async {
        if (request.uri.path.endsWith('/profile')) {
          return _jsonResponse({'data': request.data ?? {}});
        }
        final unit = request.uri.path.endsWith('/unit-kerja');
        return _jsonResponse({
          'data': [
            {'id': unit ? 25 : 346, 'name': unit ? 'Bedah' : 'Alergi'},
          ],
        });
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_client(adapter))],
        child: const MaterialApp(home: ProfilePage(isInitialSetup: true)),
      ));
      await tester.pumpAndSettle();
      final fields = find.byType(EditableText);
      await tester.enterText(fields.first, 'Rina');
      await tester.enterText(fields.at(1), '081234567890');
      final dropdowns = find.byType(DropdownButtonFormField<String>);
      for (final item in ['Bedah', 'Alergi'].indexed) {
        final field = dropdowns.at(item.$1);
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pumpAndSettle();
        await tester.tap(find.text(item.$2).last);
        await tester.pumpAndSettle();
      }
      final save = find.text('Simpan Profil');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      final put = adapter.captured.singleWhere((r) => r.method == 'PUT');
      expect(put.data['unit_kerja'], '25');
      expect(put.data['ruangan'], '346');
      expect(put.data['telephone'], '081234567890');
      expect(put.data.containsKey('no_telepon'), isFalse);
      final session = ProviderScope.containerOf(
        tester.element(find.byType(ProfilePage)),
        listen: false,
      ).read(authSessionProvider);
      expect(session.profile?.noTelepon, '081234567890');
      expect(session.profile?.isCompleteForAutofill, isTrue);
    });

    test('Unit login skips setup for saved telephone and location IDs', () {
      final profile = UserProfile.fromJson({
        'name': 'Rina',
        'telephone': '081234567890',
        'unit_kerja': 25,
        'ruangan': 346,
      });
      final session = AuthSession(
        isAuthenticated: true,
        isAdmin: false,
        displayName: 'Rina',
        username: 'unit',
        token: 'unit-token',
        profile: profile,
      );
      expect(session.needsProfileSetup, isFalse);
      expect(session.copyWith(profile: const UserProfile()).needsProfileSetup,
          isTrue);
    });

    testWidgets(
      'ProfilePage persists & hydrates profile fields and KomplainFormPage auto-fills only when complete',
      (WidgetTester tester) async {
        // 1. Profil kosong noTelepon -> tidak boleh dianggap lengkap untuk autofill
        const incompleteProfile = UserProfile(
          id: 4,
          name: 'Ns. Rina Kusuma',
          unitKerja: '',
          ruangan: '',
          noTelepon: '',
          profileCompleted: true,
        );
        expect(incompleteProfile.isCompleteForAutofill, isFalse);

        var savedProfile = <String, dynamic>{
          'id': 4,
          'name': 'Ns. Rina Kusuma',
          'username': 'unit',
          'email': 'unit.farmasi@rsabhk.co.id',
          'jenis_pelapor': 'Internal',
          'unit_kerja': 'Instalasi Farmasi',
          'ruangan': 'Ruang Teratai Lt. 3',
          'no_telepon': '081234567890',
          'extension': '1204',
          'profile_completed': true,
        };

        final adapter = _StubAdapter((options) async {
          final path = options.path.replaceFirst(RegExp(r'^/'), '');
          if (path == 'profile' && options.method == 'GET') {
            return _jsonResponse({'data': savedProfile});
          }
          if (path == 'profile' && options.method == 'PUT') {
            final body = Map<String, dynamic>.from(options.data as Map);
            savedProfile = {
              ...savedProfile,
              'name': body['name'],
              'jenis_pelapor': body['jenis_pelapor'],
              'unit_kerja': body['unit_kerja'],
              'ruangan': body['ruangan'],
              'no_telepon': body['no_telepon'],
              'extension': body['extension'] ?? '',
              'profile_completed': true,
            };
            return _jsonResponse({'data': savedProfile});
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
        container.read(authSessionProvider.notifier).signIn(
              username: 'unit',
              displayName: 'Ns. Rina Kusuma',
              userId: 4,
              isAdmin: false,
              isTeknisi: 0,
              token: 'tok_unit',
              profile: incompleteProfile,
              expiresAt: DateTime.now().add(const Duration(hours: 8)),
              rememberMe: false,
            );

        expect(container.read(authSessionProvider).needsProfileSetup, isTrue);

        // Buka ProfilePage -> otomatis hydrate dari GET /api/v1/profile
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: ProfilePage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Instalasi Farmasi'), findsOneWidget);
        expect(find.text('Ruang Teratai Lt. 3'), findsOneWidget);
        expect(find.text('081234567890'), findsOneWidget);
        expect(container.read(authSessionProvider).needsProfileSetup, isFalse);

        // Buka KomplainFormPage -> identitas otomatis terisi & tampil ringkasan lengkap
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: KomplainFormPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ns. Rina Kusuma • Instalasi Farmasi'), findsOneWidget);
        expect(find.text('Ruang Teratai Lt. 3 • 081234567890'), findsOneWidget);
      },
    );

    test('ApiConfig.validateBaseUrl guards release builds from localhost and insecure HTTP', () {
      // Debug mode allows emulator/local HTTP URLs
      expect(
        ApiConfig.validateBaseUrl(
          'http://10.0.2.2:8000/api/v1',
          isRelease: false,
        ),
        isNull,
      );

      // Release mode rejects localhost/emulator hosts
      expect(
        ApiConfig.validateBaseUrl(
          'http://10.0.2.2:8000/api/v1',
          isRelease: true,
        ),
        isNotNull,
      );
      expect(
        ApiConfig.validateBaseUrl(
          'https://127.0.0.1:8000/api/v1',
          isRelease: true,
        ),
        isNotNull,
      );

      // Release mode rejects plain HTTP unless explicitly opted in
      expect(
        ApiConfig.validateBaseUrl(
          'http://172.16.111.242:8000/api/v1',
          isRelease: true,
          allowInsecureHttp: false,
        ),
        isNotNull,
      );
      expect(
        ApiConfig.validateBaseUrl(
          'http://172.16.111.242:8000/api/v1',
          isRelease: true,
          allowInsecureHttp: true,
        ),
        isNull,
      );

      // Release mode accepts HTTPS production domain
      expect(
        ApiConfig.validateBaseUrl(
          'https://permintaan-it.rsabhk.co.id/api/v1',
          isRelease: true,
        ),
        isNull,
      );
    });
  });
}
