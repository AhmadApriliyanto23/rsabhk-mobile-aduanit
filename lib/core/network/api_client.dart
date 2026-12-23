import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'
    show
        TargetPlatform,
        VoidCallback,
        debugPrint,
        defaultTargetPlatform,
        kDebugMode,
        kIsWeb,
        kReleaseMode;

/// Konfigurasi Base URL & timeout terpusat untuk komunikasi ke backend Laravel.
class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Opt-in eksplisit untuk build release di jaringan LAN internal non-HTTPS:
  ///   flutter build apk --release --dart-define=API_BASE_URL=http://172.16.x.x/api/v1 --dart-define=ALLOW_INSECURE_HTTP=true
  ///
  /// Catatan: di sisi Dart flag ini hanya memengaruhi peringatan
  /// [validateBaseUrl]. Izin HTTP yang sebenarnya ditegakkan Android lewat
  /// `android/app/src/main/res/xml/network_security_config.xml`, yang hanya
  /// mengizinkan host LAN `api_aduan` (172.16.111.205) di build release.
  static const bool _allowInsecureHttp = bool.fromEnvironment(
    'ALLOW_INSECURE_HTTP',
    defaultValue: false,
  );

  /// Base URL dari Firestore (`mobile/mobile` -> field `api_aduan`).
  /// Di-set sekali saat aplikasi start, lihat [setRemoteBaseUrl].
  static String? _remoteBaseUrl;

  /// Dipanggil saat startup dengan nilai `api_aduan` dari Firestore.
  /// Nilai yang tidak valid (mis. tanpa host) diabaikan agar aplikasi tetap
  /// memakai fallback, bukan crash saat [Dio] memvalidasi `baseUrl`.
  static void setRemoteBaseUrl(String? url) {
    final normalized = normalizeBaseUrl(url);
    if (normalized == null && (url?.trim().isNotEmpty ?? false)) {
      debugPrint('[ApiConfig] Base URL tidak valid, diabaikan: "$url"');
    }
    _remoteBaseUrl = normalized;
  }

  /// Normalisasi & validasi base URL.
  /// - Trim spasi & trailing slash.
  /// - Tambahkan `http://` bila skema tidak ditulis (mis. `172.16.111.242:8000/api/v1`).
  /// - Kembalikan `null` bila hasilnya tetap tidak punya host / skema http(s).
  static String? normalizeBaseUrl(String? url) {
    var value = url?.trim() ?? '';
    if (value.isEmpty) return null;

    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(value)) {
      value = 'http://$value';
    }
    value = value.replaceFirst(RegExp(r'/+$'), '');

    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return value;
  }

  static String? get remoteBaseUrl => _remoteBaseUrl;

  /// Base URL harus diakhiri dengan /api/v1 (tanpa trailing slash).
  ///
  /// Prioritas:
  /// 1. `--dart-define=API_BASE_URL=...` (override manual)
  /// 2. `api_aduan` dari Firestore (`mobile/mobile`)
  /// 3. Default lokal:
  ///    - Android Emulator : http://10.0.2.2:8000/api/v1
  ///    - Web/iOS/Desktop  : http://127.0.0.1:8000/api/v1
  static String get baseUrl {
    final envBaseUrl = normalizeBaseUrl(_envBaseUrl);
    if (envBaseUrl != null) return envBaseUrl;
    if (_remoteBaseUrl != null) return _remoteBaseUrl!;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  /// Validasi URL backend untuk build release. Mengembalikan null jika aman,
  /// atau pesan error yang jelas jika konfigurasi release tidak valid.
  static String? validateBaseUrl(
    String url, {
    bool isRelease = kReleaseMode,
    bool allowInsecureHttp = _allowInsecureHttp,
  }) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (trimmed.isEmpty || uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'API_BASE_URL tidak valid: "$url".';
    }
    if (!isRelease) return null;

    final host = uri.host.toLowerCase();
    const forbiddenReleaseHosts = {'10.0.2.2', '127.0.0.1', 'localhost', '::1'};
    if (forbiddenReleaseHosts.contains(host)) {
      return 'Build release tidak boleh memakai host lokal ($host). '
          'Set --dart-define=API_BASE_URL=https://<domain-rsab>/api/v1 saat build.';
    }
    if (uri.scheme.toLowerCase() != 'https' && !allowInsecureHttp) {
      return 'Build release wajib memakai HTTPS (diterima: $trimmed). '
          'Gunakan HTTPS atau tambahkan --dart-define=ALLOW_INSECURE_HTTP=true khusus LAN internal.';
    }
    return null;
  }

  /// Melempar [StateError] bila build release dijalankan dengan API_BASE_URL yang tidak aman.
  ///
  /// Hanya untuk pengecekan eksplisit (mis. skrip build/test). JANGAN dipanggil
  /// dari constructor client atau provider: lihat catatan di [MobileApiClient].
  static void assertValidReleaseConfig() {
    final err = validateBaseUrl(baseUrl);
    if (err != null) {
      throw StateError(err);
    }
  }

  /// Granular timeout untuk kondisi jaringan internal rumah sakit.
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration sendTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Alias kompatibilitas untuk timeout standar.
  static const Duration timeout = receiveTimeout;

  /// Maksimal percobaan ulang otomatis khusus request GET idempotent.
  static const int maxGetRetries = 2;
}

