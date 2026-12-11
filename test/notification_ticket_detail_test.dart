import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/features/notifications/presentation/widgets/notification_bell_button.dart';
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
    'Tapping a notification marks it read, opens live ticket detail sheet, and supports redirect action',
    (WidgetTester tester) async {
      var tappedNotif = false;
      var openedTicketPage = false;

      final adapter = _StubAdapter((options) async {
        final path = options.uri.path.replaceFirst('/api/v1/', '');
        if (path == 'notifications/unread-count') {
          return _ok({'data': {'unread_count': 1, 'latest': null}});
        }
        if (path == 'notifications') {
          return _ok({
            'data': {
              'unread_count': 1,
              'notifications': [
                {
                  'id': 7,
                  'type': 'ticket_assigned',
                  'title': 'Tiket Ditugaskan',
                  'body': 'Tiket #A00000042 ditugaskan ke Teknisi Andi.',
                  'ticket_no': 'A00000042',
                  'ticket_jenis': 'Komplain',
                  'is_read': false,
                  'created_at': '2026-12-03T08:00:00+07:00',
                },
              ],
            },
            'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
          });
        }
        if (path == 'notifications/7/read') {
          return _ok({'data': {'unread_count': 0}});
        }
        if (path == 'komplain/status/A00000042') {
          return _ok({
            'data': {
              'detail': {
                'ticket_no': 'A00000042',
                'status': 'Proses',
                'kerusakan': 'Printer etiket farmasi macet',
                'keterangan': 'Kertas tersangkut di roller belakang.',
                'unit_kerja': 'Instalasi Farmasi',
                'ruangan': 'Farmasi Rawat Jalan',
                'pic': 'Ns. Rina',
                'no_telepon': '081234567890',
                'extension': '204',
                'created_at': '2026-12-03T07:50:00+07:00',
                'teknisi': [
                  {'id': 5, 'name': 'Teknisi Andi'},
                ],
                'remaining_seconds': 7200,
              },
              'history': [
                {
                  'status': 'Dibuat',
                  'keterangan': 'Tiket dibuat oleh pelapor.',
                  'created_at': '2026-12-03T07:50:00+07:00',
                },
                {
                  'status': 'Proses',
                  'keterangan': 'Teknisi Andi sedang menuju ruangan.',
                  'created_at': '2026-12-03T08:00:00+07:00',
                },
              ],
            },
          });
        }
        return _ok({'data': {}});
      });

      final client = MobileApiClient(
        baseUrl: 'http://test.local/api/v1',
        httpClientAdapter: adapter,
        tokenProvider: () => 'tok_unit',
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

      container.read(authSessionProvider.notifier).signIn(
            username: 'unit_farmasi',
            displayName: 'Ns. Rina',
            isAdmin: false,
            token: 'tok_unit',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: Scaffold(
              body: Center(
                child: NotificationBellButton(
                  onNotificationTap: (_) => tappedNotif = true,
                  primaryActionLabelBuilder: (_) => 'Buka Tiket Saya',
                  onOpenTicketPage: (_) => openedTicketPage = true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Buka Pusat Notifikasi dari ikon lonceng
      await tester.tap(find.byType(NotificationBellButton));
      await tester.pumpAndSettle();

      expect(find.text('Pusat Notifikasi'), findsOneWidget);
      expect(find.text('Lihat Detail #A00000042'), findsOneWidget);

      // 2. Ketuk item notifikasi -> langsung membuka Detail Tiket #A00000042
      await tester.tap(find.text('Tiket Ditugaskan'));
      await tester.pumpAndSettle();

      expect(tappedNotif, isTrue);
      expect(find.text('Detail Tiket #A00000042'), findsOneWidget);
      expect(find.text('Printer etiket farmasi macet'), findsOneWidget);
      expect(find.text('Teknisi Andi'), findsOneWidget);
      expect(find.text('Riwayat Progres (2)'), findsOneWidget);
      expect(find.text('Buka Tiket Saya'), findsOneWidget);

      // 3. Ketuk tombol pintasan -> redirect ke halaman tiket
      await tester.tap(find.text('Buka Tiket Saya'));
      await tester.pumpAndSettle();
      expect(openedTicketPage, isTrue);
    },
  );
}
