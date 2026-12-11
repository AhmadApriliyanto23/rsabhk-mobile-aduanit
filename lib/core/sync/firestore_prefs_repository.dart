import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../firebase/firebase_bootstrap.dart';
import '../storage/local_prefs_store.dart';
import 'firestore_sync_models.dart';

/// Abstraksi sumber data Cloud Firestore agar mudah di-mock saat unit/widget test.
abstract class RemoteFirestoreSource {
  bool get isAvailable;

  Future<Map<String, dynamic>?> getDocument(String collection, String docId);

  Future<void> setDocument(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = true,
  });
}

/// Implementasi produksi Cloud Firestore dengan konversi `Timestamp` → ISO-8601
/// yang aman untuk serialisasi JSON ke `SharedPreferences`.
class CloudFirestoreSource implements RemoteFirestoreSource {
  CloudFirestoreSource({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  @override
  bool get isAvailable =>
      _firestoreOverride != null || FirebaseBootstrap.isReady;

  FirebaseFirestore get _db =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<Map<String, dynamic>?> getDocument(
    String collection,
    String docId,
  ) async {
    if (!isAvailable) return null;
    try {
      final snap = await _db.collection(collection).doc(docId).get();
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;
      return _normalizeForJson(data);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Firestore] Gagal baca $collection/$docId: $e');
      }
      return null;
    }
  }

  @override
  Future<void> setDocument(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = true,
  }) async {
    if (!isAvailable) return;
    try {
      await _db
          .collection(collection)
          .doc(docId)
          .set(data, SetOptions(merge: merge));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Firestore] Gagal tulis $collection/$docId: $e');
      }
    }
  }

  static Map<String, dynamic> _normalizeForJson(Map<String, dynamic> input) {
    final result = <String, dynamic>{};
    for (final entry in input.entries) {
      result[entry.key] = _normalizeValue(entry.value);
    }
    return result;
  }

  static dynamic _normalizeValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toUtc().toIso8601String();
    }
    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }
    if (value is Map) {
      return value.map(
        (k, v) => MapEntry(k.toString(), _normalizeValue(v)),
      );
    }
    if (value is List) {
      return value.map(_normalizeValue).toList();
    }
    return value;
  }
}

/// Repository Stale-While-Revalidate antara Cloud Firestore dan `SharedPreferences`.
///
/// - **Read cepat (0ms):** selalu baca dari `SharedPreferences` lebih dulu.
/// - **Revalidate:** sinkronisasi ke Cloud Firestore bila TTL kedaluwarsa / dipaksa.
/// - **Write-through:** tulis ke `SharedPreferences` dulu agar UI instan, lalu push ke Firestore.
/// - **Logout hygiene:** `clearUserCache()` menghapus seluruh cache ber-prefix user.
class FirestorePrefsRepository {
  FirestorePrefsRepository({
    required LocalPrefsStore localStore,
    required RemoteFirestoreSource remoteSource,
    this.appConfigTtl = const Duration(hours: 1),
    this.liveMetaTtl = const Duration(minutes: 5),
    DateTime Function()? clock,
  })  : _local = localStore,
        _remote = remoteSource,
        _clock = clock ?? (() => DateTime.now().toUtc());

  static const String keyAppConfig = '${LocalPrefsStore.globalPrefix}app_config';
  static const String keyLiveMeta = '${LocalPrefsStore.globalPrefix}live_meta';
  static const String keyUserPrefs = '${LocalPrefsStore.userPrefix}preferences';

  static const String colAppConfig = 'app_config';
  static const String docAppConfigMobile = 'mobile';
  static const String colLiveMeta = 'live_meta';
  static const String docLiveMetaSummary = 'helpdesk_summary';
  static const String colUserPrefs = 'user_preferences';

  final LocalPrefsStore _local;
  final RemoteFirestoreSource _remote;
  final Duration appConfigTtl;
  final Duration liveMetaTtl;
  final DateTime Function() _clock;

  // ---------------------------------------------------------------------------
  // 1. Global App Config (`app_config/mobile`)
  // ---------------------------------------------------------------------------

  MobileAppConfig readCachedAppConfig() {
    final entry = _local.readJson(keyAppConfig);
    if (entry == null) return const MobileAppConfig();
    return MobileAppConfig.fromJson(entry.data);
  }

