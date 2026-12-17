import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/network/api_client.dart';
import 'package:req_rsab/services/firestore_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regresi alur konfigurasi `api_aduan` (Firestore `mobile/mobile`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => ApiConfig.setRemoteBaseUrl(null));

  test('Sumber URL dibedakan walaupun semua alamat sama', () {
    final url = ApiConfig.baseUrl;
    expect(ApiConfig.baseUrlSource, 'FALLBACK');
    ApiConfig.setRemoteBaseUrl(url);
    expect(ApiConfig.baseUrlSource, 'CACHE');
    ApiConfig.setRemoteBaseUrl('http://', source: 'FIREBASE');
    expect(ApiConfig.baseUrlSource, 'CACHE');
    ApiConfig.setRemoteBaseUrl(url, source: 'FIREBASE_CACHE');
    expect(ApiConfig.baseUrlSource, 'FIREBASE_CACHE');
    ApiConfig.setRemoteBaseUrl(url, source: 'FIREBASE');
    expect(ApiConfig.baseUrlSource, 'FIREBASE');
  });

  test('Login memakai server RSAB saat cache kosong atau lokal', () {
    for (final url in [
      null,
      'http://10.0.2.2:8000/api/v1',
      'localhost:8000/api/v1',
    ]) {
      ApiConfig.setRemoteBaseUrl(url);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final client = container.read(apiClientProvider);
      expect(
        Uri.parse(client.dio.options.baseUrl).resolve('auth/login').toString(),
        'http://172.16.111.205:8002/api/v1/auth/login',
      );
    }
  });

  test('Firestore valid mengganti cache, URL rusak tidak menimpanya', () {
    ApiConfig.setRemoteBaseUrl('https://cached.example.com/api/v1');
    ApiConfig.setRemoteBaseUrl('http://');
    ApiConfig.setRemoteBaseUrl('http://10.0.2.2:8000/api/v1');
    expect(ApiConfig.baseUrl, 'https://cached.example.com/api/v1');
    ApiConfig.setRemoteBaseUrl('https://fresh.example.com/api/v1/');
    expect(ApiConfig.baseUrl, 'https://fresh.example.com/api/v1');
  });
  test('cache api_aduan bisa dibaca tanpa Firebase terinisialisasi', () async {
    SharedPreferences.setMockInitialValues({
      FirestoreService.apiAduanCacheKey: ' 172.16.111.242:8000/api/v1/ ',
    });

    // Tidak boleh menyentuh FirebaseFirestore.instance (Firebase belum init).
    final cached = await FirestoreService.readCachedApiAduan();
    ApiConfig.setRemoteBaseUrl(cached);

    expect(ApiConfig.remoteBaseUrl, 'http://172.16.111.242:8000/api/v1');
  });

  test('authSessionProvider tetap sehat walau base URL tidak valid', () {
    ApiConfig.setRemoteBaseUrl('http://');
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // build() harus murni: tidak membuat HTTP client, tidak melempar.
    expect(container.read(authSessionProvider).isAuthenticated, isFalse);
    expect(() => container.read(apiClientProvider), returnsNormally);
  });
}
