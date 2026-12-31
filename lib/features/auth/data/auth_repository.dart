import '../../../core/network/api_client.dart';
import '../../../core/utils/display_name_formatter.dart';

class UserProfile {
  const UserProfile({
    this.id = 0,
    this.name = '',
    this.username = '',
    this.email = '',
    this.jenisPelapor = 'Internal',
    this.unitKerja = '',
    this.ruangan = '',
    this.noTelepon = '',
    this.extension = '',
    this.isOnDuty = false,
    this.profileCompleted = false,
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final String jenisPelapor;
  final String unitKerja;
  final String ruangan;
  final String noTelepon;
  final String extension;
  final bool isOnDuty;
  final bool profileCompleted;

  bool get hasCompleteIdentity =>
      name.trim().isNotEmpty &&
      noTelepon.trim().isNotEmpty &&
      (unitKerja.trim().isNotEmpty || ruangan.trim().isNotEmpty);

  bool get isCompleteForAutofill =>
      hasCompleteIdentity &&
      (profileCompleted ||
          (ruangan.trim().isNotEmpty &&
              (jenisPelapor == 'External' || unitKerja.trim().isNotEmpty)));

  factory UserProfile.fromJson(Map<String, dynamic> map) {
    final phone = map['telephone']?.toString().trim() ?? '';
    final completed = map['profile_completed'];
    return UserProfile(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: cleanDisplayName(map['name']?.toString() ?? ''),
      username: map['username']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      jenisPelapor: map['jenis_pelapor']?.toString().isNotEmpty == true
          ? map['jenis_pelapor'].toString()
          : 'Internal',
      unitKerja: map['unit_kerja']?.toString().trim() ?? '',
      ruangan: map['ruangan']?.toString().trim() ?? '',
      noTelepon: phone.isNotEmpty
          ? phone
          : map['no_telepon']?.toString().trim() ?? '',
      extension: map['extension']?.toString().trim() ?? '',
      isOnDuty: map['is_on_duty'] == true,
      profileCompleted: completed == true ||
          completed == 1 ||
          completed == '1' ||
          completed == 'true',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'jenis_pelapor': jenisPelapor,
        'unit_kerja': unitKerja,
        'ruangan': ruangan,
        'no_telepon': noTelepon,
        'extension': extension,
        'is_on_duty': isOnDuty,
        'profile_completed': profileCompleted,
      };
}

class LoginUserResult {
  const LoginUserResult({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.roleId,
    required this.isTeknisi,
    required this.isAdmin,
    this.isOnDuty = false,
    this.profile,
    this.token = '',
    this.expiresAt,
    this.firebaseCustomToken,
  });

  final int id;
  final String name;
  final String username;
  final String email;
  final int roleId;
  final int isTeknisi;
  final bool isAdmin;
  final bool isOnDuty;
  final UserProfile? profile;
  final String token;
  final DateTime? expiresAt;
  final String? firebaseCustomToken;
}

class AuthRepository {
  AuthRepository(this._api);

  final MobileApiClient _api;

  LoginUserResult _parseLoginUser(
    Map<String, dynamic> data, {
    String fallbackName = '',
    String fallbackUsername = '',
    String fallbackEmail = '',
  }) {
    final user = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : data;
    final expiresRaw =
        (data['expires_at'] ?? user['expires_at'])?.toString();
    final rawProfile = data['profile'] ??
        user['profile'] ??
        (user.containsKey('telephone') || user.containsKey('ruangan')
            ? user
            : null);
    final roleId = (user['role_id'] as num?)?.toInt() ?? 0;
    final isTeknisi = (user['is_teknisi'] as num?)?.toInt() ?? 0;
    final isAdmin = user['is_admin'] == true || roleId > 0;
    return LoginUserResult(
      id: (user['id'] as num?)?.toInt() ?? 0,
      name: user['name']?.toString() ?? fallbackName,
      username: user['username']?.toString() ?? fallbackUsername,
      email: user['email']?.toString() ?? fallbackEmail,
      roleId: roleId,
      isTeknisi: isTeknisi,
      isAdmin: isAdmin,
      isOnDuty: user['is_on_duty'] == true,
      profile: rawProfile is Map
          ? UserProfile.fromJson(Map<String, dynamic>.from(rawProfile))
          : null,
      token: (data['token'] ?? user['token'])?.toString() ?? '',
      expiresAt: expiresRaw != null ? DateTime.tryParse(expiresRaw) : null,
      firebaseCustomToken:
          (data['firebase_custom_token'] ?? user['firebase_custom_token'])
              ?.toString(),
    );
  }

  Future<LoginUserResult> login({
    required String username,
    required String password,
  }) async {
    final res = await _api.postJson('auth/login', {
      'username': username,
      'password': password,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return _parseLoginUser(
      data,
      fallbackName: username,
      fallbackUsername: username,
    );
  }

  Future<LoginUserResult> getMe() async {
    final res = await _api.get('auth/me');
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return _parseLoginUser(data);
  }

  Future<LoginUserResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) async {
    final roomId = int.tryParse(ruangan.trim(), radix: 10);
    if (roomId == null) {
      throw const ApiException(422, 'Pilih ruangan yang valid.');
    }
    final ext = extension?.trim() ?? '';
    final extensionNumber = int.tryParse(ext, radix: 10);
    if (ext.isNotEmpty && (extensionNumber == null || extensionNumber < 0)) {
      throw const ApiException(422, 'Nomor extension harus berupa angka >= 0.');
    }

    final res = await _api.postJson('auth/register', {
      'name': name,
      'username': username,
      'email': email,
      'password': password,
      'unit_kerja': unitKerja,
      'ruangan': roomId,
      'telephone': noTelepon,
      if (extensionNumber != null) 'extension': extensionNumber,
    });
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return _parseLoginUser(
      data,
      fallbackName: name,
      fallbackUsername: username,
      fallbackEmail: email,
    );
  }

  /// Ambil ulang Firebase Custom Token dari server Laravel untuk sesi aktif.
  /// Mengembalikan null secara aman jika Firebase belum dikonfigurasi di server.
  Future<String?> fetchFirebaseCustomToken() async {
    try {
      final res = await _api.postJson('auth/firebase-token', const {});
      final data = res['data'];
      if (data is Map) {
        final token = data['firebase_custom_token']?.toString();
        if (token != null && token.isNotEmpty) return token;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<UserProfile> getProfile() async {
    final res = await _api.get('profile');
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return UserProfile.fromJson(data);
  }

  Future<UserProfile> updateProfile({
    required String name,
    required String jenisPelapor,
    required String unitKerja,
    required String ruangan,
    required String noTelepon,
    String? extension,
  }) async {
    final trimmedRoom = ruangan.trim();
    final roomId = trimmedRoom.isEmpty ? null : int.tryParse(trimmedRoom);
    if (trimmedRoom.isNotEmpty && roomId == null) {
      throw const ApiException(422, 'Pilih ruangan yang valid.');
    }
    final trimmedExt = extension?.trim() ?? '';
    final extensionNumber =
        trimmedExt.isEmpty ? null : int.tryParse(trimmedExt);
    if (trimmedExt.isNotEmpty && extensionNumber == null) {
      throw const ApiException(422, 'Nomor extension harus berupa angka.');
    }

    final payload = <String, dynamic>{
      'name': name.trim(),
      'unit_kerja': unitKerja.trim().isEmpty ? null : unitKerja.trim(),
      'ruangan': roomId,
      'telephone': noTelepon.trim().isEmpty ? null : noTelepon.trim(),
      'extension': extensionNumber,
    };
    final res = await _api.putJson('profile', payload);
    final data = Map<String, dynamic>.from(res['data'] as Map? ?? {});
    return UserProfile.fromJson({
      ...payload,
      'jenis_pelapor': jenisPelapor,
      ...data,
    });
  }

  /// Revoke token di server. [token] dapat dikirim eksplisit karena sesi lokal
  /// biasanya sudah dibersihkan sebelum request logout selesai.
  Future<void> logout({String? token}) async {
    try {
      await _api.postJson(
        'auth/logout',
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
