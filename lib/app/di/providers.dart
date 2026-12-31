import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_storage.dart';
import '../../core/firebase/firebase_bootstrap.dart';
import '../../core/sync/app_sync_providers.dart';
import '../../core/utils/display_name_formatter.dart';
import '../../features/notifications/data/push_notification_service.dart';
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
    this.rememberMe = false,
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
        expiresAt = null,
        rememberMe = false;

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
  final bool rememberMe;

  bool get isTechnician => isTeknisi == 1;

  /// Role Admin murni (bukan teknisi lapangan): hanya mengatur penugasan awal.
  bool get isAdminOnly => isAdmin && !isTechnician;

  bool get needsProfileSetup =>
      isAuthenticated &&
      !isAdmin &&
      !isTechnician &&
      token.isNotEmpty &&
      (profile == null || !profile!.isCompleteForAutofill);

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
    bool? rememberMe,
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
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

final secureSessionStorageProvider = Provider<SecureSessionStorage>((ref) {
  return SecureSessionStorage();
});

class AuthSessionNotifier extends Notifier<AuthSession> {
  /// PENTING: build() harus murni & tidak boleh melempar. Provider ini dibaca
  /// redirect GoRouter; bila build() gagal (mis. karena membuat HTTP client
  /// dengan base URL tidak valid), setiap navigasi berakhir dengan
  /// "ProviderException ... exception during redirect".
  ///
  /// Token & penanganan 401 sudah terhubung lewat [apiClientProvider], yang
  /// membaca token langsung dari state ini (satu sumber kebenaran).
  @override
  AuthSession build() => const AuthSession.unauthenticated();

  /// Pulihkan sesi tersimpan dari Android Keystore / iOS Keychain saat startup.
  Future<bool> restoreSession() async {
    final stored = await ref.read(secureSessionStorageProvider).read();
    if (stored == null) return false;

    // Token kosong/kedaluwarsa tidak boleh dipulihkan sebagai sesi valid.
    if (stored.token.isEmpty) {
      await ref.read(secureSessionStorageProvider).clear();
      return false;
    }
    if (stored.expiresAt != null &&
        !stored.expiresAt!.isAfter(DateTime.now())) {
      await ref.read(secureSessionStorageProvider).clear();
      return false;
    }

    state = AuthSession(
      isAuthenticated: true,
      isAdmin: stored.isAdmin,
      displayName: cleanDisplayName(stored.displayName),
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
      rememberMe: true,
    );
    unawaited(refreshSessionFromServer());
    return true;
  }

