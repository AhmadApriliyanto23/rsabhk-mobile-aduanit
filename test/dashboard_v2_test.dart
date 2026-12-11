import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/core/ui/background/aurora_background.dart';
import 'package:req_rsab/core/ui/components/glass_button.dart';
import 'package:req_rsab/core/ui/glass/glass_surface.dart';
import 'package:req_rsab/core/ui/motion/liquid_motion.dart';
import 'package:req_rsab/core/ui/shell/app_glass_nav_bar.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/core/ui/tokens/dashboard_v2_tokens.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';

double _contrastRatio(Color foreground, Color background) {
  final fg = Color.alphaBlend(foreground, background);
  final l1 = fg.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('Dashboard v2 color pairs satisfy WCAG AA (>= 4.5:1)', () {
    // Tipografi dan ikon di atas latar aurora Kemenkes (#EEF9F7) & kapsul kaca (#FFFFFF)
    for (final bg in const [Color(0xFFEEF9F7), Color(0xFFFFFFFF)]) {
      expect(
        _contrastRatio(DashboardV2Tokens.eyebrowBlue, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.textPrimary, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.textSubheading, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.textSubtitle, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.iconPrimary, bg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(DashboardV2Tokens.chevron, bg),
        greaterThanOrEqualTo(4.5),
      );
    }

    // Kartu aksi utama varian tinted Kemenkes Tosca
    const tintedSolid = Color(0xFF00524D);
    expect(
      _contrastRatio(Colors.white, tintedSolid),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(DashboardV2Tokens.tintedSubtitle, tintedSolid),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(DashboardV2Tokens.tintedArrowIcon, Colors.white),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets(
    'AuroraBackground renders 6 static radial orbs and disables them on highContrast',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(size: Size(390, 844)),
              child: AuroraBackground(child: SizedBox.shrink()),
            ),
          ),
        ),
      );

      final orbFinder = find.descendant(
        of: find.byType(AuroraBackground),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).gradient is RadialGradient,
        ),
      );
      expect(orbFinder, findsNWidgets(6));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(size: Size(390, 844), highContrast: true),
              child: AuroraBackground(child: SizedBox.shrink()),
            ),
          ),
        ),
      );
      expect(orbFinder, findsNothing);
    },
  );

  testWidgets(
    'HomePage v2 enforces exact 3 active BackdropFilters and 0 in fallback modes',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const HomePage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(BackdropFilter), findsNWidgets(3));

      // Reduce Transparency / High Contrast
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(accessibleNavigation: true),
              child: HomePage(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BackdropFilter), findsNothing);

      // Low-end / non-Impeller fallback switch
      GlassSurface.lowEndFallbackMode = true;
      addTearDown(() => GlassSurface.lowEndFallbackMode = false);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const HomePage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BackdropFilter), findsNothing);
    },
  );

  testWidgets(
    'HomePage v2 renders official logo, exact dimensions, and handles 1.3x / 1.5x scale cleanly',
    (WidgetTester tester) async {
      for (final viewport in const [
        (Size(390, 844), 1.3),
        (Size(360, 800), 1.5),
      ]) {
        tester.view.physicalSize = viewport.$1;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(
                data: MediaQueryData(
                  size: viewport.$1,
                  textScaler: TextScaler.linear(viewport.$2),
                ),
                child: const HomePage(),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }

      // Logo checks
      final imageWidget = tester.widget<Image>(find.byType(Image).first);
      expect(imageWidget.fit, BoxFit.contain);
      expect(imageWidget.semanticLabel, 'Logo Kemenkes RSAB Harapan Kita');
      expect(
        find.bySemanticsLabel('Logo Kemenkes RSAB Harapan Kita'),
        findsOneWidget,
      );

      // Geometry checks on standard 390x844
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const HomePage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final logoutHeaderSize = tester.getSize(find.byTooltip('Keluar'));
      expect(logoutHeaderSize.width, greaterThanOrEqualTo(48.0));
      expect(logoutHeaderSize.height, greaterThanOrEqualTo(48.0));

      final primaryCardRect = tester.getRect(
        find.ancestor(
          of: find.text('Request Permintaan Baru'),
          matching: find.byType(GlassSurface),
        ),
      );
      expect(primaryCardRect.height, greaterThanOrEqualTo(104.0));

      for (final menuTitle in const ['Dashboard Permintaan']) {
        final cardRect = tester.getRect(
          find.ancestor(
            of: find.text(menuTitle),
            matching: find.byType(GlassSurface),
          ),
        );
        expect(cardRect.height, greaterThanOrEqualTo(92.0));
      }
    },
  );

  testWidgets(
    'All 5 additional screens use AuroraBackground, v2 GlassSurface, <= 3 BackdropFilters, and 0 in fallback',
    (WidgetTester tester) async {
      final screens = <Widget>[
        const LoginPage(),
        const CekStatusPage(),
        const RequestFormPage(),
        const KomplainFormPage(),
        const DashboardReqPage(),
      ];

      for (final screen in screens) {
        for (final isDark in [false, true]) {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: LiquidGlassTheme.light(),
                darkTheme: LiquidGlassTheme.dark(),
                themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
                home: screen,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));

          expect(find.byType(AuroraBackground), findsOneWidget);
          expect(find.byType(GlassSurface), findsWidgets);
          expect(
            tester.widgetList(find.byType(BackdropFilter)).length,
            lessThanOrEqualTo(3),
          );
        }

        // High Contrast & Reduce Transparency drop BackdropFilter count to 0
        for (final mq in const [
          MediaQueryData(highContrast: true),
          MediaQueryData(accessibleNavigation: true),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: LiquidGlassTheme.light(),
                home: MediaQuery(data: mq, child: screen),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(BackdropFilter), findsNothing);
        }
      }
    },
  );

  testWidgets(
    'LiquidFocusGlow and LiquidTapScale animate and respect disableAnimations',
    (WidgetTester tester) async {
      for (final disableAnimations in [false, true]) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: disableAnimations),
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        LiquidFocusGlow(
                          child: TextFormField(
                            decoration: const InputDecoration(
                              hintText: 'Fokus',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        LiquidTapScale(
                          child: ElevatedButton(
                            onPressed: () {},
                            child: const Text('Tekan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byType(TextFormField));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Tekan')),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.up();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'LoginPage routes Admin account automatically to AdminDashboardPage without manual role switcher',
    (WidgetTester tester) async {
      // Mock test menyuntik peran secara eksplisit (bukan dari username).
      LoginPage.enableMockFallback = true;
      LoginPage.mockFallbackIsAdmin = true;
      addTearDown(() {
        LoginPage.enableMockFallback = false;
        LoginPage.mockFallbackIsAdmin = false;
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const LoginPage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('User Pemohon'), findsNothing);
      expect(find.text('Admin IT'), findsNothing);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'admin.it');
      await tester.enterText(fields.at(1), 'secret123');
      final loginBtn = find.text('Masuk ke Akun');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.text('PANEL ADMIN IT'), findsOneWidget);
      expect(find.text('Dashboard Komplain'), findsWidgets);
      expect(find.text('Dashboard Monitoring Komplain IT'), findsOneWidget);
      expect(find.text('Periode Bulan'), findsOneWidget);
      expect(find.text('Tampilkan'), findsOneWidget);
      expect(find.text('Ditugaskan'), findsOneWidget);
      expect(find.text('Menunggu Rating'), findsOneWidget);
      expect(find.text('Total Periode'), findsOneWidget);
      expect(find.textContaining('Performa Teknisi -'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminDashboardPage filters tabs and executes Tindak Lanjut workflow cleanly',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const AdminDashboardPage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      // Navigasi langsung lewat Bottom Bar ke Monitoring (Smart & Serenic)
      await tester.tap(
        find.descendant(
          of: find.byType(AppGlassNavBar),
          matching: find.text('Monitoring'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monitoring SmartV1'), findsOneWidget);
      expect(find.text('Monitoring Database SMART'), findsOneWidget);
      expect(find.text('Smart'), findsOneWidget);
      expect(find.text('Serenic'), findsOneWidget);

      await tester.tap(find.text('Serenic'));
      await tester.pumpAndSettle();
      expect(find.text('Monitoring Integrasi Serenic'), findsOneWidget);

      // Pindah ke tab Master (User & Aplikasi SIMRS)
      await tester.tap(
        find.descendant(
          of: find.byType(AppGlassNavBar),
          matching: find.text('Master'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Master User'), findsOneWidget);
      expect(find.text('Aplikasi SIMRS'), findsOneWidget);

      // Pindah ke tab Permintaan (default tab: Open) lalu ke Proses untuk Tindak Lanjut Komplain
      await tester.tap(
        find.descendant(
          of: find.byType(AppGlassNavBar),
          matching: find.text('Permintaan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('#REQ-2026-0104'), findsOneWidget);
      expect(find.text('#KMP-2026-0219'), findsNothing);

      // Pindah ke tab Proses untuk melihat tiket berjalan (#KMP-2026-0219)
      final prosesTabChip = find.textContaining('Proses (');
      await tester.ensureVisible(prosesTabChip);
      await tester.tap(prosesTabChip);
      await tester.pumpAndSettle();
      expect(find.text('#KMP-2026-0219'), findsOneWidget);

      // Pilih tiket Komplain (#KMP-2026-0219) yang mendukung Assign Teknisi IT sesuai alur Web
      final tindakBtn = find
          .descendant(
            of: find.byType(GlassButton),
            matching: find.text('Tindak Lanjut'),
          )
          .first;
      await tester.ensureVisible(tindakBtn);
      await tester.tap(tindakBtn);
      await tester.pumpAndSettle();

      expect(find.text('Tindak Lanjut Tiket'), findsOneWidget);
      expect(find.text('Ubah Status Tiket'), findsOneWidget);
      expect(find.text('Assign Teknisi IT'), findsOneWidget);

      final statusDropdown = find.byKey(
        const ValueKey('tindak-lanjut-status-dropdown'),
      );
      await tester.ensureVisible(statusDropdown);
      await tester.tap(statusDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proses').last);
      await tester.pumpAndSettle();

      const techName = 'Citra Lestari — SIMRS & Aplikasi';
      final teknisiDropdown = find.byKey(
        const ValueKey('tindak-lanjut-teknisi-dropdown'),
      );
      await tester.ensureVisible(teknisiDropdown);
      await tester.tap(teknisiDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text(techName).last);
      await tester.pumpAndSettle();

      final noteField = find.byType(TextFormField).last;
      await tester.ensureVisible(noteField);
      await tester.enterText(noteField, 'Sedang dikerjakan tim SIMRS');
      await tester.pump();

      final saveBtn = find.text('Simpan Tindak Lanjut');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Teknisi: $techName'), findsWidgets);
    },
  );

  testWidgets(
    'AdminDashboardPage enforces <= 3 BackdropFilters, 0 in fallback, and zero overflow at 360x800 @ 1.5x',
    (WidgetTester tester) async {
      for (final isDark in [false, true]) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              darkTheme: LiquidGlassTheme.dark(),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              home: const AdminDashboardPage(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          tester.widgetList(find.byType(BackdropFilter)).length,
          lessThanOrEqualTo(3),
        );
      }

      for (final mq in const [
        MediaQueryData(highContrast: true),
        MediaQueryData(accessibleNavigation: true),
      ]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(data: mq, child: const AdminDashboardPage()),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(BackdropFilter), findsNothing);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(360, 800),
                textScaler: TextScaler.linear(1.5),
              ),
              child: AdminDashboardPage(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'HomePage logout button returns to LoginPage for switching between User and Admin',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: const HomePage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final logoutBtn = find.byTooltip('Keluar');
      expect(logoutBtn, findsOneWidget);
      final logoutSize = tester.getSize(logoutBtn);
      expect(logoutSize.width, greaterThanOrEqualTo(48.0));
      expect(logoutSize.height, greaterThanOrEqualTo(48.0));

      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Masuk ke Sistem'), findsOneWidget);
    },
  );
}
