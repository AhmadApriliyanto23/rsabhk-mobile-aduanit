import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router/app_router.dart';
import 'core/network/api_client.dart';
import 'core/ui/theme/liquid_glass_theme.dart';
import 'services/firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeFirebase();
  await _loadApiAduan();

  runApp(const MyApp());
}

/// Ambil `api_aduan` dari Firestore (`mobile/mobile`) sebagai base URL API.
///
/// Strategi: pakai cache dulu agar tetap jalan offline, lalu ambil nilai
/// terbaru dari Firestore (dibatasi timeout agar startup tidak menggantung).
/// Seluruh kegagalan di sini non-fatal: aplikasi jatuh ke [ApiConfig.baseUrl].
Future<void> _loadApiAduan() async {
  final firestore = FirestoreService();

  try {
    ApiConfig.setRemoteBaseUrl(await firestore.getCachedApiAduan());
  } catch (error) {
    debugPrint('Gagal membaca cache api_aduan: $error');
  }

  try {
    final apiAduan = await firestore.getApiAduan().timeout(
      const Duration(seconds: 5),
    );
    if (apiAduan != null) {
      ApiConfig.setRemoteBaseUrl(apiAduan);
    }
  } catch (error) {
    debugPrint('Gagal sinkronisasi api_aduan dari Firestore: $error');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: _ReqRsabApp());
  }
}

class _ReqRsabApp extends ConsumerWidget {
  const _ReqRsabApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: LiquidGlassTheme.light(),
      darkTheme: LiquidGlassTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
