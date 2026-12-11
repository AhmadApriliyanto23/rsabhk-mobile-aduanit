import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.statusCode);

  final int statusCode;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({
        'success': statusCode == 200,
        'data': <String, dynamic>{},
        'message': 'ok',
      }),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Pastikan seluruh jalur jaringan memakai SATU sumber token (authSession)
/// lewat Riverpod, tanpa singleton global.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late _RecordingAdapter adapter;

  void setUpContainer(int statusCode) {
    container = ProviderContainer();
    adapter = _RecordingAdapter(statusCode);
    container.read(apiClientProvider).dio.httpClientAdapter = adapter;
  }

  tearDown(() => container.dispose());

  void signIn() {
    container
        .read(authSessionProvider.notifier)
        .signIn(
          username: 'budi',
          displayName: 'Budi',
          isAdmin: false,
          token: 'token-abc',
        );
  }

  test('repository memakai token dari authSessionProvider', () async {
    setUpContainer(200);
    signIn();

    await container.read(ticketRepositoryProvider).getOptions();

    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer token-abc',
    );
  });

  test('respons 401 otomatis mengeluarkan sesi', () async {
    setUpContainer(401);
    signIn();

    await expectLater(
      container.read(ticketRepositoryProvider).getOptions(),
      throwsA(anything),
    );

    expect(container.read(authSessionProvider).isAuthenticated, isFalse);
  });

  test('signOut langsung keluar & revoke memakai token lama', () async {
    setUpContainer(200);
    signIn();

    container.read(authSessionProvider.notifier).signOut();
    expect(container.read(authSessionProvider).isAuthenticated, isFalse);

    await pumpEventQueue();
    final logout = adapter.requests.single;
    expect(logout.path, 'logout');
    expect(logout.headers['Authorization'], 'Bearer token-abc');
  });
}
