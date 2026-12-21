import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router/app_router.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/network/api_client.dart';
import 'core/sync/app_sync_providers.dart';
import 'core/ui/shell/app_boot_splash.dart';
import 'core/ui/theme/liquid_glass_theme.dart';
import 'features/notifications/data/push_notification_service.dart';
import 'services/firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    // Fallback aman ke InMemoryLocalPrefsStore jika platform channel tidak tersedia.
  }

  // Non-blocking / graceful fallback bila konfigurasi Firebase masih placeholder.
  await FirebaseBootstrap.initialize();
  if (FirebaseBootstrap.isReady && !kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    unawaited(PushNotificationService.instance.initialize());
  }
  await _loadCachedApiAduan();
  unawaited(_syncApiAduanInBackground());

  runApp(MyApp(prefs: prefs));
}

Future<void> _loadCachedApiAduan() async {
  try {
    ApiConfig.setRemoteBaseUrl(await FirestoreService.readCachedApiAduan());
  } catch (error) {
    debugPrint('Gagal membaca cache api_aduan: $error');
  }
}

/// Sinkronisasi `api_aduan` dari Firestore (`mobile/mobile`) di background
/// agar cold-start aplikasi instan tanpa tertahan hingga 5 detik saat jaringan lambat.
Future<void> _syncApiAduanInBackground() async {
  if (!FirebaseBootstrap.isReady) return;

  try {
    final firestore = FirestoreService();
    final apiAduan = await firestore.getApiAduan().timeout(
      const Duration(seconds: 5),
    );
    if (apiAduan != null) {
      ApiConfig.setRemoteBaseUrl(apiAduan);
    }
  } catch (error) {
    debugPrint('Gagal sinkronisasi api_aduan dari Firestore: $error');
    // SDK Firestore melaporkan PERMISSION_DENIED di level project/API sebagai
    // "client is offline". Beri petunjuk agar tidak dikira masalah jaringan.
    debugPrint(
      '[Firestore] Jika log native menampilkan PERMISSION_DENIED "Permission '
      'denied on the service", pastikan project '
      '"${FirebaseBootstrap.status.projectId}" punya database Firestore '
      '(default) berisi dokumen mobile/mobile dan rules mengizinkan read.',
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.prefs});

  final SharedPreferences? prefs;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        if (prefs != null) sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const _ReqRsabApp(),
    );
  }
}

class _ReqRsabApp extends ConsumerWidget {
  const _ReqRsabApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: LiquidGlassTheme.light(),
      darkTheme: LiquidGlassTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) => AppBootSplashGate(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
