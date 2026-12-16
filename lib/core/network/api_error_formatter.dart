import 'package:dio/dio.dart';

import 'api_client.dart';

/// Mengubah exception teknis (`ApiException`, `DioException`, `FormatException`)
/// menjadi pesan bahasa Indonesia yang jelas & ramah pengguna.
String formatUserFriendlyError(
  Object error, {
  String fallback = 'Terjadi kendala saat memproses permintaan. Silakan coba lagi.',
}) {
  if (error is ApiException) {
    if (error.isCancelled) return 'Permintaan dibatalkan.';
    if (error.isTimeout) {
      return 'Koneksi ke server terlalu lama. Periksa jaringan RSAB dan coba lagi.';
    }
    if (error.isConnectionError) {
      return 'Tidak dapat terhubung ke server. Pastikan Anda berada di jaringan internal RSAB.';
    }
    final cleaned = error.message
        .replaceFirst(RegExp(r'^ApiException\(\d+\):\s*'), '')
        .trim();
    if (error.statusCode == 401) {
      return cleaned.isNotEmpty
          ? cleaned
          : 'Sesi login Anda telah berakhir. Silakan masuk kembali.';
    }
    if (error.statusCode == 403) {
      return cleaned.isNotEmpty
          ? cleaned
          : 'Anda tidak memiliki izin untuk mengakses fitur ini.';
    }
    if (error.statusCode == 404) {
      return cleaned.isNotEmpty
          ? cleaned
          : 'Data atau layanan tidak ditemukan di server.';
    }
    if (error.statusCode >= 500) {
      return 'Server sedang mengalami gangguan sementara. Silakan coba beberapa saat lagi.';
    }
    if (cleaned.isNotEmpty) return cleaned;
    return fallback;
  }

  if (error is DioException) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'Koneksi ke server terlalu lama. Silakan coba lagi.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.';
    }
    return fallback;
  }

  if (error is FormatException) {
    return 'Format respons dari server tidak dikenali. Silakan muat ulang.';
  }

  final raw = error.toString().trim();
  if (raw.isEmpty || raw.startsWith('Instance of ')) return fallback;
  return raw
      .replaceFirst(RegExp(r'^Exception:\s*'), '')
      .replaceFirst(RegExp(r'^ApiException\(\d+\):\s*'), '')
      .trim();
}
