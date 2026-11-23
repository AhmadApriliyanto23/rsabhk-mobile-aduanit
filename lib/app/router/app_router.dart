import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../admin/admin_dashboard_page.dart';
import '../../auth/login.dart';
import '../../cek_status/form.dart';
import '../../dashboard_req/index.dart';
import '../../req_komplain/form.dart';
import '../../req_permintaan/form.dart';
import '../../screens/home_page.dart';
import '../di/providers.dart';

/// Konstanta path route terpusat aplikasi.
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String home = '/home';
  static const String admin = '/admin';
  static const String permintaan = '/permintaan';
  static const String komplain = '/komplain';
  static const String cekStatus = '/cek-status';
  static const String dashboardReq = '/dashboard-req';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthSession>(authSessionProvider, (previous, next) {
      notifyListeners();
    });
  }
}

/// GoRouter terpusat dengan role guard otomatis (Admin IT vs User Pemohon).
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(authSessionProvider);
      final location = state.matchedLocation;

      if (!session.isAuthenticated) {
        if (location == AppRoutes.admin) {
          return AppRoutes.login;
        }
        return null;
      }

      if (location == AppRoutes.login) {
        return session.isAdmin ? AppRoutes.admin : AppRoutes.home;
      }

      if (location == AppRoutes.admin && !session.isAdmin) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) {
          final session = ref.read(authSessionProvider);
          final name = session.displayName.isNotEmpty
              ? session.displayName
              : 'Admin IT';
          return AdminDashboardPage(adminName: name);
        },
      ),
      GoRoute(
        path: AppRoutes.permintaan,
        builder: (context, state) => const RequestFormPage(),
      ),
      GoRoute(
        path: AppRoutes.komplain,
        builder: (context, state) => const KomplainFormPage(),
      ),
      GoRoute(
        path: AppRoutes.cekStatus,
        builder: (context, state) => const CekStatusPage(),
      ),
      GoRoute(
        path: AppRoutes.dashboardReq,
        builder: (context, state) => const DashboardReqPage(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
