import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router/app_router.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/sync/app_sync_providers.dart';
import 'core/ui/shell/app_boot_splash.dart';
import 'core/ui/theme/liquid_glass_theme.dart';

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

  runApp(MyApp(prefs: prefs));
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