  /// Sinkronkan role & profil aktif dari `GET /auth/me` di latar belakang.
  /// Error jaringan diabaikan agar sesi lokal tetap berjalan; 401 ditangani oleh
  /// interceptor `onUnauthorized`.
  Future<void> refreshSessionFromServer() async {
    if (!state.isAuthenticated || state.token.isEmpty) return;
    try {
      final me = await ref.read(authRepositoryProvider).getMe();
      if (!state.isAuthenticated) return;
      state = state.copyWith(
        userId: me.id > 0 ? me.id : state.userId,
        displayName:
            me.name.isNotEmpty ? cleanDisplayName(me.name) : state.displayName,
        username: me.username.isNotEmpty ? me.username : state.username,
        email: me.email.isNotEmpty ? me.email : state.email,
        roleId: me.roleId,
        isTeknisi: me.isTeknisi,
        isAdmin: me.isAdmin,
        isOnDuty: me.isOnDuty,
        profile: me.profile ?? state.profile,
      );
      _persistSession(state);
    } catch (_) {
      // Abaikan error sementara saat startup/offline
    }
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
    String? firebaseCustomToken,
  }) {
    state = AuthSession(
      isAuthenticated: true,
      isAdmin: isAdmin,
      displayName: cleanDisplayName(displayName),
      username: username,
      userId: userId,
      roleId: roleId,
      isTeknisi: isTeknisi,
      isOnDuty: isOnDuty,
      profile: profile,
      email: email,
      token: token,
      expiresAt: expiresAt,
      rememberMe: rememberMe,
    );

    _persistSession(state);
    _syncFirebaseSession(
      userId: userId,
      firebaseCustomToken: firebaseCustomToken,
    );
    unawaited(
      PushNotificationService.instance.syncSession(
        userId: userId,
        isAdmin: isAdmin,
        isTechnician: isTeknisi == 1,
        repository: ref.read(apiServiceProvider).notifications,
      ),
    );
  }

  void _syncFirebaseSession({
    required int userId,
    String? firebaseCustomToken,
  }) {
    if (!FirebaseBootstrap.isReady) return;
    FirebaseBootstrap.signInWithCustomTokenSafely(firebaseCustomToken)
        .then((signedIn) {
      if (!signedIn) return;
      ref.read(mobileAppConfigProvider.notifier).sync().catchError((_) {});
      if (userId > 0) {
        ref
            .read(userPreferencesProvider.notifier)
            .syncForUser(userId.toString())
            .catchError((_) {});
      }
    }).catchError((_) {});
  }

  /// Simpan ulang data sesi agar profil/status on-duty tidak hilang setelah
  /// restart. Hanya akun dengan "Ingat Saya" yang disimpan permanen.
  void _persistSession(AuthSession session) {
    final storage = ref.read(secureSessionStorageProvider);
    if (!session.rememberMe || session.token.isEmpty) {
      storage.clear();
      return;
    }
    storage.save(
      StoredSession(
        userId: session.userId,
        token: session.token,
        username: session.username,
        displayName: session.displayName,
        isAdmin: session.isAdmin,
        roleId: session.roleId,
        isTeknisi: session.isTeknisi,
        isOnDuty: session.isOnDuty,
        email: session.email,
        profileJson: session.profile?.toJson(),
        expiresAt: session.expiresAt,
      ),
    );
  }

  void updateProfile(UserProfile profile) {
    final cleanedName = cleanDisplayName(profile.name);
    state = state.copyWith(
      profile: profile,
      displayName: cleanedName.isNotEmpty ? cleanedName : state.displayName,
      isOnDuty: profile.isOnDuty,
    );
    _persistSession(state);
  }

  void setOnDuty(bool isOnDuty) {
    state = state.copyWith(isOnDuty: isOnDuty);
    _persistSession(state);
  }

  void signOut({bool revokeRemote = true}) {
    final token = state.token;
    // Hapus sebelum state berubah agar ganti akun tidak memulihkan role lama.
    // sengaja fire-and-forget: platform channel tidak bisa di-await di widget test.
    ref.read(secureSessionStorageProvider).clear();
    FirebaseBootstrap.signOutSafely().catchError((_) {});
    ref.read(firestorePrefsRepositoryProvider).clearUserCache().catchError((_) => 0);
    ref.read(userPreferencesProvider.notifier).resetInMemory();
    ref.read(ticketRepositoryProvider).clearLocalTicketCache().catchError((_) {});
    unawaited(PushNotificationService.instance.clearSession());
    state = const AuthSession.unauthenticated();
    if (revokeRemote && token.isNotEmpty) {
      // Fire-and-forget lewat authRepositoryProvider agar satu sumber DI Riverpod.
      unawaited(ref.read(authRepositoryProvider).logout(token: token));
    }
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

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepository(ref.watch(apiClientProvider));
});

final technicianRepositoryProvider = Provider<TechnicianRepository>((ref) {
  return TechnicianRepository(ref.watch(apiClientProvider));
});

final qrRepositoryProvider = Provider<QrRepository>((ref) {
  return QrRepository(ref.watch(apiClientProvider));
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});

final adminMonitoringRepositoryProvider = Provider<AdminMonitoringRepository>(
  (ref) {
    return AdminMonitoringRepository(ref.watch(apiClientProvider));
  },
);

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(apiClientProvider));
});

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthSession>(
  AuthSessionNotifier.new,
);
