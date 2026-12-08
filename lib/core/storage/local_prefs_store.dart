import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Envelope cache terstruktur dengan versi skema dan timestamp TTL.
class CachedEntry {
  const CachedEntry({
    required this.schemaVersion,
    required this.cachedAt,
    required this.data,
    this.updatedAt,
  });

  final int schemaVersion;
  final DateTime cachedAt;
  final DateTime? updatedAt;
  final Map<String, dynamic> data;

  bool isExpired(Duration ttl, {DateTime? now}) {
    final reference = now ?? DateTime.now().toUtc();
    return reference.difference(cachedAt.toUtc()) > ttl;
  }
}

/// Kontrak penyimpanan lokal non-sensitif berbasis `SharedPreferences`.
///
/// Prinsip keamanan:
/// - **DILARANG** menyimpan Bearer token, password, atau PII sensitif di sini
///   (gunakan `SecureSessionStorage` / `FlutterSecureStorage`).
/// - Seluruh key menggunakan namespace `fs_v{schemaVersion}_global_` atau
///   `fs_v{schemaVersion}_user_` sehingga cache per-user dapat dibersihkan
///   sepenuhnya saat logout.
abstract class LocalPrefsStore {
  static const int currentSchemaVersion = 1;
  static const String globalPrefix = 'fs_v1_global_';
  static const String userPrefix = 'fs_v1_user_';

  CachedEntry? readJson(
    String key, {
    int expectedSchemaVersion = currentSchemaVersion,
  });

  Future<bool> writeJson(
    String key,
    Map<String, dynamic> data, {
    DateTime? updatedAt,
    int schemaVersion = currentSchemaVersion,
  });

  Future<bool> remove(String key);

  /// Hapus seluruh cache yang terikat pada user aktif saat logout.
  /// Preferensi global (mis. app_config) tetap dipertahankan.
  Future<int> clearUserScoped();
}

/// Implementasi produksi menggunakan `SharedPreferences`.
class SharedPrefsLocalStore implements LocalPrefsStore {
  SharedPrefsLocalStore(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? (() => DateTime.now().toUtc());

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  @override
  CachedEntry? readJson(
    String key, {
    int expectedSchemaVersion = LocalPrefsStore.currentSchemaVersion,
  }) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final schemaVersion = (decoded['schema_version'] as num?)?.toInt() ?? 0;
      if (schemaVersion != expectedSchemaVersion) {
        return null;
      }

      final cachedAt = DateTime.tryParse(decoded['cached_at']?.toString() ?? '');
      final rawData = decoded['data'];
      if (cachedAt == null || rawData is! Map) return null;

      final updatedAtRaw = decoded['updated_at']?.toString();
      return CachedEntry(
        schemaVersion: schemaVersion,
        cachedAt: cachedAt.toUtc(),
        updatedAt: updatedAtRaw != null ? DateTime.tryParse(updatedAtRaw)?.toUtc() : null,
        data: Map<String, dynamic>.from(rawData),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> writeJson(
    String key,
    Map<String, dynamic> data, {
    DateTime? updatedAt,
    int schemaVersion = LocalPrefsStore.currentSchemaVersion,
  }) {
    final envelope = <String, dynamic>{
      'schema_version': schemaVersion,
      'cached_at': _clock().toUtc().toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt.toUtc().toIso8601String(),
      'data': data,
    };
    return _prefs.setString(key, jsonEncode(envelope));
  }

  @override
  Future<bool> remove(String key) => _prefs.remove(key);

  @override
  Future<int> clearUserScoped() async {
    final userKeys = _prefs
        .getKeys()
        .where((k) => k.startsWith(LocalPrefsStore.userPrefix))
        .toList();
    for (final key in userKeys) {
      await _prefs.remove(key);
    }
    return userKeys.length;
  }
}

/// Implementasi in-memory ringan sebagai fallback aman di unit/widget test.
class InMemoryLocalPrefsStore implements LocalPrefsStore {
  InMemoryLocalPrefsStore({DateTime Function()? clock})
      : _clock = clock ?? (() => DateTime.now().toUtc());

  final Map<String, String> _store = <String, String>{};
  final DateTime Function() _clock;

  @override
  CachedEntry? readJson(
    String key, {
    int expectedSchemaVersion = LocalPrefsStore.currentSchemaVersion,
  }) {
    final raw = _store[key];
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final schemaVersion = (decoded['schema_version'] as num?)?.toInt() ?? 0;
      if (schemaVersion != expectedSchemaVersion) return null;
      final cachedAt = DateTime.tryParse(decoded['cached_at']?.toString() ?? '');
      final rawData = decoded['data'];
      if (cachedAt == null || rawData is! Map) return null;
      final updatedAtRaw = decoded['updated_at']?.toString();
      return CachedEntry(
        schemaVersion: schemaVersion,
        cachedAt: cachedAt.toUtc(),
        updatedAt: updatedAtRaw != null ? DateTime.tryParse(updatedAtRaw)?.toUtc() : null,
        data: Map<String, dynamic>.from(rawData),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> writeJson(
    String key,
    Map<String, dynamic> data, {
    DateTime? updatedAt,
    int schemaVersion = LocalPrefsStore.currentSchemaVersion,
  }) async {
    final envelope = <String, dynamic>{
      'schema_version': schemaVersion,
      'cached_at': _clock().toUtc().toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt.toUtc().toIso8601String(),
      'data': data,
    };
    _store[key] = jsonEncode(envelope);
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    return _store.remove(key) != null;
  }

  @override
  Future<int> clearUserScoped() async {
    final keys = _store.keys
        .where((k) => k.startsWith(LocalPrefsStore.userPrefix))
        .toList();
    for (final k in keys) {
      _store.remove(k);
    }
    return keys.length;
  }
}
