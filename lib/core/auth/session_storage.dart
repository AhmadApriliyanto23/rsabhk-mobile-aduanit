import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Data sesi terenkripsi yang disimpan aman di Android Keystore / iOS Keychain.
class StoredSession {
  const StoredSession({
    this.userId = 0,
    required this.token,
    required this.username,
    required this.displayName,
    required this.isAdmin,
    this.roleId = 0,
    this.isTeknisi = 0,
    this.isOnDuty = false,
    this.email = '',
    this.profileJson,
    this.expiresAt,
  });

  final int userId;
  final String token;
  final String username;
  final String displayName;
  final bool isAdmin;
  final int roleId;
  final int isTeknisi;
  final bool isOnDuty;
  final String email;
  final Map<String, dynamic>? profileJson;
  final DateTime? expiresAt;

  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'token': token,
        'username': username,
        'displayName': displayName,
        'isAdmin': isAdmin,
        'roleId': roleId,
        'isTeknisi': isTeknisi,
        'isOnDuty': isOnDuty,
        'email': email,
        if (profileJson != null) 'profile': profileJson,
        'expiresAt': expiresAt?.toIso8601String(),
      };

  static StoredSession? fromJson(Map<String, dynamic> map) {
    final token = map['token']?.toString().trim() ?? '';
    final username = map['username']?.toString().trim() ?? '';
    if (username.isEmpty) return null;
    final expRaw = map['expiresAt']?.toString();
    final rawProfile = map['profile'];
    return StoredSession(
      userId: (map['userId'] as num?)?.toInt() ?? 0,
      token: token,
      username: username,
      displayName: map['displayName']?.toString() ?? username,
      isAdmin: map['isAdmin'] == true,
      roleId: (map['roleId'] as num?)?.toInt() ?? 0,
      isTeknisi: (map['isTeknisi'] as num?)?.toInt() ?? 0,
      isOnDuty: map['isOnDuty'] == true,
      email: map['email']?.toString() ?? '',
      profileJson: rawProfile is Map
          ? Map<String, dynamic>.from(rawProfile)
          : null,
      expiresAt: expRaw != null ? DateTime.tryParse(expRaw) : null,
    );
  }
}

/// Penyimpanan sesi & Bearer token terenkripsi (Android Keystore / iOS Keychain).
/// Aman dipanggil di lingkungan unit/widget test tanpa platform channel.
class SecureSessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  static const _sessionKey = 'rsab_mobile_auth_session_v1';

  final FlutterSecureStorage _storage;

  Future<void> save(StoredSession session) async {
    try {
      await _storage.write(
        key: _sessionKey,
        value: jsonEncode(session.toJson()),
      );
    } on MissingPluginException {
      // Abaikan di lingkungan flutter_test
    } on PlatformException {
      // Abaikan kegagalan platform keystore non-fatal
    }
  }

  Future<StoredSession?> read() async {
    try {
      final raw = await _storage.read(key: _sessionKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final session = StoredSession.fromJson(decoded);
      if (session == null || session.isExpired) {
        await clear();
        return null;
      }
      return session;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on FormatException {
      await clear();
      return null;
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _sessionKey);
    } on MissingPluginException {
      // Abaikan di lingkungan flutter_test
    } on PlatformException {
      // Abaikan kegagalan platform keystore non-fatal
    }
  }
}
