import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_storage.dart';
import '../../services/api_service.dart';

/// State sesi autentikasi terpusat untuk Role Guard, Bearer Token, & UI.
class AuthSession {
  const AuthSession({
    required this.isAuthenticated,
    required this.isAdmin,
    required this.displayName,
    required this.username,
    this.email = '',
    this.token = '',
    this.expiresAt,
  });

  const AuthSession.unauthenticated()
      : isAuthenticated = false,
        isAdmin = false,
        displayName = '',
        username = '',
        email = '',
        token = '',
        expiresAt = null;

  final bool isAuthenticated;
  final bool isAdmin;
  final String displayName;
  final String username;
  final String email;
  final String token;
  final DateTime? expiresAt;
}

final secureSessionStorageProvider = Provider<SecureSessionStorage>((ref) {
  return SecureSessionStorage();
});

class AuthSessionNotifier extends Notifier<AuthSession> {
  @override
  AuthSession build() {
    ApiService.instance.onUnauthorized = () {
      if (state.isAuthenticated) {
        signOut(revokeRemote: false);
      }
    };
    return const AuthSession.unauthenticated();
  }

  /// Pulihkan sesi tersimpan dari Android Keystore / iOS Keychain saat startup.
  Future<bool> restoreSession() async {
    final stored = await ref.read(secureSessionStorageProvider).read();
    if (stored == null) return false;

    ApiService.instance.setAuthToken(stored.token);
    state = AuthSession(
      isAuthenticated: true,
      isAdmin: stored.isAdmin,
      displayName: stored.displayName,
      username: stored.username,
      email: stored.email,
      token: stored.token,
      expiresAt: stored.expiresAt,
    );
    return true;
  }

  void signIn({
    required String username,
    required String displayName,
    required bool isAdmin,
    String email = '',
    String token = '',
    DateTime? expiresAt,
    bool rememberMe = false,
  }) {
    ApiService.instance.setAuthToken(token);
    state = AuthSession(
      isAuthenticated: true,
      isAdmin: isAdmin,
      displayName: displayName,
      username: username,
      email: email,
      token: token,
      expiresAt: expiresAt,
    );

    final storage = ref.read(secureSessionStorageProvider);
    if (rememberMe && token.isNotEmpty) {
      storage.save(
        StoredSession(
          token: token,
          username: username,
          displayName: displayName,
          isAdmin: isAdmin,
          email: email,
          expiresAt: expiresAt,
        ),
      );
    } else {
      storage.clear();
    }
  }

  void signOut({bool revokeRemote = true}) {
    if (revokeRemote && state.token.isNotEmpty) {
      ApiService.instance.logout();
    } else {
      ApiService.instance.setAuthToken(null);
    }
    ref.read(secureSessionStorageProvider).clear();
    state = const AuthSession.unauthenticated();
  }
}

final apiClientProvider = Provider<MobileApiClient>((ref) {
  return MobileApiClient(
    tokenProvider: () => ref.read(authSessionProvider).token,
    onUnauthorized: () {
      final session = ref.read(authSessionProvider);
      if (session.isAuthenticated) {
        ref.read(authSessionProvider.notifier).signOut(revokeRemote: false);
      }
    },
  );
});

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(apiClient: ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});

final adminMonitoringRepositoryProvider = Provider<AdminMonitoringRepository>(
  (ref) {
    return AdminMonitoringRepository(ref.watch(apiClientProvider));
  },
);

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSession>(
  AuthSessionNotifier.new,
);
