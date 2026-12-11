import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/providers/admin_dashboard_controller.dart';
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
  test('WCAG AA contrast ratios (>= 4.5:1) pass for light & dark tokens', () {
    // Primary button fills with white text
    expect(
      _contrastRatio(Colors.white, LiquidGlassTokens.primaryBlue),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(Colors.white, LiquidGlassTokens.primaryButtonDark),
      greaterThanOrEqualTo(4.5),
    );

    // Semantic buttons/badges with white text
    expect(
      _contrastRatio(Colors.white, LiquidGlassTokens.accentGreenAccessible),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(Colors.white, LiquidGlassTokens.accentRed),
      greaterThanOrEqualTo(4.5),
    );

    // Light mode text & accent tokens on solid light card surface
    expect(
      _contrastRatio(
        LiquidGlassTokens.textPrimaryLight,
        LiquidGlassTokens.surfaceSolidLight,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        LiquidGlassTokens.textSecondaryLight,
        LiquidGlassTokens.surfaceSolidLight,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        LiquidGlassTokens.textMutedLight,
        LiquidGlassTokens.surfaceSolidLight,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        LiquidGlassTokens.primaryBlue,
        LiquidGlassTokens.surfaceSolidLight,
      ),
      greaterThanOrEqualTo(4.5),
    );

    // Dark mode text & accent tokens on solid dark card surface
    expect(
      _contrastRatio(
        LiquidGlassTokens.textPrimaryDark,
        LiquidGlassTokens.surfaceSolidDark,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        LiquidGlassTokens.textSecondaryDark,
        LiquidGlassTokens.surfaceSolidDark,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        LiquidGlassTokens.textMutedDark,
        LiquidGlassTokens.surfaceSolidDark,
      ),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(
        LiquidGlassTokens.primaryBlueDark,
        LiquidGlassTokens.surfaceSolidDark,
      ),
      greaterThanOrEqualTo(4.5),
    );

    // Dashboard status badge text/background pairs
    const badgePairs = [
      (Color(0xFF15803D), Color(0xFFDCFCE7)), // Selesai
      (Color(0xFF0369A1), Color(0xFFE0F2FE)), // Diproses / Proses
      (Color(0xFF92400E), Color(0xFFFEF3C7)), // Menunggu / Dibuat
      (Color(0xFFB91C1C), Color(0xFFFEE2E2)), // Ditolak / Batal
      (Color(0xFF334155), Color(0xFFF1F5F9)), // Default
    ];
    for (final (fg, bg) in badgePairs) {
      expect(_contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets(
    'Glass budget enforced (<= 3 BackdropFilter per screen) in light and dark themes',
    (WidgetTester tester) async {
      final screens = <Widget>[
        const LoginPage(),
        const HomePage(),
        const CekStatusPage(),
        const RequestFormPage(),
        const KomplainFormPage(),
        const DashboardReqPage(),
      ];

      for (final isDark in [false, true]) {
        for (final screen in screens) {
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
          await tester.pump(const Duration(milliseconds: 300));

          final blurCount = tester
              .widgetList(find.byType(BackdropFilter))
              .length;
          expect(
            blurCount,
            lessThanOrEqualTo(3),
            reason:
                '${screen.runtimeType} (${isDark ? "dark" : "light"}) has $blurCount BackdropFilter layers',
          );
        }
      }
    },
  );

  testWidgets(
    'Reduce Transparency (highContrast & accessibleNavigation) removes BackdropFilter',
    (WidgetTester tester) async {
      final screens = <Widget>[
        const HomePage(),
        const RequestFormPage(),
        const DashboardReqPage(),
      ];

      for (final screen in screens) {
        // High Contrast enabled
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(
                data: const MediaQueryData(highContrast: true),
                child: screen,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(BackdropFilter), findsNothing);

        // Accessible Navigation / Reduce Transparency enabled
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(
                data: const MediaQueryData(accessibleNavigation: true),
                child: screen,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(BackdropFilter), findsNothing);
      }
    },
  );

  testWidgets(
    'All screens handle 360x800 viewport with 1.5x text scale cleanly and enforce >= 48dp touch targets',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Future<void> pumpScaled(Widget screen) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 800),
                  textScaler: TextScaler.linear(1.5),
                ),
                child: screen,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }

      void expectMinTouchTarget(Finder finder) {
        final size = tester.getSize(finder.first);
        expect(size.width, greaterThanOrEqualTo(48.0));
        expect(size.height, greaterThanOrEqualTo(48.0));
      }

      // 1. LoginPage
      await pumpScaled(const LoginPage());
      expectMinTouchTarget(
        find.ancestor(
          of: find.text('Masuk ke Akun'),
          matching: find.byType(InkWell),
        ),
      );
      expectMinTouchTarget(
        find.ancestor(
          of: find.text('Lupa Password?'),
          matching: find.byType(TextButton),
        ),
      );

      // 2. HomePage
      await pumpScaled(const HomePage());

      // 3. CekStatusPage
      await pumpScaled(const CekStatusPage());
      expectMinTouchTarget(
        find.ancestor(of: find.text('Submit'), matching: find.byType(InkWell)),
      );
      expectMinTouchTarget(
        find.ancestor(of: find.text('Kembali'), matching: find.byType(InkWell)),
      );

      // 4. RequestFormPage
      await pumpScaled(const RequestFormPage());
      expectMinTouchTarget(
        find.ancestor(
          of: find.text('Kirim Permintaan'),
          matching: find.byType(InkWell),
        ),
      );

      // 5. KomplainFormPage
      await pumpScaled(const KomplainFormPage());
      expectMinTouchTarget(
        find.ancestor(of: find.text('Submit'), matching: find.byType(InkWell)),
      );

      // 6. DashboardReqPage
      await pumpScaled(const DashboardReqPage());
      expectMinTouchTarget(
        find.ancestor(
          of: find.text('Cari'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expectMinTouchTarget(
        find.ancestor(
          of: find.text('Buat Baru'),
          matching: find.byType(ElevatedButton),
        ),
      );
    },
  );

  testWidgets(
    'Semantics tree exposes GlassAppBar header and GlassFloatingNavBar selected tab',
    (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: LiquidGlassTheme.light(),
              home: const HomePage(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.header == true,
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.button == true &&
                widget.properties.selected == true &&
                widget.properties.label == 'Beranda',
          ),
          findsOneWidget,
        );
      } finally {
        handle.dispose();
      }
    },
  );

  test(
    'AdminDashboardState filters & computes all tab counts for 500 tickets within 60fps frame budget',
    () {
      const units = ['IGD', 'Farmasi', 'OSDM', 'Poli Anak', 'Laboratorium'];
      const categories = ['Hardware', 'Jaringan', 'Software', 'Sistem Aplikasi'];
      const statuses = [
        (1, 'Dibuat'),
        (8, 'Ditugaskan'),
        (2, 'Proses'),
        (3, 'Pending'),
        (4, 'Selesai'),
      ];

      final tickets = List<AdminTicket>.generate(500, (i) {
        final st = statuses[i % statuses.length];
        return AdminTicket(
          ticketNo: 'A${(i + 1).toString().padLeft(8, '0')}',
          jenis: 'Komplain',
          unitKerja: units[i % units.length],
          pelapor: 'Pelapor $i',
          noTelepon: '081234567890',
          judul: 'Kerusakan perangkat ke-$i',
          keterangan: 'Keterangan kendala unit ${units[i % units.length]}',
          tanggal: '10-12-2026 10:00',
          status: st.$2,
          statusId: st.$1,
          kategori: categories[i % categories.length],
          teknisi: i % 2 == 0 ? 'Budi Santoso, Andi Pratama' : 'Citra Lestari',
          assignedTeknisiIds: i % 2 == 0 ? const [10, 11] : const [12],
        );
      });

      final state = AdminDashboardState(
        draftMonth: DateTime(2026, 12),
        appliedMonth: DateTime(2026, 12),
        tickets: tickets,
        selectedKomplainTab: 'proses',
        selectedUnitFilter: 'Farmasi',
        selectedKategoriFilter: 'Hardware',
        searchQuery: 'perangkat',
        currentUserId: 10,
        syncedFromApi: true,
      );

      // Warm-up JIT
      state.filteredTickets;

      const iterations = 50;
      final sw = Stopwatch()..start();
      var checksum = 0;
      for (var i = 0; i < iterations; i++) {
        checksum += state.filteredTickets.length +
            state.openTabCount +
            state.ditugaskanTabCount +
            state.prosesTabCount +
            state.myHistoryTabCount +
            state.allTabCount;
      }
      sw.stop();

      final avgMs = sw.elapsedMicroseconds / 1000.0 / iterations;
      // Harus jauh di bawah frame budget 16 ms (60 FPS)
      expect(checksum, greaterThan(0));
      expect(
        avgMs,
        lessThan(16.0),
        reason: 'Rata-rata filter 500 tiket + 5 tab badge: ${avgMs.toStringAsFixed(2)} ms (target < 16 ms)',
      );
    },
  );
}
