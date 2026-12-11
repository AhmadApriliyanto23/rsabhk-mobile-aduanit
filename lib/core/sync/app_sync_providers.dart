import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/local_prefs_store.dart';
import 'firestore_prefs_repository.dart';
import 'firestore_sync_models.dart';

/// Di-override di `main.dart` setelah `SharedPreferences.getInstance()`.
/// Jika tidak di-override (mis. pada widget test), otomatis jatuh ke
/// `InMemoryLocalPrefsStore` sehingga test tetap cepat dan deterministik.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final localPrefsStoreProvider = Provider<LocalPrefsStore>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  if (prefs != null) {
    return SharedPrefsLocalStore(prefs);
  }
  return InMemoryLocalPrefsStore();
});

final remoteFirestoreSourceProvider = Provider<RemoteFirestoreSource>((ref) {
  return CloudFirestoreSource();
});

final firestorePrefsRepositoryProvider =
    Provider<FirestorePrefsRepository>((ref) {
  return FirestorePrefsRepository(
    localStore: ref.watch(localPrefsStoreProvider),
    remoteSource: ref.watch(remoteFirestoreSourceProvider),
  );
});

class MobileAppConfigNotifier extends Notifier<MobileAppConfig> {
  @override
  MobileAppConfig build() {
    return ref.read(firestorePrefsRepositoryProvider).readCachedAppConfig();
  }

  Future<void> sync({bool force = false}) async {
    state = await ref
        .read(firestorePrefsRepositoryProvider)
        .syncAppConfig(force: force);
  }
}

final mobileAppConfigProvider =
    NotifierProvider<MobileAppConfigNotifier, MobileAppConfig>(
  MobileAppConfigNotifier.new,
);

class UserPreferencesNotifier extends Notifier<UserPreferencesData> {
  @override
  UserPreferencesData build() {
    return ref
        .read(firestorePrefsRepositoryProvider)
        .readCachedUserPreferences();
  }

  Future<void> syncForUser(String userId) async {
    state = await ref
        .read(firestorePrefsRepositoryProvider)
        .syncUserPreferences(userId);
  }

  Future<void> updatePreferences(
    UserPreferencesData next, {
    String? userId,
  }) async {
    state = await ref.read(firestorePrefsRepositoryProvider).saveUserPreferences(
          prefs: next,
          userId: userId,
        );
  }

  Future<void> setThemeMode(ThemeMode mode, {String? userId}) {
    final modeName = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    return updatePreferences(
      state.copyWith(themeModeName: modeName),
      userId: userId,
    );
  }

  void resetInMemory() {
    state = const UserPreferencesData();
  }
}

final userPreferencesProvider =
    NotifierProvider<UserPreferencesNotifier, UserPreferencesData>(
  UserPreferencesNotifier.new,
);

final appThemeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(userPreferencesProvider).themeMode;
});
