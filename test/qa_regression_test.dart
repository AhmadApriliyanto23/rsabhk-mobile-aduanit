import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/main.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';

void main() {
  testWidgets(
    'MyApp login validates empty inputs and navigates to HomePage',
    (WidgetTester tester) async {
      // Mock HTTP di widget test tidak mengembalikan body login; peran disuntik
      // eksplisit (bukan ditebak dari username).
      LoginPage.enableMockFallback = true;
      LoginPage.mockFallbackIsAdmin = false;
      addTearDown(() {
        LoginPage.enableMockFallback = false;
        LoginPage.mockFallbackIsAdmin = false;
      });

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(milliseconds: 350));

      final loginBtn = find.text('Masuk ke Akun');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text('Username wajib diisi'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Instalasi Farmasi');
      await tester.enterText(fields.at(1), 'secret123');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);

      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.text('Portal Layanan IT'), findsOneWidget);
      expect(find.text('Dashboard Permintaan'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Permintaan'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Komplain'), findsOneWidget);
    },
  );

  testWidgets(
    'HomePage floating nav bar and menu cards navigate cleanly across all targets',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const HomePage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      // 1. Tab Permintaan -> RequestFormPage -> Kembali
      await tester.tap(find.text('Permintaan'));
      await tester.pumpAndSettle();
      expect(find.text('Form Permintaan Layanan IT'), findsOneWidget);
      await tester.ensureVisible(find.text('Kembali'));
      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Portal Layanan IT'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // 2. Tab Status -> CekStatusPage -> Kembali
      await tester.tap(find.text('Status'));
      await tester.pumpAndSettle();
      expect(find.text('Cek Status Tiket'), findsOneWidget);
      await tester.ensureVisible(find.text('Kembali'));
      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Portal Layanan IT'), findsOneWidget);

      // 3. Tab Komplain -> KomplainFormPage -> Kembali
      await tester.tap(find.text('Komplain'));
      await tester.pumpAndSettle();
      expect(find.text('Form Komplain IT'), findsOneWidget);
      await tester.ensureVisible(find.text('Kembali'));
      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Portal Layanan IT'), findsOneWidget);

      // 4. Card Dashboard Permintaan -> DashboardReqPage -> Pop
      // Do not pumpAndSettle while Skeletonizer shimmer is active.
      await tester.ensureVisible(find.text('Dashboard Permintaan'));
      await tester.tap(find.text('Dashboard Permintaan'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Daftar Komplain IT'), findsWidgets);
      expect(find.text('Nomor Tiket'), findsOneWidget);

      final NavigatorState navigator = tester.state(find.byType(Navigator));
      navigator.pop();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Portal Layanan IT'), findsOneWidget);
    },
  );

  testWidgets(
    'RequestFormPage unit sheet search, conditional field & validators work in light theme',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const RequestFormPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      final unitField = find.byType(TextFormField).first;
      await tester.ensureVisible(unitField);
      await tester.tap(unitField);
      await tester.pumpAndSettle();
      expect(find.text('Cari nama unit kerja...'), findsOneWidget);

      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Cari nama unit kerja...',
      );
      await tester.enterText(searchField, 'Lainnya');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Lainnya'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nama Unit Kerja'), findsOneWidget);

      await tester.ensureVisible(find.byIcon(Icons.business_rounded));
      await tester.tap(find.byIcon(Icons.business_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(searchField, 'Instalasi Farmasi');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Instalasi Farmasi'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nama Unit Kerja'), findsNothing);

      final submitBtn = find.text('Kirim Permintaan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Nama pengusul wajib diisi'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
      expect(find.text('Keterangan wajib diisi'), findsOneWidget);
      expect(find.text('Captcha wajib diisi'), findsOneWidget);
    },
  );

  testWidgets(
    'KomplainFormPage category selection, reporter toggle & validators work in dark theme',
    (WidgetTester tester) async {
      Finder richLabel(String text) => find.byWidgetPredicate(
            (widget) =>
                widget is RichText && widget.text.toPlainText().contains(text),
          );

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          darkTheme: LiquidGlassTheme.dark(),
          themeMode: ThemeMode.dark,
          home: const KomplainFormPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      await tester.ensureVisible(find.text('Hardware'));
      await tester.tap(find.text('Hardware'));
      await tester.pump();

      await tester.ensureVisible(find.text('External'));
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is Radio<String> && widget.value == 'External',
        ),
      );
      await tester.pumpAndSettle();
      expect(richLabel('Unit Kerja'), findsNothing);

      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is Radio<String> && widget.value == 'Internal',
        ),
      );
      await tester.pumpAndSettle();
      expect(richLabel('Unit Kerja'), findsOneWidget);

      final submitBtn = find.text('Submit');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Unit kerja wajib diisi'), findsOneWidget);
      expect(find.text('Ruangan wajib diisi'), findsOneWidget);
      expect(find.text('Nama pelapor wajib diisi'), findsOneWidget);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
      expect(find.text('Extension wajib diisi'), findsNothing);
      expect(find.text('Masukkan extension (opsional)'), findsOneWidget);
      expect(find.text('Judul kerusakan wajib diisi'), findsOneWidget);
      expect(find.text('Keterangan wajib diisi'), findsOneWidget);
      expect(find.text('Wajib diisi'), findsOneWidget);
    },
  );

  testWidgets(
    'CekStatusPage validation and DashboardReqPage + Buat Baru navigation parity',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const CekStatusPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      await tester.tap(find.text('Submit'));
      await tester.pump();
      expect(find.text('Masukkan kode tracking'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const DashboardReqPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final createBtn = find.text('Buat Baru');
      await tester.ensureVisible(createBtn);
      await tester.tap(createBtn);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Form Komplain IT'), findsOneWidget);
    },
  );
}
