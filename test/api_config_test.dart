import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/core/network/api_client.dart';

void main() {
  group('ApiConfig.normalizeBaseUrl', () {
    test('menerima URL lengkap & membuang trailing slash', () {
      expect(
        ApiConfig.normalizeBaseUrl(' https://api.example.com/api/v1/ '),
        'https://api.example.com/api/v1',
      );
    });

    test('menambahkan http:// bila skema tidak ditulis', () {
      expect(
        ApiConfig.normalizeBaseUrl('172.16.111.242:8000/api/v1'),
        'http://172.16.111.242:8000/api/v1',
      );
      expect(
        ApiConfig.normalizeBaseUrl('localhost:8000/api/v1'),
        'http://localhost:8000/api/v1',
      );
    });

    test('menolak nilai kosong / tanpa host / skema non-http', () {
      expect(ApiConfig.normalizeBaseUrl(null), isNull);
      expect(ApiConfig.normalizeBaseUrl('   '), isNull);
      expect(ApiConfig.normalizeBaseUrl('http://'), isNull);
      expect(ApiConfig.normalizeBaseUrl('ftp://host/api'), isNull);
    });

    test('nilai tidak valid tidak membuat MobileApiClient crash', () {
      ApiConfig.setRemoteBaseUrl('http://');
      expect(ApiConfig.remoteBaseUrl, isNull);
      expect(() => MobileApiClient(enableDebugLogging: false), returnsNormally);
    });
  });
}
