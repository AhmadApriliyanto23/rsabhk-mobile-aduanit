import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:http/http.dart' as http;

/// Konfigurasi Base URL & timeout terpusat untuk komunikasi ke backend Laravel.
class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Base URL harus diakhiri dengan /api/v1 (tanpa trailing slash).
  /// Default lokal otomatis:
  /// - Android Emulator  : http://10.0.2.2:8000/api/v1
  /// - Web/iOS/Desktop   : http://127.0.0.1:8000/api/v1
  /// Override untuk perangkat fisik / server staging:
  ///   flutter run --dart-define=API_BASE_URL=http://172.16.111.242:8000/api/v1
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  /// Timeout per request.
  static const Duration timeout = Duration(seconds: 15);
}

/// Exception standar untuk seluruh kegagalan request API.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, {this.errors});

  final int statusCode;
  final String message;
  final Object? errors; // Map<String, List<String>> untuk error validasi 422

  @override
  String toString() => 'ApiException($statusCode): $message';

  /// Ambil pesan validasi per field, cocok untuk tampil di Form.
  Map<String, List<String>> get fieldErrors {
    if (errors is Map) {
      return (errors as Map).map(
        (k, v) => MapEntry(
          k.toString(),
          (v as List).map((e) => e.toString()).toList(),
        ),
      );
    }
    return {};
  }
}

/// HTTP Client terpusat (injectable untuk memudahkan mocking pada unit test).
class MobileApiClient {
  MobileApiClient({
    String? baseUrl,
    http.Client? client,
  })  : _baseUri = Uri.parse(
          '${(baseUrl ?? ApiConfig.baseUrl).replaceFirst(RegExp(r'/$'), '')}/',
        ),
        _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  Uri endpoint(String path, {Map<String, String>? query}) =>
      _baseUri.resolve(path).replace(queryParameters: query);

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    final response = await _client
        .get(
          endpoint(path, query: query),
          headers: const {'Accept': 'application/json'},
        )
        .timeout(ApiConfig.timeout);
    return decode(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final response = await _client
        .post(
          endpoint(path),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(ApiConfig.timeout);
    return decode(response);
  }

  Map<String, dynamic> decode(http.Response response) {
    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        response.statusCode,
        'Respons server bukan JSON. Periksa koneksi atau URL.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        response.statusCode,
        'Format respons server tidak valid.',
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw ApiException(
        response.statusCode,
        decoded['message']?.toString() ?? 'Request gagal.',
        errors: decoded['errors'],
      );
    }

    return decoded;
  }
}
