import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_storage.dart';
import '../../services/api_service.dart';

/// State sesi autentikasi terpusat untuk Role Guard, Bearer Token, Profil, & UI.
class AuthSession {
  const AuthSession({
    required this.isAuthenticated,
    required this.isAdmin,
    required this.displayName,
    required this.username,
    this.userId = 0,
    this.roleId = 0,
    this.isTeknisi = 0,
    this.isOnDuty = false,
    this.profile,
    this.email = '',
    this.token = '',
    this.expiresAt,
  });

  const AuthSession.unauthenticated()
      : isAuthenticated = false,
        isAdmin = false,
        displayName = '',
        username = '',
        userId = 0,
        roleId = 0,
        isTeknisi = 0,
        isOnDuty = false,
        profile = null,
        email = '',
        token = '',
        expiresAt = null;

  final bool isAuthenticated;
  final bool isAdmin;
  final String displayName;
  final String username;
  final int userId;
  final int roleId;
  final int isTeknisi;
  final bool isOnDuty;
  final UserProfile? profile;
  final String email;
  final String token;
  final DateTime? expiresAt;

  bool get isTechnician => isTeknisi == 1;

  bool get needsProfileSetup =>
      isAuthenticated &&
      !isAdmin &&
      token.isNotEmpty &&
      (profile == null || !profile!.profileCompleted);

  AuthSession copyWith({
    bool? isAuthenticated,
    bool? isAdmin,
    String? displayName,
    String? username,
    int? userId,
    int? roleId,
    int? isTeknisi,
    bool? isOnDuty,
    UserProfile? profile,
    String? email,
    String? token,
    DateTime? expiresAt,
  }) {
    return AuthSession(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isAdmin: isAdmin ?? this.isAdmin,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      userId: userId ?? this.userId,
      roleId: roleId ?? this.roleId,
      isTeknisi: isTeknisi ?? this.isTeknisi,
      isOnDuty: isOnDuty ?? this.isOnDuty,
      profile: profile ?? this.profile,
      email: email ?? this.email,
      token: token ?? this.token,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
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
      userId: stored.userId,
      roleId: stored.roleId,
      isTeknisi: stored.isTeknisi,
      isOnDuty: stored.isOnDuty,
      profile: stored.profileJson != null
          ? UserProfile.fromJson(stored.profileJson!)
          : null,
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
    int userId = 0,
    int roleId = 0,
    int isTeknisi = 0,
    bool isOnDuty = false,
    UserProfile? profile,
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
      userId: userId,
      roleId: roleId,
      isTeknisi: isTeknisi,
      isOnDuty: isOnDuty,
      profile: profile,
      email: email,
      token: token,
      expiresAt: expiresAt,
    );

    final storage = ref.read(secureSessionStorageProvider);
    if (rememberMe && token.isNotEmpty) {
      storage.save(
        StoredSession(
          userId: userId,
          token: token,
          username: username,
          displayName: displayName,
          isAdmin: isAdmin,
          roleId: roleId,
          isTeknisi: isTeknisi,
          isOnDuty: isOnDuty,
          email: email,
          profileJson: profile?.toJson(),
          expiresAt: expiresAt,
        ),
      );
    } else {
      storage.clear();
    }
  }

  void updateProfile(UserProfile profile) {
    state = state.copyWith(
      profile: profile,
      displayName: profile.name.isNotEmpty ? profile.name : state.displayName,
      isOnDuty: profile.isOnDuty,
    );
  }

  void setOnDuty(bool isOnDuty) {
    state = state.copyWith(isOnDuty: isOnDuty);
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