/// Exception standar untuk seluruh kegagalan request API.
class ApiException implements Exception {
  const ApiException(
    this.statusCode,
    this.message, {
    this.errors,
    this.isTimeout = false,
    this.isConnectionError = false,
    this.isCancelled = false,
  });

  final int statusCode;
  final String message;
  final Object? errors; // Map<String, List<String>> untuk error validasi 422
  final bool isTimeout;
  final bool isConnectionError;
  final bool isCancelled;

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

/// HTTP Client terpusat berbasis [Dio] dengan interceptor enterprise:
/// 1. Auth Bearer Token injection & 401 callback hook (siap untuk Sanctum/JWT)
/// 2. Safe retry khusus request GET idempotent (tidak pernah retry POST)
/// 3. Redacted debug logger (hanya aktif di [kDebugMode])
class MobileApiClient {
  MobileApiClient({
    String? baseUrl,
    Dio? dio,
    HttpClientAdapter? httpClientAdapter,
    String? Function()? tokenProvider,
    VoidCallback? onUnauthorized,
    int maxGetRetries = ApiConfig.maxGetRetries,
    bool enableDebugLogging = kDebugMode,
  }) : _baseUri = Uri.parse(
          '${(baseUrl ?? ApiConfig.baseUrl).replaceFirst(RegExp(r'/$'), '')}/',
        ) {
    // Jangan pernah melempar dari constructor: client ini dibuat di dalam
    // provider Riverpod, dan exception di sini membuat provider masuk error
    // state -> "ProviderException ... exception during redirect" di GoRouter.
    // Base URL release ditentukan `api_aduan` Firestore; konfigurasi yang
    // mencurigakan cukup dilaporkan, request akan gagal dengan ApiException.
    if (kReleaseMode && baseUrl == null) {
      final issue = ApiConfig.validateBaseUrl(ApiConfig.baseUrl);
      if (issue != null) debugPrint('[ApiConfig] Peringatan: $issue');
    }
    _dio = dio ??
        Dio(
          BaseOptions(
            baseUrl: _baseUri.toString(),
            connectTimeout: ApiConfig.connectTimeout,
            sendTimeout: ApiConfig.sendTimeout,
            receiveTimeout: ApiConfig.receiveTimeout,
            headers: const {'Accept': 'application/json'},
            responseType: ResponseType.json,
          ),
        );

    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }

    if (tokenProvider != null || onUnauthorized != null) {
      _dio.interceptors.add(
        _AuthInterceptor(
          tokenProvider: tokenProvider,
          onUnauthorized: onUnauthorized,
        ),
      );
    }

    if (maxGetRetries > 0) {
      _dio.interceptors.add(
        _IdempotentRetryInterceptor(
          dio: _dio,
          maxRetries: maxGetRetries,
        ),
      );
    }

    if (enableDebugLogging) {
      _dio.interceptors.add(_RedactedDebugLogInterceptor());
    }
  }

  final Uri _baseUri;
  late final Dio _dio;

  /// Akses instance [Dio] untuk kebutuhan enterprise lanjutan (mis. SSL pinning).
  Dio get dio => _dio;

