import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../features/admin/data/admin_monitoring_repository.dart';
import '../../features/admin/data/admin_repository.dart';
import '../../features/auth/data/auth_repository.dart';

/// State sesi autentikasi terpusat untuk Role Guard & UI.
class AuthSession {
  const AuthSession({
    required this.isAuthenticated,
    required this.isAdmin,
    required this.displayName,
    required this.username,
    this.email = '',
  });

  const AuthSession.unauthenticated()
      : isAuthenticated = false,
        isAdmin = false,
        displayName = '',
        username = '',
        email = '';

  final bool isAuthenticated;
  final bool isAdmin;
  final String displayName;
  final String username;
  final String email;
}

class AuthSessionNotifier extends Notifier<AuthSession> {
  @override
  AuthSession build() => const AuthSession.unauthenticated();

  void signIn({
    required String username,
    required String displayName,
    required bool isAdmin,
    String email = '',
  }) {
    state = AuthSession(
      isAuthenticated: true,
      isAdmin: isAdmin,
      displayName: displayName,
      username: username,
      email: email,
    );
  }

  void signOut() {
    state = const AuthSession.unauthenticated();
  }
}

final apiClientProvider = Provider<MobileApiClient>((ref) {
  return MobileApiClient();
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
