import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/admin/presentation/pages/rating_report_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/register_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/features/profile/presentation/pages/profile_page.dart';
import 'package:req_rsab/features/qr/presentation/pages/qr_petugas_page.dart';
import 'package:req_rsab/features/qr/presentation/pages/qr_ruangan_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/antrean_teknisi_page.dart';
import 'package:req_rsab/features/tiket_saya/presentation/pages/my_tickets_page.dart';
import '../di/providers.dart';

/// Konstanta path route terpusat aplikasi.
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String admin = '/admin';
  static const String permintaan = '/permintaan';
  static const String komplain = '/komplain';
  static const String cekStatus = '/cek-status';
  static const String dashboardReq = '/dashboard-req';
  static const String profileSetup = '/profile-setup';
  static const String profile = '/profile';
  static const String qrPetugas = '/qr-petugas';
  static const String qrRuangan = '/qr-ruangan';
  static const String myTickets = '/my-tickets';
  static const String ratingReport = '/rating-report';
  static const String technicianQueue = '/teknisi/antrean';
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

      const protectedRoutes = {
        AppRoutes.admin,
        AppRoutes.qrRuangan,
        AppRoutes.myTickets,
        AppRoutes.ratingReport,
        AppRoutes.technicianQueue,
      };
      if (!session.isAuthenticated) {
        if (protectedRoutes.contains(location)) {
          return AppRoutes.login;
        }
        return null;
      }

      if (location == AppRoutes.login) {
        if (session.needsProfileSetup) return AppRoutes.profileSetup;
        if (session.isTechnician && !session.isAdmin) {
          return AppRoutes.technicianQueue;
        }
        return session.isAdmin ? AppRoutes.admin : AppRoutes.home;
      }

      if (session.needsProfileSetup && location != AppRoutes.profileSetup) {
        return AppRoutes.profileSetup;
      }

      // Teknisi menjawab tiket, bukan mengajukan permintaan/komplain.
      // Admin memakai panel admin untuk memantau, bukan form pengajuan.
      const submissionRoutes = {
        AppRoutes.permintaan,
        AppRoutes.komplain,
        AppRoutes.dashboardReq,
      };
      if (submissionRoutes.contains(location) &&
          (session.isTechnician || session.isAdmin)) {
        if (session.isAdmin) return AppRoutes.admin;
        return AppRoutes.technicianQueue;
      }

      if ((location == AppRoutes.admin ||
              location == AppRoutes.ratingReport ||
              location == AppRoutes.qrRuangan) &&
          !session.isAdmin) {
        return session.isTechnician ? AppRoutes.technicianQueue : AppRoutes.home;
      }

      if (location == AppRoutes.technicianQueue && !session.isTechnician) {
        return session.isAdmin ? AppRoutes.admin : AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterPage(),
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
      GoRoute(
        path: AppRoutes.profileSetup,
        builder: (context, state) => const ProfilePage(isInitialSetup: true),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.qrPetugas,
        builder: (context, state) => const QrPetugasPage(),
      ),
      GoRoute(
        path: AppRoutes.qrRuangan,
        builder: (context, state) => const QrRuanganPage(),
      ),
      GoRoute(
        path: AppRoutes.myTickets,
        builder: (context, state) => const MyTicketsPage(),
      ),
      GoRoute(
        path: AppRoutes.ratingReport,
        builder: (context, state) => const RatingReportPage(),
      ),
      GoRoute(
        path: AppRoutes.technicianQueue,
        builder: (context, state) => const AntreanTeknisiPage(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
