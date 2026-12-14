import 'dart:convert';
import '../core/network/api_client.dart' show ApiConfig;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

/// Lapisan akses Cloud Firestore untuk aplikasi mobile.
///
/// Pola yang dipakai (sesuai panduan integrasi):
///  - Firebase diinisialisasi sekali di [main] lewat [Firebase.initializeApp].
///  - [initFirestore] mengambil data collection, menormalisasi tipe Firestore
///    yang tidak bisa di-JSON-kan, lalu menulisnya sebagai cache lokal
///    di SharedPreferences.
///  - [getCached] / [getCachedDocument] membaca cache tersebut tanpa perlu
///    kembali ke Firestore.
///  - [getApiAduan] mengambil dokumen `mobile/mobile`, field `api_aduan`,
///    dan menyimpannya sebagai cache untuk dipakai sebagai base URL API.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Nama key SharedPreferences yang dipakai untuk cache tiap collection/dokumen.
  static const String apiAduanCacheKey = 'api_aduan';

  /// Nama dokumen & collection sumber data `api_aduan`.
  static const String _mobileCollection = 'mobile';
  static const String _mobileDocument = 'mobile';

  // ------------------------------------------------------------------
  //  Ambil seluruh collection → normalisasi → simpan cache SharedPreferences
  // ------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> initFirestore(String collectionName) async {
    final snapshot =
        await _firestore.collection(collectionName).get();

    final data = snapshot.docs.map((doc) {
      return <String, dynamic>{
        'id': doc.id,
        ..._normalize(doc.data()),
      };
    }).toList();

    await _saveCache(collectionName, jsonEncode(data));

    return data;
  }

  // ------------------------------------------------------------------
  //  Ambil satu dokumen → normalisasi → simpan cache
  // ------------------------------------------------------------------

  Future<Map<String, dynamic>?> fetchDocument(
    String collectionName,
    String documentId, {
    String? cacheKey,
  }) async {
    final doc = await _firestore
        .collection(collectionName)
        .doc(documentId)
        .get();

    if (!doc.exists) {
      return null;
    }

    final normalized = _normalize(doc.data() ?? const <String, dynamic>{});
    await _saveCache(cacheKey ?? '${collectionName}__$documentId',
        jsonEncode(normalized));

    return normalized;
  }

  // ------------------------------------------------------------------
  //  Ambil field `api_aduan` dari dokumen mobile/mobile
  // ------------------------------------------------------------------

  /// Mengambil nilai field `api_aduan` dari dokumen `mobile/mobile`,
  /// menyimpannya ke SharedPreferences, dan mengembalikan nilainya.
  ///
  /// Nilai dianggap sebagai base URL backend Laravel (mis.
  /// `http://172.16.111.205:8002/api/v1`). Jika dokumen/field belum ada
  /// di Firestore, kembalikan `null` — pemanggil tetap bisa pakai
  /// [ApiConfig.baseUrl] default.
  Future<String?> getApiAduan() async => (await getApiAduanWithSource())?.url;

  Future<({String url, bool fromCache})?> getApiAduanWithSource() async {
    final doc = await _firestore.collection(_mobileCollection).doc(_mobileDocument).get();

    if (!doc.exists) {
      debugPrint('[Firestore] Dokumen "$_mobileCollection/$_mobileDocument" belum ada.');
      return null;
    }

    final raw = doc.data() ?? const <String, dynamic>{};
    final apiAduan = raw['api_aduan']?.toString().trim();
    if (apiAduan == null || apiAduan.isEmpty) {
      debugPrint('[Firestore] Field "api_aduan" kosong pada $_mobileCollection/$_mobileDocument.');
      return null;
    }

    final validUrl = ApiConfig.usableApiUrl(apiAduan);
    if (validUrl == null) {
      debugPrint('[Firestore] api_aduan tidak valid, cache dipertahankan.');
      return null;
    }
    try {
      await _saveCache(apiAduanCacheKey, validUrl);
    } catch (error) {
      debugPrint('Gagal menyimpan cache api_aduan: $error');
    }

    return (url: validUrl, fromCache: doc.metadata.isFromCache);
  }

  // ------------------------------------------------------------------
  //  Baca cache
  // ------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> getCached(String collectionName) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(collectionName);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];

    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => _denormalize(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on FormatException {
      return <Map<String, dynamic>>[];
    }
  }

  Future<Map<String, dynamic>?> getCachedDocument(
    String collectionName,
    String documentId, {
    String? cacheKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(cacheKey ?? '${collectionName}__$documentId');
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return _denormalize(Map<String, dynamic>.from(decoded));
    } on FormatException {
      return null;
    }
  }

  /// Baca cache `api_aduan` tanpa kembali ke Firestore.
  Future<String?> getCachedApiAduan() => readCachedApiAduan();

  /// Versi statis: tidak menyentuh [FirebaseFirestore.instance], jadi aman
  /// dipanggil walau Firebase belum/gagal diinisialisasi (mode offline).
  static Future<String?> readCachedApiAduan() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(apiAduanCacheKey)?.trim();
  }

  Future<void> clearCache(String collectionName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(collectionName);
  }

  // ------------------------------------------------------------------
  //  Helper
  // ------------------------------------------------------------------

  /// Ubah tipe Firestore yang tidak bisa di-JSON-kan (`Timestamp`,
  /// `GeoPoint`, `DocumentReference`) menjadi bentuk yang aman, termasuk
  /// jika tertanam di dalam Map/List.
  Map<String, dynamic> _normalize(Map<String, dynamic> data) {
    return data.map((key, value) => MapEntry(key, _normalizeValue(value)));
  }

  Object? _normalizeValue(Object? value) {
    if (value is Timestamp) return value.toDate().toIso8601String();
    if (value is GeoPoint) {
      return {'latitude': value.latitude, 'longitude': value.longitude};
    }
    if (value is DocumentReference) return value.path;
    if (value is Map) {
      return value.map(
        (k, v) => MapEntry(k.toString(), _normalizeValue(v)),
      );
    }
    if (value is List) return value.map(_normalizeValue).toList();
    return value;
  }

  Map<String, dynamic> _denormalize(Map<String, dynamic> data) => data;

  Future<void> _saveCache(String key, String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, json);
  }
}

/// Hook inisialisasi Firebase untuk dipanggil sekali di [main] sebelum [runApp].
///
/// Android memuat kredensial dari `android/app/google-services.json`
/// (disambungkan plugin `com.google.gms.google-services` di Gradle).
/// Platform lain (iOS/Web/Desktop) belum dikonfigurasi di proyek ini;
/// jika dipakai di sana, tambahkan `DefaultFirebaseOptions` lewat
/// `flutterfire configure`.
Future<void> initializeFirebase() async {
  await Firebase.initializeApp();
}
