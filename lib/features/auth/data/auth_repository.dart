import '../../../core/network/api_client.dart';

class LoginUserResult {
  const LoginUserResult({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.roleId,
    required this.isTeknisi,
    required this.isAdmin,
    this.token = '',
    this.expiresAt,
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final int roleId;
  final int isTeknisi;
  final bool isAdmin;
  final String token;
  final DateTime? expiresAt;
}

class AuthRepository {
  AuthRepository(this._api);

  final MobileApiClient _api;

  Future<LoginUserResult> login({
    required String username,
    required String password,
  }) async {
    final res = await _api.postJson('/auth/login', {
      'username': username,
      'password': password,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    final expiresRaw = data['expires_at']?.toString();
    return LoginUserResult(
      id: (data['id'] as num?)?.toInt() ?? 0,
      name: data['name']?.toString() ?? username,
      username: data['username']?.toString() ?? username,
      email: data['email']?.toString() ?? '',
      roleId: (data['role_id'] as num?)?.toInt() ?? 0,
      isTeknisi: (data['is_teknisi'] as num?)?.toInt() ?? 0,
      isAdmin: data['is_admin'] == true,
      token: data['token']?.toString() ?? '',
      expiresAt: expiresRaw != null ? DateTime.tryParse(expiresRaw) : null,
    );
  }

  /// Revoke token di server. [token] dikirim eksplisit karena sesi lokal
  /// biasanya sudah dibersihkan sebelum request ini selesai.
  Future<void> logout({String? token}) async {
    try {
      await _api.postJson(
        'logout',
        const {},
        headers: (token == null || token.isEmpty)
            ? null
            : {'Authorization': 'Bearer $token'},
      );
    } catch (_) {
      // Logout lokal tetap berjalan meskipun server sedang tidak terjangkau
    }
  }
}