  Future<MobileAppConfig> syncAppConfig({bool force = false}) async {
    final cached = _local.readJson(keyAppConfig);
    if (!force && cached != null && !cached.isExpired(appConfigTtl, now: _clock())) {
      return MobileAppConfig.fromJson(cached.data);
    }

    if (!_remote.isAvailable) {
      return cached != null
          ? MobileAppConfig.fromJson(cached.data)
          : const MobileAppConfig();
    }

    final remoteData = await _remote.getDocument(colAppConfig, docAppConfigMobile);
    if (remoteData == null) {
      return cached != null
          ? MobileAppConfig.fromJson(cached.data)
          : const MobileAppConfig();
    }

    final config = MobileAppConfig.fromJson(remoteData);
    await _local.writeJson(
      keyAppConfig,
      config.toJson(),
      updatedAt: config.updatedAt,
    );
    return config;
  }

  // ---------------------------------------------------------------------------
  // 2. Per-User Preferences (`user_preferences/{userId}`)
  // ---------------------------------------------------------------------------

  UserPreferencesData readCachedUserPreferences() {
    final entry = _local.readJson(keyUserPrefs);
    if (entry == null) return const UserPreferencesData();
    return UserPreferencesData.fromJson(entry.data);
  }

  Future<UserPreferencesData> syncUserPreferences(String userId) async {
    final cachedEntry = _local.readJson(keyUserPrefs);
    final cachedPrefs = cachedEntry != null
        ? UserPreferencesData.fromJson(cachedEntry.data)
        : const UserPreferencesData();

    if (!_remote.isAvailable || userId.trim().isEmpty) {
      return cachedPrefs;
    }

    final remoteData = await _remote.getDocument(colUserPrefs, userId.trim());
    if (remoteData == null) {
      return cachedPrefs;
    }

    final remotePrefs = UserPreferencesData.fromJson(remoteData);
    final localUpdated = cachedPrefs.updatedAt;
    final remoteUpdated = remotePrefs.updatedAt;

    // Last-write-wins: hanya timpa cache lokal jika remote lebih baru atau lokal kosong.
    final shouldUseRemote = cachedEntry == null ||
        localUpdated == null ||
        (remoteUpdated != null && !remoteUpdated.isBefore(localUpdated));

    if (shouldUseRemote) {
      await _local.writeJson(
        keyUserPrefs,
        remotePrefs.toJson(),
        updatedAt: remotePrefs.updatedAt,
      );
      return remotePrefs;
    }

    return cachedPrefs;
  }

  /// Write-through: simpan ke `SharedPreferences` secara instan lalu sinkronkan
  /// ke Cloud Firestore jika Firebase aktif dan `userId` valid.
  Future<UserPreferencesData> saveUserPreferences({
    required UserPreferencesData prefs,
    String? userId,
  }) async {
    final stamped = prefs.copyWith(updatedAt: _clock().toUtc());
    await _local.writeJson(
      keyUserPrefs,
      stamped.toJson(),
      updatedAt: stamped.updatedAt,
    );

    if (_remote.isAvailable && userId != null && userId.trim().isNotEmpty) {
      await _remote.setDocument(colUserPrefs, userId.trim(), stamped.toJson());
    }
    return stamped;
  }

  // ---------------------------------------------------------------------------
  // 3. Live Meta Snapshot (`live_meta/helpdesk_summary`)
  // ---------------------------------------------------------------------------

  LiveHelpdeskMeta readCachedLiveMeta() {
    final entry = _local.readJson(keyLiveMeta);
    if (entry == null) return const LiveHelpdeskMeta();
    return LiveHelpdeskMeta.fromJson(entry.data);
  }

  Future<LiveHelpdeskMeta> syncLiveMeta({bool force = false}) async {
    final cached = _local.readJson(keyLiveMeta);
    if (!force && cached != null && !cached.isExpired(liveMetaTtl, now: _clock())) {
      return LiveHelpdeskMeta.fromJson(cached.data);
    }

    if (!_remote.isAvailable) {
      return cached != null
          ? LiveHelpdeskMeta.fromJson(cached.data)
          : const LiveHelpdeskMeta();
    }

    final remoteData = await _remote.getDocument(colLiveMeta, docLiveMetaSummary);
    if (remoteData == null) {
      return cached != null
          ? LiveHelpdeskMeta.fromJson(cached.data)
          : const LiveHelpdeskMeta();
    }

    final meta = LiveHelpdeskMeta.fromJson(remoteData);
    await _local.writeJson(
      keyLiveMeta,
      meta.toJson(),
      updatedAt: meta.updatedAt,
    );
    return meta;
  }

  /// Hapus seluruh cache per-user saat logout.
  Future<int> clearUserCache() => _local.clearUserScoped();
}
