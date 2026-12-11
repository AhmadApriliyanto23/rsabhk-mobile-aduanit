import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_storage.dart';
import '../../core/network/api_client.dart';
import '../../features/admin/data/admin_monitoring_repository.dart';
import '../../features/admin/data/admin_repository.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/ticket/data/ticket_repository.dart';

/// State sesi autentikasi terpusat untuk Role Guard, Bearer Token, & UI.
///
/// Ini adalah SATU-SATUNYA sumber token. [MobileApiClient] membaca token dari
/// sini lewat [apiClientProvider], jadi tidak ada state token kedua.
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

// ---------------------------------------------------------------------------
//  Infrastruktur
// ---------------------------------------------------------------------------

final secureSessionStorageProvider = Provider<SecureSessionStorage>((ref) {
  return SecureSessionStorage();
});

/// HTTP client tunggal aplikasi. Override di test untuk memasang
/// `httpClientAdapter` palsu tanpa menyentuh kode halaman.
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

// ---------------------------------------------------------------------------
//  Repository per domain
// ---------------------------------------------------------------------------

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(apiClientProvider));
});

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepository(ref.watch(apiClientProvider));
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(apiClientProvider));
});

final adminMonitoringRepositoryProvider = Provider<AdminMonitoringRepository>((
  ref,
) {
  return AdminMonitoringRepository(ref.watch(apiClientProvider));
});

// ---------------------------------------------------------------------------
//  Sesi
// ---------------------------------------------------------------------------

class AuthSessionNotifier extends Notifier<AuthSession> {
  /// PENTING: build() harus murni & tidak boleh melempar. Provider ini dibaca
  /// redirect GoRouter; bila build() gagal, setiap navigasi berakhir dengan
  /// "ProviderException ... exception during redirect".
  @override
  AuthSession build() => const AuthSession.unauthenticated();

  /// Pulihkan sesi tersimpan dari Android Keystore / iOS Keychain saat startup.
  Future<bool> restoreSession() async {
    final stored = await ref.read(secureSessionStorageProvider).read();
    if (stored == null) return false;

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
    final token = state.token;
    ref.read(secureSessionStorageProvider).clear();
    state = const AuthSession.unauthenticated();

    // Revoke di server berjalan di latar belakang dengan token lama, sehingga
    // UI langsung kembali ke halaman login tanpa menunggu jaringan.
    if (revokeRemote && token.isNotEmpty) {
      unawaited(ref.read(authRepositoryProvider).logout(token: token));
    }
  }
}

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession>(
  AuthSessionNotifier.new,
);
