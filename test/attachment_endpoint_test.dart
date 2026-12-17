import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/core/ui/components/ticket_attachment.dart';

void main() {
  final base = Uri.parse('https://test.invalid/api/v1/');
  test('Attachment paths use a single files prefix', () {
    for (final input in [
      'permintaan/a b.pdf',
      '/permintaan/a%20b.pdf',
      'files/permintaan/a%20b.pdf',
      '/api/v1/files/permintaan/a%20b.pdf',
      'api/v1/files/permintaan/a%20b.pdf',
      'files/download?path=permintaan%2Fa%20b.pdf',
    ]) {
      expect(
        attachmentUri(base, input).toString(),
        'https://test.invalid/api/v1/files/permintaan/a%20b.pdf',
      );
    }
    const signed = 'https://storage.invalid/doc.pdf?sig=abc%2Fdef';
    expect(attachmentUri(base, signed).toString(), signed);
  });
  testWidgets(
    'View and download both GET the files API with the requested Accept header',
    (tester) async {
      final client = MobileApiClient(
        baseUrl: base.toString(),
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
                data: <int>[123, 125],
                headers: Headers.fromMap({
                  'content-type': ['application/json'],
                }),
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(client)],
          child: const MaterialApp(
            home: Scaffold(
              body: TicketAttachment(file: {'path': 'unit/surat.pdf'}),
            ),
          ),
        ),
      );
      for (final action in ['Lihat', 'Unduh']) {
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }
      expect(calls, hasLength(2));
      for (final call in calls) {
        expect(call.method, 'GET');
        expect(call.uri.path, '/api/v1/files/unit/surat.pdf');
        expect(
          call.headers['Accept'],
          'application/octet-stream, application/json',
        );
      }
    },
  );
}