  Uri endpoint(String path, {Map<String, String>? query}) =>
      _baseUri.resolve(path).replace(queryParameters: query);

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: query,
        cancelToken: cancelToken,
      );
      return decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> payload, {
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: headers,
        ),
        cancelToken: cancelToken,
      );
      return decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> payload, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        path,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
        cancelToken: cancelToken,
      );
      return decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> patchJson(
    String path, [
    Map<String, dynamic>? payload,
    CancelToken? cancelToken,
  ]) async {
    try {
      final response = await _dio.patch<dynamic>(
        path,
        data: payload ?? const <String, dynamic>{},
        options: Options(contentType: Headers.jsonContentType),
        cancelToken: cancelToken,
      );
      return decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Object? data,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.delete<dynamic>(
        path,
        data: data,
        cancelToken: cancelToken,
      );
      return decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, dynamic> fields,
    required List<MapEntry<String, MultipartFile>> files,
    ProgressCallback? onSendProgress,
    CancelToken? cancelToken,
  }) async {
    final formData = FormData.fromMap(fields);
    formData.files.addAll(files);

    try {
      final response = await _dio.post<dynamic>(
        path,
        data: formData,
        options: Options(contentType: Headers.multipartFormDataContentType),
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
      );
      return decodeResponse(response);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Map<String, dynamic> decodeResponse(Response<dynamic> response) {
    final statusCode = response.statusCode ?? 0;
    final decoded = _parseBody(response.data, statusCode);

    // Mendukung kontrak Laravel API v1 (`success`/`message`) sekaligus
    // format respons legacy Web (`status`/`msg`).
    final isHttpSuccess = statusCode >= 200 && statusCode < 300;
    final isApiSuccess = decoded['success'] == true || decoded['status'] == true;
    if (!isHttpSuccess || !isApiSuccess) {
      throw ApiException(
        statusCode,
        decoded['message']?.toString() ??
            decoded['msg']?.toString() ??
            'Request gagal.',
        errors: decoded['errors'],
      );
    }

    return decoded;
  }

  Map<String, dynamic> _parseBody(dynamic rawData, int statusCode) {
    Object? decoded = rawData;

    if (rawData is String) {
      if (rawData.trim().isEmpty) {
        throw ApiException(
          statusCode,
          'Respons server kosong. Periksa koneksi atau URL.',
        );
      }
      try {
        decoded = jsonDecode(rawData);
      } on FormatException {
        throw ApiException(
          statusCode,
          'Respons server bukan JSON. Periksa koneksi atau URL.',
        );
      }
    }

    if (decoded is! Map) {
      throw ApiException(
        statusCode,
        'Format respons server tidak valid.',
      );
    }

    return Map<String, dynamic>.from(decoded);
  }

  ApiException mapDioException(DioException e) => _mapDioException(e);

  ApiException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          408,
          'Koneksi ke server melebihi batas waktu. Silakan coba lagi.',
          isTimeout: true,
        );
      case DioExceptionType.cancel:
        return const ApiException(
          0,
          'Permintaan dibatalkan.',
          isCancelled: true,
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
        return const ApiException(
          0,
          'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
          isConnectionError: true,
        );
      case DioExceptionType.badResponse:
        final response = e.response;
        final statusCode = response?.statusCode ?? 0;
        if (response != null && response.data != null) {
          try {
            final parsed = _parseBody(response.data, statusCode);
            final serverMsg = (parsed['message'] ?? parsed['msg'])
                ?.toString()
                .trim();
            return ApiException(
              statusCode,
              (serverMsg != null && serverMsg.isNotEmpty)
                  ? serverMsg
                  : 'Request gagal ($statusCode).',
              errors: parsed['errors'],
            );
          } on ApiException catch (parseError) {
            return parseError;
          }
        }
        return ApiException(statusCode, 'Request gagal ($statusCode).');
      case DioExceptionType.unknown:
        return ApiException(
          0,
          e.message?.isNotEmpty == true
              ? 'Gangguan jaringan: ${e.message}'
              : 'Terjadi gangguan koneksi jaringan.',
          isConnectionError: true,
        );
    }
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor({
    this.tokenProvider,
    this.onUnauthorized,
  });

  final String? Function()? tokenProvider;
  final VoidCallback? onUnauthorized;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Header Authorization eksplisit (mis. saat logout) tidak ditimpa.
    if (options.headers.containsKey('Authorization')) {
      handler.next(options);
      return;
    }
    final token = tokenProvider?.call()?.trim();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}

/// Retry otomatis HANYA untuk request GET idempotent pada gangguan jaringan
/// sementara (timeout / connectionError). Request POST/PUT/DELETE tidak pernah
/// di-retry untuk mencegah duplikasi tiket komplain atau permintaan.
class _IdempotentRetryInterceptor extends Interceptor {
  _IdempotentRetryInterceptor({
    required this.dio,
    required this.maxRetries,
  });

  final Dio dio;
  final int maxRetries;

  static const _retryAttemptKey = '__retry_attempt';

  bool _shouldRetry(DioException err) {
    if (err.requestOptions.method.toUpperCase() != 'GET') return false;
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra[_retryAttemptKey] as int?) ?? 0;
    if (!_shouldRetry(err) || attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    final nextAttempt = attempt + 1;
    await Future<void>.delayed(Duration(milliseconds: 250 * nextAttempt));

    final options = err.requestOptions;
    options.extra[_retryAttemptKey] = nextAttempt;

    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}

/// Logger ringan khusus mode debug yang tidak membocorkan header/field sensitif.
class _RedactedDebugLogInterceptor extends Interceptor {
  static const _startTimeKey = '__req_start_ms';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startTimeKey] = DateTime.now().millisecondsSinceEpoch;
    debugPrint('[API] --> ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final elapsed = _elapsedMs(response.requestOptions);
    debugPrint(
      '[API] <-- ${response.statusCode} ${response.requestOptions.method} '
      '${response.requestOptions.uri} (${elapsed}ms)',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final elapsed = _elapsedMs(err.requestOptions);
    debugPrint(
      '[API] <-- ERR(${err.response?.statusCode ?? err.type.name}) '
      '${err.requestOptions.method} ${err.requestOptions.uri} (${elapsed}ms)',
    );
    handler.next(err);
  }

  int _elapsedMs(RequestOptions options) {
    final start = options.extra[_startTimeKey] as int?;
    if (start == null) return 0;
    return DateTime.now().millisecondsSinceEpoch - start;
  }
}