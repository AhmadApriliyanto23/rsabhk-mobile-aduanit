import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import 'firebase_env.dart';
import 'firebase_options_prod.dart';

/// Status hasil inisialisasi Firebase saat startup aplikasi.
class FirebaseBootstrapResult {
  const FirebaseBootstrapResult({
    required this.isReady,
    required this.env,
    this.projectId = '',
    this.skipReason,
  });

  final bool isReady;
  final AppFirebaseEnv env;
  final String projectId;
  final String? skipReason;
}

/// Bootstrap aman untuk Firebase Core, Firebase Auth (Custom Token), dan Cloud Firestore.
///
/// Jika kredensial belum diisi (placeholder) atau perangkat offline saat init,
/// aplikasi tetap berjalan normal memakai Laravel API + cache `SharedPreferences`.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static FirebaseBootstrapResult _lastResult = FirebaseBootstrapResult(
    isReady: false,
    env: AppFirebaseEnv.fromEnvironment(),
    skipReason: 'Belum diinisialisasi',
  );

  static FirebaseBootstrapResult get status => _lastResult;
  static bool get isReady => _lastResult.isReady;

  static FirebaseOptions optionsFor(AppFirebaseEnv env) {
    return env.isProduction
        ? FirebaseOptionsProd.currentPlatform
        : DefaultFirebaseOptions.currentPlatform;
  }

  static Future<FirebaseBootstrapResult> initialize({
    AppFirebaseEnv? envOverride,
    FirebaseOptions? optionsOverride,
  }) async {
    final env = envOverride ?? AppFirebaseEnv.fromEnvironment();
    final options = optionsOverride ?? optionsFor(env);

    if (isPlaceholderFirebaseOptions(options)) {
      _lastResult = FirebaseBootstrapResult(
        isReady: false,
        env: env,
        skipReason:
            'Konfigurasi Firebase (${env.label}) masih placeholder. Jalankan flutterfire configure.',
      );
      if (kDebugMode) {
        debugPrint('[Firebase] Dilewati: ${_lastResult.skipReason}');
      }
      return _lastResult;
    }

    try {
      final app = await _initializeOrReuseDefaultApp(options);
      final projectId = app.options.projectId;

      // Aktifkan offline persistence bawaan Cloud Firestore.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      _lastResult = FirebaseBootstrapResult(
        isReady: true,
        env: env,
        projectId: projectId,
      );
      if (kDebugMode) {
        debugPrint('[Firebase] Aktif (${env.label} • project=$projectId)');
      }
      return _lastResult;
    } catch (e) {
      _lastResult = FirebaseBootstrapResult(
        isReady: false,
        env: env,
        skipReason: 'Gagal inisialisasi Firebase: $e',
      );
      if (kDebugMode) {
        debugPrint('[Firebase] Fallback offline: $e');
      }
      return _lastResult;
    }
  }

  /// Inisialisasi app `[DEFAULT]`, atau pakai ulang yang sudah ada.
  ///
  /// Di Android, plugin `google-services` sudah membuat app `[DEFAULT]` di sisi
  /// native dari `google-services.json` sebelum Dart berjalan. Bila [options]
  /// Dart berbeda (apiKey/storageBucket) dari konfigurasi native itu,
  /// `firebase_core` melempar `duplicate-app`. Ini biasanya terjadi setelah
  /// `google-services.json` diganti tetapi APK belum di-build & di-install
  /// ulang (hot reload/restart tidak memperbarui konfigurasi native).
  ///
  /// Daripada mematikan Firebase, pakai app native yang sudah ada dan beri
  /// peringatan bila project-nya berbeda dari [options].
  static Future<FirebaseApp> _initializeOrReuseDefaultApp(
    FirebaseOptions options,
  ) async {
    if (Firebase.apps.isNotEmpty) return Firebase.app();
    try {
      return await Firebase.initializeApp(options: options);
    } on FirebaseException catch (e) {
      if (e.code != 'duplicate-app') rethrow;
      final existing = Firebase.app();
      if (kDebugMode) {
        debugPrint(
          '[Firebase] App [DEFAULT] sudah dibuat native dari '
          'google-services.json (project=${existing.options.projectId}); '
          'opsi Dart (project=${options.projectId}) diabaikan. Bila project '
          'berbeda, stop app lalu build & install ulang (bukan hot restart).',
        );
      }
      return existing;
    }
  }

  /// Login ke Firebase Auth menggunakan Custom Token dari server Laravel.
  /// Non-blocking: tidak pernah melempar exception ke UI login utama.
  static Future<bool> signInWithCustomTokenSafely(String? customToken) async {
    if (!isReady || customToken == null || customToken.trim().isEmpty) {
      return false;
    }
    try {
      await FirebaseAuth.instance.signInWithCustomToken(customToken.trim());
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Firebase] signInWithCustomToken gagal: $e');
      }
      return false;
    }
  }

  /// Sign out sesi Firebase Auth secara aman saat user logout dari aplikasi.
  static Future<void> signOutSafely() async {
    if (!isReady) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[Firebase] signOut gagal: $e');
      }
    }
  }

  @visibleForTesting
  static void resetForTesting() {
    _lastResult = const FirebaseBootstrapResult(
      isReady: false,
      env: AppFirebaseEnv.dev,
      skipReason: 'Reset untuk testing',
    );
  }
}
