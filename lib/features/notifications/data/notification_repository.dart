import '../../../core/network/api_client.dart';

/// Repository domain Pusat Notifikasi Mandiri (semua role terautentikasi).
class NotificationRepository {
  NotificationRepository(this._api);

  final MobileApiClient _api;

  Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    bool unreadOnly = false,
  }) async {
    final query = <String, dynamic>{
      if (page > 1) 'page': page,
      if (unreadOnly) 'unread_only': 1,
    };
    final res = await _api.get('notifications', query: query);
    return {
      'notifications': (res['data']?['notifications'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      'unread_count': (res['data']?['unread_count'] as num?)?.toInt() ?? 0,
      'meta': Map<String, dynamic>.from(res['meta'] as Map? ?? {}),
    };
  }

  Future<Map<String, dynamic>> getUnreadCount() async {
    final res = await _api.get('notifications/unread-count');
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  Future<int> markRead(int id) async {
    final res = await _api.postJson('notifications/$id/read', const {});
    return (res['data']?['unread_count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markAllRead() async {
    await _api.postJson('notifications/read-all', const {});
  }

  /// Daftarkan token perangkat FCM ke backend Laravel (`POST /api/v1/fcm-token`).
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    await _api.postJson('fcm-token', {
      'token': token,
      'platform': platform,
    });
  }

  /// Hapus token perangkat FCM saat logout (`DELETE /api/v1/fcm-token`).
  Future<void> unregisterDeviceToken(String token) async {
    await _api.deleteJson('fcm-token', data: {'token': token});
  }
}
