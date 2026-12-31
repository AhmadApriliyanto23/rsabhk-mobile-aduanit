import 'dart:typed_data';

import 'package:req_rsab/features/admin/presentation/widgets/technician_ranking_card.dart';
import 'package:req_rsab/features/admin/data/admin_repository.dart';

import 'package:dio/dio.dart';
import 'package:req_rsab/features/admin/presentation/widgets/complaint_report.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:req_rsab/features/admin/presentation/widgets/admin_request_list.dart'
    show requestDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/main_admin_preview.dart' as preview;
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';

class _SavePreview extends FilePicker {
  Uint8List? saved;
  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    saved = bytes;
    return fileName;
  }
}

void main() {
  testWidgets(
    'Monthly technician ranking handles targets, expansion and month changes',
    (tester) async {
      await tester.pumpWidget(const preview.AdminPreview());
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await settle();
      final card = find.byType(TechnicianRankingCard);
      final container = ProviderScope.containerOf(tester.element(card));
      final ctrl = container.read(adminDashboardControllerProvider.notifier);
      Future<void> month(int m) async {
        ctrl.setDraftMonth(DateTime(2026, m));
        final result = ctrl.applyDraftMonth();
        await settle();
        expect(await result, isTrue);
      }

      Finder label(String s) =>
          find.descendant(of: card, matching: find.text(s));
      await month(1);
      expect(label('36 tiket selesai'), findsOneWidget);
      expect(label('120.0% dari target 30 tiket'), findsOneWidget);
      expect(label('34 dari 36 selesai < 30 menit'), findsOneWidget);
      expect(label('★ 4.50 / 5'), findsOneWidget);
      expect(label('Arif'), findsNothing);
      final expand = label('Lihat semua teknisi (4)');
      await tester.ensureVisible(expand);
      await settle();
      await tester.tap(expand);
      await settle();
      expect(label('Arif'), findsOneWidget);
      expect(label('Belum ada rating'), findsOneWidget);
      await month(2);
      expect(label('Arif'), findsOneWidget);
      expect(label('Sari'), findsNothing);
    },
  );

  testWidgets('Ranking falls back to performance without inventing targets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TechnicianRankingCard(
            month: DateTime(2026, 1),
            monthLabel: 'Januari 2026',
            dashboard: const AdminDashboardKomplainData(
              bulan: '2026-01',
              dibuat: 0,
              proses: 0,
              pending: 0,
              menungguUlasan: 0,
              selesai: 6,
              total: 6,
              teknisiList: [],
              statuses: [],
              teknisiPerforma: [
                {'name': 'Budi', 'total_komplain': '2'},
                {'name': 'Ani', 'total_komplain': 4},
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getTopLeft(find.text('Ani')).dy,
      lessThan(tester.getTopLeft(find.text('Budi')).dy),
    );
    expect(find.textContaining('dari target'), findsNothing);
  });
  test(
    'Both report GETs use the session and exact paths without filters',
    () async {
      final client = MobileApiClient(
        baseUrl: 'https://preview.invalid/api/v1',
        tokenProvider: () => 'demo-token',
        enableDebugLogging: false,
      );
      addTearDown(() => client.dio.close(force: true));
      final calls = <RequestOptions>[];
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) {
            calls.add(o);
            h.resolve(
              Response(
                requestOptions: o,
                statusCode: 200,
                data: o.uri.path.endsWith('/rekap')
                    ? {
                        'data': {
                          'rekap': {'hari': 2},
                        },
                      }
                    : <int>[80, 75, 3, 4],
              ),
            );
          },
        ),
      );
      final api = ComplaintReportApi(client);
      expect((await api.summary())['hari'], 2);
      expect((await api.excel()).extension, 'xlsx');
      expect(calls.map((o) => o.uri.path), [
        '/api/v1/admin/laporan-komplain/rekap',
        '/api/v1/admin/komplain/export',
      ]);
      for (final o in calls) {
        expect(o.method, 'GET');
        expect(o.uri.query, isEmpty);
        expect(o.headers['Authorization'], 'Bearer demo-token');
        expect(o.headers['Accept'], 'application/json');
      }
    },
  );
  test('Request dates support API and local formats', () {
    expect(requestDay('2026-12-15 23:59:00'), DateTime(2026, 12, 15));
    expect(requestDay('15-12-2026 08:00'), DateTime(2026, 12, 15));
    expect(requestDay('-'), isNull);
  });

  testWidgets(
    'Report shows preview summary, filters and saves an Excel workbook',
    (tester) async {
      await tester.pumpWidget(const preview.AdminPreview());
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await settle();
      await tester.tap(find.byIcon(Icons.assignment_outlined).last);
      await settle();
      await tester.tap(find.text('Laporan').first);
      await settle();
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Rata-rata'), findsOneWidget);
      expect(find.text('Daftar Komplain (5)'), findsOneWidget);
      final save = _SavePreview();
      FilePicker.platform = save;
      final export = find.text('Export Excel');
      await tester.ensureVisible(export);
      await settle();
      await tester.tap(export);
      await settle();
      expect(save.saved?.take(4), [80, 75, 3, 4]);
      final filter = find.byKey(const ValueKey('report-filter-kategori'));
      await tester.ensureVisible(filter);
      await settle();
      await tester.tap(filter);
      await settle();
      await tester.tap(find.text('Jaringan').last);
      await settle();
      expect(find.text('Daftar Komplain (2)'), findsOneWidget);
    },
  );

  testWidgets('Admin can switch between complaints and requests', (
    tester,
  ) async {
    await tester.pumpWidget(const preview.AdminPreview());
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await settle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AdminDashboardPage)),
    );
    final state = container
        .read(adminDashboardControllerProvider)
        .copyWith(adminQueue: true);
    List<String> numbers(String tab) => state
        .copyWith(selectedKomplainTab: tab)
        .filteredTickets
        .map((t) => t.ticketNo)
        .toList();
    expect(numbers('open'), containsAll(['DEMO-K01', 'DEMO-A021']));
    expect(numbers('ditugaskan'), ['DEMO-K08']);
    expect(numbers('proses'), ['DEMO-K02', 'DEMO-K03']);
    expect(numbers('histori'), ['DEMO-K04']);
    expect(numbers('semua'), containsAll(['DEMO-K01', 'DEMO-A021']));
    await tester.tap(find.byIcon(Icons.assignment_outlined).last);
    await settle();
    expect(find.byKey(const ValueKey('admin-filter-kategori-dropdown')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('admin-open-laporan-btn')), findsOneWidget);
    // Segmented tab Jenis Tiket: Semua | Komplain | Permintaan
    expect(find.byKey(const ValueKey('admin-jenis-tab-semua')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('admin-jenis-tab-komplain')), findsOneWidget);
    expect(find.byKey(const ValueKey('admin-jenis-tab-permintaan')),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('admin-jenis-tab-permintaan')));
    await settle();
    expect(find.text('#DEMO-A021'), findsOneWidget);
    expect(find.text('#DEMO-K01'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('admin-jenis-tab-komplain')));
    await settle();
    expect(find.text('#DEMO-K01'), findsOneWidget);
    expect(find.text('#DEMO-A021'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('admin-jenis-tab-semua')));
    await settle();
    // Buka filter kategori & pastikan dropdown berjalan tanpa duplikasi / error
    await tester.tap(find.byKey(const ValueKey('admin-filter-kategori-dropdown')));
    await settle();
    expect(find.text('Hardware'), findsWidgets);
    await tester.tapAt(const Offset(10, 10));
    await settle();
    // Buka filter Unit Kerja & uji pencarian unit
    await tester.tap(find.byKey(const ValueKey('admin-filter-unit-dropdown')));
    await settle();
    expect(find.byKey(const ValueKey('unit-filter-search-field')),
        findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('unit-filter-search-field')),
      'Farmasi',
    );
    await settle();
    expect(find.text('Farmasi'), findsWidgets);
    await tester.tap(find.text('Farmasi').last);
    await settle();
    expect(find.text('Reset Filter'), findsOneWidget);
    await tester.tap(find.text('Reset Filter').first);
    await settle();
    // Cari tiket permintaan langsung di daftar terpadu
    await tester.enterText(find.byType(TextFormField).first, 'tidak cocok');
    await settle();
    expect(find.text('Belum ada tiket baru yang menunggu penugasan'),
        findsOneWidget);
    await tester.tap(find.text('Reset Filter').first);
    await settle();
    await tester.enterText(find.byType(TextFormField).first, 'DEMO-A021');
    await settle();
    final detail = find.text('Detail & Histori').first;
    await tester.ensureVisible(detail);
    await settle();
    await tester.tap(detail);
    await settle();
    expect(find.text('Lampiran Pemohon'), findsOneWidget);
    expect(find.text('farmasi@example.com'), findsOneWidget);
    expect(find.textContaining('Teknisi:'), findsNothing);
    expect(find.text('Permintaan berhasil diajukan.'), findsOneWidget);
    expect(find.text('Lihat'), findsNWidgets(2));
    final picker = _SavePreview();
    FilePicker.platform = picker;
    final download = find.text('Unduh').first;
    await tester.ensureVisible(download);
    await settle();
    await tester.tap(download);
    await settle();
    expect(String.fromCharCodes(picker.saved!.take(5)), '%PDF-');
  });
  testWidgets('Admin preview loads demo tickets and blocks writes', (
    tester,
  ) async {
    await tester.pumpWidget(const preview.AdminPreview());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AdminDashboardPage)),
    );
    final state = container.read(adminDashboardControllerProvider);
    expect(
      state.tickets.map((t) => t.ticketNo),
      containsAll(['DEMO-K01', 'DEMO-A021']),
    );
    expect(container.read(authSessionProvider).token, isEmpty);
    final result = expectLater(
      container.read(apiClientProvider).postJson('admin/komplain', {}),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 422)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await result;
  });
}
