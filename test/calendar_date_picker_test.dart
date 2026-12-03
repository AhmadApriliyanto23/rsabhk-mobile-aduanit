import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/features/admin/presentation/pages/rating_report_page.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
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
  testWidgets(
    'RatingReportPage uses automatic calendar month picker instead of manual YYYY-MM typing',
    (WidgetTester tester) async {
      final adapter = _StubAdapter((options) async {
        final bulan = options.queryParameters['bulan'] ?? '';
        return _ok({
          'data': {
            'bulan': bulan,
            'total_rated': 5,
            'average_rating': 4.8,
            'distribution': {'5': 4, '4': 1},
            'per_teknisi': [],
            'categories': {},
            'recent': [],
          },
        });
      });

      final client = MobileApiClient(
        baseUrl: 'http://test.local/api/v1',
        httpClientAdapter: adapter,
        tokenProvider: () => 'tok_admin',
        maxGetRetries: 0,
        enableDebugLogging: false,
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(client),
          apiServiceProvider.overrideWithValue(ApiService(apiClient: client)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const RatingReportPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final now = DateTime.now();
      final currentLabel = formatIndonesianMonthYear(now);
      expect(find.text(currentLabel), findsOneWidget);
      // Pastikan tidak ada lagi field ketik manual YYYY-MM
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Bulan (YYYY-MM)'), findsNothing);

      // Buka kalender bulan dan pilih Januari pada tahun berjalan
      await tester.tap(find.text(currentLabel));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Periode Laporan'), findsOneWidget);
      expect(find.text('Bulan Ini'), findsOneWidget);
      expect(find.text('Jan'), findsOneWidget);

      await tester.tap(find.text('Jan'));
      await tester.pumpAndSettle();

      expect(
        find.text(formatIndonesianMonthYear(DateTime(now.year, 1))),
        findsOneWidget,
      );
      expect(
        adapter.captured.last.queryParameters['bulan'],
        '${now.year}-01',
      );
    },
  );

  testWidgets(
    'DashboardReqPage uses calendarOnly date picker and 1-tap date presets in Indonesian format',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const DashboardReqPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Pilih Tanggal'), findsNWidgets(2));
      expect(find.text('mm/dd/yyyy'), findsNothing);
      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('7 Hari'), findsOneWidget);
      expect(find.text('Bulan Ini'), findsOneWidget);

      // Tap 1-tap preset "Hari Ini" -> otomatis mengisi Tanggal Awal & Akhir
      await tester.ensureVisible(find.text('Hari Ini'));
      await tester.tap(find.text('Hari Ini'));
      await tester.pump(const Duration(milliseconds: 300));

      final todayLabel = formatIndonesianDate(DateTime.now());
      expect(find.text(todayLabel), findsNWidgets(2));
      expect(find.text('Hapus Tanggal'), findsOneWidget);

      // Tap Tanggal Awal -> kalender visual tampil tanpa tombol ketik manual
      await tester.ensureVisible(find.text(todayLabel).first);
      await tester.tap(find.text(todayLabel).first);
      await tester.pumpAndSettle();

      expect(find.text('Pilih Tanggal Awal'), findsOneWidget);
      expect(find.text('Pilih'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      // Mode calendarOnly: tidak ada tombol switch ke input teks manual (ikon pensil)
      expect(find.byIcon(Icons.edit_outlined), findsNothing);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
    },
  );
}
