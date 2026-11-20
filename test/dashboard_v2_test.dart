import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/core/ui/background/aurora_background.dart';
import 'package:req_rsab/core/ui/glass/glass_surface.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';
import 'package:req_rsab/core/ui/tokens/dashboard_v2_tokens.dart';
import 'package:req_rsab/screens/home_page.dart';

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
    // Tipografi dan ikon di atas latar aurora (#DCEBF8) & kapsul kaca (>= .85 putih)
    for (final bg in const [Color(0xFFDCEBF8), Color(0xFFFFFFFF)]) {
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

    // Kartu aksi utama varian tinted
    const tintedSolid = Color(0xFF093A80);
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
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844)),
            child: AuroraBackground(child: SizedBox.shrink()),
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
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(size: Size(390, 844), highContrast: true),
            child: AuroraBackground(child: SizedBox.shrink()),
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
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const HomePage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(BackdropFilter), findsNWidgets(3));

      // Reduce Transparency / High Contrast
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(accessibleNavigation: true),
            child: HomePage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(BackdropFilter), findsNothing);

      // Low-end / non-Impeller fallback switch
      GlassSurface.lowEndFallbackMode = true;
      addTearDown(() => GlassSurface.lowEndFallbackMode = false);

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const HomePage(),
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
          MaterialApp(
            theme: LiquidGlassTheme.light(),
            home: MediaQuery(
              data: MediaQueryData(
                size: viewport.$1,
                textScaler: TextScaler.linear(viewport.$2),
              ),
              child: const HomePage(),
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
      expect(find.bySemanticsLabel('Logo Kemenkes RSAB Harapan Kita'),
          findsOneWidget);

      // Geometry checks on standard 390x844
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const HomePage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final bellSize = tester.getSize(find.byTooltip('Notifikasi'));
      expect(bellSize.width, greaterThanOrEqualTo(48.0));
      expect(bellSize.height, greaterThanOrEqualTo(48.0));

      final primaryCardRect = tester.getRect(
        find.ancestor(
          of: find.text('Request Permintaan Baru'),
          matching: find.byType(GlassSurface),
        ),
      );
      expect(primaryCardRect.height, greaterThanOrEqualTo(104.0));

      for (final menuTitle in const [
        'Cek Status Permintaan',
        'Permintaan Komplain Hardware',
        'Dashboard Permintaan',
      ]) {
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
}
