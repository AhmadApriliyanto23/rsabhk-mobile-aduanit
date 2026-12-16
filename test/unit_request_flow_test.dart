import 'package:flutter/material.dart';
import 'package:req_rsab/features/home/presentation/widgets/public_aplikasi_sheet.dart';
import 'package:req_rsab/features/status/presentation/pages/unit_request_detail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/features/tiket_saya/presentation/pages/my_tickets_page.dart';
import 'package:req_rsab/services/api_service.dart';

class _UnitApi extends ApiService {
  @override
  Future<List<Map<String, dynamic>>> getPublicAplikasi({
    String? search,
  }) async => [
    {
      'nama_aplikasi': 'Demo Unit',
      'url': 'https://example.invalid',
      'file_juknis_url': 'files/demo.pdf',
    },
  ];
  @override
  Future<MyTicketsResult> getMyTickets({
    String? statusId,
    int page = 1,
  }) async => MyTicketsResult(
    summary: const {},
    meta: {'current_page': page, 'last_page': 2},
    tickets: [
      if (page == 1)
        {
          'jenis': 'Komplain',
          'ticket_no': 'K001',
          'status_id': 1,
          'status': 'Dibuat',
        }
      else
        {
          'jenis': 'Permintaan',
          'ticket_no': 'A021',
          'status_form': 2,
          'status': 'Proses',
          'permintaan': 'Stok obat',
        },
    ],
  );
  @override
  Future<TicketDetail> getPermintaanStatus(String ticketNo) async {
    if (ticketNo == 'ERROR') throw const ApiException(404, 'Tidak tersedia');
    expect(ticketNo, 'A021');
    return const TicketDetail(
      detail: {
        'status': 'Proses',
        'permintaan': 'Stok obat',
        'eta_form': '2026-12-20',
        'remaining_seconds': 3700,
        'file_dukung_urls': [
          {'url': 'files/download?path=in.pdf', 'name': 'Surat.pdf'},
        ],
      },
      history: [
        {
          'status_name': 'Proses',
          'keterangan': 'Sudah diperiksa',
          'file_urls': [
            {'url': 'files/download?path=out.pdf', 'name': 'Hasil.pdf'},
          ],
        },
      ],
    );
  }
}

void main() {
  testWidgets(
    'Unit catalog retains copy actions and offers document controls',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showPublicAplikasiCatalogSheet(context, api: _UnitApi()),
                  child: const Text('Katalog'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Katalog'));
      await tester.pumpAndSettle();
      for (final label in [
        'Buka Aplikasi',
        'Salin URL',
        'Salin Juknis',
        'Lihat',
        'Unduh',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    },
  );
  testWidgets('Missing request data shows a recoverable error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showUnitRequest(context, _UnitApi(), {'ticket_no': 'ERROR'}),
              child: const Text('Detail'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Detail belum berhasil'), findsOneWidget);
  });
  Future<void> render(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiServiceProvider.overrideWithValue(_UnitApi())],
        child: MaterialApp(home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  void checkDetail() {
    for (final label in [
      'Surat.pdf',
      'Hasil.pdf',
      'Sudah diperiksa',
      '2026-12-20',
      '1 jam 1 menit',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Lihat'), findsNWidgets(2));
    expect(find.text('Unduh'), findsNWidgets(2));
    expect(find.text('Ubah Status'), findsNothing);
    expect(find.text('Kirim email'), findsNothing);
  }

  testWidgets(
    'Unit can load requests on the next page and open their attachments',
    (tester) async {
      await render(tester, const MyTicketsPage());
      await tap(tester, find.text('Permintaan').first);
      expect(find.text('#K001'), findsNothing);
      await tap(tester, find.textContaining('Muat Lebih Banyak'));
      await tap(tester, find.text('#A021'));
      checkDetail();
    },
  );
  testWidgets(
    'Cek Status shows the same request details without staff actions',
    (tester) async {
      await render(tester, const CekStatusPage());
      await tester.enterText(find.byType(EditableText).first, 'A021');
      await tap(tester, find.text('Submit'));
      checkDetail();
    },
  );
}
