import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/firebase/firebase_bootstrap.dart';
import 'notification_repository.dart';

/// Handler pesan FCM saat aplikasi di background atau terminated.
/// Wajib top-level dan dianotasi `@pragma('vm:entry-point')`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[FCM][bg] Gagal inisialisasi Firebase: $e');
    }
  }
}

/// Service terpusat untuk Push Notification Realtime (FCM + Local Notification).
///
/// Fitur utama:
/// - Meminta izin notifikasi (Android 13+ & iOS).
/// - Menampilkan heads-up banner saat aplikasi terbuka (foreground).
/// - Menangani refresh FCM token & sinkronisasi opsional ke backend Laravel.
/// - Mengelola langganan topic per role & user (`role_admin`, `role_teknisi`,
///   `user_<id>`) dan membersihkan saat logout agar aman di perangkat bersama.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const String androidChannelId = 'rsab_helpdesk_high';
  static const String androidChannelName = 'Layanan IT RSAB';
  static const String androidChannelDescription =
      'Notifikasi realtime status tiket komplain, permintaan, dan rating IT.';

  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();
  final StreamController<Map<String, dynamic>> _tapPayloadController =
      StreamController<Map<String, dynamic>>.broadcast();

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  bool _initialized = false;
  String? _currentToken;
  int? _activeUserId;
  Set<String> _subscribedTopics = <String>{};
  NotificationRepository? _repository;

  /// Stream event saat push masuk ketika aplikasi aktif di layar (foreground).
  Stream<RemoteMessage> get onForegroundMessage => _foregroundController.stream;

  /// Stream payload data saat user mengetuk notifikasi (background/foreground).
  Stream<Map<String, dynamic>> get onNotificationTap =>
      _tapPayloadController.stream;

  /// Token FCM perangkat terbaru (bila tersedia).
  String? get currentToken => _currentToken;

  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized || !FirebaseBootstrap.isReady || kIsWeb) return;

    try {
      final messaging = FirebaseMessaging.instance;

      // 1. Minta izin notifikasi (Android 13+ & iOS).
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // 2. Setup channel Android berprioritas tinggi agar tampil heads-up.
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      await _localPlugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: iosInit,
        ),
        onDidReceiveNotificationResponse: _handleLocalTap,
      );

      final androidPlugin = _localPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          androidChannelId,
          androidChannelName,
          description: androidChannelDescription,
          importance: Importance.high,
        ),
      );

      // 3. Tampilkan alert native saat app foreground di iOS.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 4. Ambil token awal & pantau pembaruan token.
      _currentToken = await messaging.getToken();
      if (kDebugMode && _currentToken != null) {
        debugPrint('[FCM] Token perangkat siap (${_currentToken!.length} char)');
      }

      _onTokenRefreshSub?.cancel();
      _onTokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        _currentToken = newToken;
        unawaited(_syncTokenToBackend(newToken));
      });

      // 5. Dengarkan pesan masuk saat foreground.
      _onMessageSub?.cancel();
      _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
        _foregroundController.add(message);
        unawaited(_showForegroundNotification(message));
      });

      // 6. Dengarkan klik notifikasi saat app dari background / terminated.
      _onOpenedAppSub?.cancel();
      _onOpenedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _emitTapPayload(message.data);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _emitTapPayload(initialMessage.data);
      }

      _initialized = true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Gagal inisialisasi (non-fatal): $e');
      }
    }
  }

  /// Sinkronisasi topic & token perangkat setelah user login / sesi dipulihkan.
  Future<void> syncSession({
    required int userId,
    required bool isAdmin,
    required bool isTechnician,
    required NotificationRepository repository,
  }) async {
    _repository = repository;
    _activeUserId = userId;
    if (!FirebaseBootstrap.isReady || kIsWeb) return;

    if (!_initialized) {
      await initialize();
    }

    final nextTopics = <String>{
      if (userId > 0) 'user_$userId',
      if (isTechnician) 'role_teknisi',
      if (isAdmin && !isTechnician) 'role_admin',
      if (!isAdmin && !isTechnician) 'role_unit',
    };

    try {
      final messaging = FirebaseMessaging.instance;
      for (final oldTopic in _subscribedTopics.difference(nextTopics)) {
        await messaging.unsubscribeFromTopic(oldTopic);
      }
      for (final topic in nextTopics.difference(_subscribedTopics)) {
        await messaging.subscribeToTopic(topic);
      }
      _subscribedTopics = nextTopics;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Sinkronisasi topic gagal (non-fatal): $e');
      }
    }

    final token = _currentToken;
    if (token != null && token.isNotEmpty) {
      await _syncTokenToBackend(token);
    }
  }

  /// Lepas topic & hapus token perangkat dari backend saat user logout.
  Future<void> clearSession() async {
    final token = _currentToken;
    final repo = _repository;
    _activeUserId = null;

    if (FirebaseBootstrap.isReady && !kIsWeb) {
      try {
        final messaging = FirebaseMessaging.instance;
        for (final topic in _subscribedTopics) {
          await messaging.unsubscribeFromTopic(topic);
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[FCM] Unsubscribe topic gagal (non-fatal): $e');
        }
      }
    }
    _subscribedTopics = <String>{};

    if (FeatureFlags.enableFcmTokenSync &&
        repo != null &&
        token != null &&
        token.isNotEmpty) {
      try {
        await repo.unregisterDeviceToken(token);
      } catch (_) {}
    }
  }

  Future<void> _syncTokenToBackend(String token) async {
    if (!FeatureFlags.enableFcmTokenSync) return;
    final repo = _repository;
    final uid = _activeUserId ?? 0;
    if (repo == null || uid <= 0 || token.trim().isEmpty) return;
    try {
      await repo.registerDeviceToken(
        token: token.trim(),
        platform: defaultTargetPlatform.name,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Registrasi token ke server gagal (non-fatal): $e');
      }
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notif = message.notification;
    final title =
        notif?.title ?? message.data['title']?.toString() ?? 'Layanan IT RSAB';
    final body = notif?.body ?? message.data['body']?.toString() ?? '';
    if (title.trim().isEmpty && body.trim().isEmpty) return;

    await _localPlugin.show(
      id: message.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          androidChannelId,
          androidChannelName,
          channelDescription: androidChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data.isEmpty ? null : jsonEncode(message.data),
    );
  }

  void _handleLocalTap(NotificationResponse response) {
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        _emitTapPayload(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
  }

  void _emitTapPayload(Map<String, dynamic> data) {
    if (data.isEmpty) return;
    _tapPayloadController.add(data);
  }

  Future<void> dispose() async {
    await _onMessageSub?.cancel();
    await _onOpenedAppSub?.cancel();
    await _onTokenRefreshSub?.cancel();
    _initialized = false;
  }
}
