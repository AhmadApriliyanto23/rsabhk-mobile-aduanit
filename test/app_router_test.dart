import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/main.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';

void main() {
  testWidgets('MyApp boots on LoginPage via GoRouter + Riverpod', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Masuk ke Sistem'), findsOneWidget);
  });

  testWidgets(
    'AppRouter enforces Admin vs User role guards and logout redirect',
    (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              return MaterialApp.router(
                routerConfig: ref.watch(appRouterProvider),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final router = container.read(appRouterProvider);

      // 1. Unauthenticated mencoba akses /admin -> ditolak ke /login
      router.go(AppRoutes.admin);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      // 2. Sign in sebagai User Pemohon -> otomatis redirect ke /home
      container.read(authSessionProvider.notifier).signIn(
            username: 'igd',
            displayName: 'IGD',
            isAdmin: false,
          );
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);

      // 3. User Pemohon mencoba akses /admin -> ditolak kembali ke /home
      router.go(AppRoutes.admin);
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);

      // 4. Sign out -> kembali ke /login
      container.read(authSessionProvider.notifier).signOut();
      router.go(AppRoutes.login);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);

      // 5. Sign in sebagai Admin IT -> otomatis redirect ke /admin
      container.read(authSessionProvider.notifier).signIn(
            username: 'test',
            displayName: 'Test Teknisi',
            isAdmin: true,
          );
      await tester.pumpAndSettle();
      expect(find.byType(AdminDashboardPage), findsOneWidget);
      expect(find.text('Test Teknisi'), findsOneWidget);
    },
  );
}
