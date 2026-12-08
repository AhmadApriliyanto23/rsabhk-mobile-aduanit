import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:req_rsab/core/firebase/firebase_bootstrap.dart';
import 'package:req_rsab/core/firebase/firebase_env.dart';
import 'package:req_rsab/core/firebase/firebase_options_dev.dart';
import 'package:req_rsab/core/firebase/firebase_options_prod.dart';
import 'package:req_rsab/core/storage/local_prefs_store.dart';
import 'package:req_rsab/core/sync/app_sync_providers.dart';
import 'package:req_rsab/core/sync/firestore_prefs_repository.dart';
import 'package:req_rsab/core/sync/firestore_sync_models.dart';

class _FakeRemoteFirestoreSource implements RemoteFirestoreSource {
  _FakeRemoteFirestoreSource({this.available = true});

  bool available;
  int getCallCount = 0;
  int setCallCount = 0;
  final Map<String, Map<String, dynamic>> docs = {};

  @override
  bool get isAvailable => available;

  @override
  Future<Map<String, dynamic>?> getDocument(
    String collection,
    String docId,
  ) async {
    getCallCount++;
    final key = '$collection/$docId';
    final data = docs[key];
    return data == null ? null : Map<String, dynamic>.from(data);
  }

  @override
  Future<void> setDocument(
    String collection,
    String docId,
    Map<String, dynamic> data, {
    bool merge = true,
  }) async {
    setCallCount++;
    final key = '$collection/$docId';
    if (merge && docs.containsKey(key)) {
      docs[key] = {...docs[key]!, ...data};
    } else {
      docs[key] = Map<String, dynamic>.from(data);
    }
  }
}

void main() {
  group('FirebaseBootstrap & Env Config', () {
    test('dev android options are configured and placeholder options skip gracefully', () async {
      FirebaseBootstrap.resetForTesting();

      // Android Dev sudah terhubung ke project rsabhk-mobile-dev
      expect(isPlaceholderFirebaseOptions(FirebaseOptionsDev.android), isFalse);
      expect(FirebaseOptionsDev.android.projectId, 'rsabhk-mobile-dev');

      // Platform yang belum diisi & Prod masih placeholder -> skip aman tanpa throw
      final devPlaceholderResult = await FirebaseBootstrap.initialize(
        envOverride: AppFirebaseEnv.dev,
        optionsOverride: FirebaseOptionsDev.web,
      );
      expect(devPlaceholderResult.isReady, isFalse);
      expect(devPlaceholderResult.env, AppFirebaseEnv.dev);
      expect(devPlaceholderResult.skipReason, contains('placeholder'));

      expect(isPlaceholderFirebaseOptions(FirebaseOptionsProd.android), isTrue);
      final prodResult = await FirebaseBootstrap.initialize(
        envOverride: AppFirebaseEnv.prod,
      );
      expect(prodResult.isReady, isFalse);
      expect(prodResult.env, AppFirebaseEnv.prod);
      expect(prodResult.skipReason, contains('placeholder'));
    });
  });

  group('SharedPrefsLocalStore', () {
    test('enforces schema version, TTL, and user-scoped logout cleanup', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var now = DateTime.utc(2026, 12, 8, 10, 0, 0);
      final store = SharedPrefsLocalStore(prefs, clock: () => now);

      await store.writeJson(
        FirestorePrefsRepository.keyAppConfig,
        {'min_app_version': '1.2.0'},
      );
      await store.writeJson(
        FirestorePrefsRepository.keyUserPrefs,
        {'theme_mode': 'dark'},
      );

      final globalEntry = store.readJson(FirestorePrefsRepository.keyAppConfig);
      expect(globalEntry, isNotNull);
      expect(globalEntry!.data['min_app_version'], '1.2.0');
      expect(
        globalEntry.isExpired(const Duration(hours: 1), now: now.add(const Duration(minutes: 30))),
        isFalse,
      );
      expect(
        globalEntry.isExpired(const Duration(hours: 1), now: now.add(const Duration(hours: 2))),
        isTrue,
      );

      // Mismatched schema version returns null safely
      expect(
        store.readJson(
          FirestorePrefsRepository.keyAppConfig,
          expectedSchemaVersion: 99,
        ),
        isNull,
      );

      // Logout cleanup removes user-scoped keys but keeps global keys
      final removed = await store.clearUserScoped();
      expect(removed, 1);
      expect(store.readJson(FirestorePrefsRepository.keyUserPrefs), isNull);
      expect(store.readJson(FirestorePrefsRepository.keyAppConfig), isNotNull);
    });
  });

  group('FirestorePrefsRepository Stale-While-Revalidate & Write-Through', () {
    test('syncs app_config from Firestore into SharedPreferences and respects TTL', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var now = DateTime.utc(2026, 12, 8, 10, 0, 0);

      final local = SharedPrefsLocalStore(prefs, clock: () => now);
      final remote = _FakeRemoteFirestoreSource();
      remote.docs['app_config/mobile'] = {
        'maintenance_mode': false,
        'min_app_version': '2.0.0',
        'announcement_text': 'Pemeliharaan server pukul 23:00 WIB',
        'feature_flags': {'qr_room_v2': true},
        'updated_at': '2026-12-08T09:50:00Z',
      };

      final repo = FirestorePrefsRepository(
        localStore: local,
        remoteSource: remote,
        appConfigTtl: const Duration(hours: 1),
        clock: () => now,
      );

      // First sync fetches from Firestore and caches in SharedPreferences
      final cfg1 = await repo.syncAppConfig();
      expect(remote.getCallCount, 1);
      expect(cfg1.minAppVersion, '2.0.0');
      expect(cfg1.isFeatureEnabled('qr_room_v2'), isTrue);

      // Instant read from SharedPreferences without hitting network
      final cached = repo.readCachedAppConfig();
      expect(cached.announcementText, contains('23:00 WIB'));

      // Within TTL -> no additional Firestore read
      now = now.add(const Duration(minutes: 20));
      await repo.syncAppConfig();
      expect(remote.getCallCount, 1);

      // After TTL -> revalidates from Firestore
      now = now.add(const Duration(hours: 2));
      remote.docs['app_config/mobile']!['min_app_version'] = '2.1.0';
      final cfg2 = await repo.syncAppConfig();
      expect(remote.getCallCount, 2);
      expect(cfg2.minAppVersion, '2.1.0');
    });

    test('write-through saves user_preferences to SharedPreferences & Firestore and syncs via Riverpod', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final remote = _FakeRemoteFirestoreSource();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          remoteFirestoreSourceProvider.overrideWithValue(remote),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(appThemeModeProvider), ThemeMode.system);

      await container
          .read(userPreferencesProvider.notifier)
          .setThemeMode(ThemeMode.dark, userId: '42');

      expect(container.read(appThemeModeProvider), ThemeMode.dark);
      expect(remote.setCallCount, 1);
      expect(remote.docs['user_preferences/42']?['theme_mode'], 'dark');

      // Persisted in SharedPreferences
      final persisted =
          container.read(firestorePrefsRepositoryProvider).readCachedUserPreferences();
      expect(persisted.themeMode, ThemeMode.dark);

      // Logout clears user-scoped cache & resets state
      await container.read(firestorePrefsRepositoryProvider).clearUserCache();
      container.read(userPreferencesProvider.notifier).resetInMemory();
      expect(container.read(appThemeModeProvider), ThemeMode.system);
      expect(
        container.read(firestorePrefsRepositoryProvider).readCachedUserPreferences().themeMode,
        ThemeMode.system,
      );
    });
  });
}
