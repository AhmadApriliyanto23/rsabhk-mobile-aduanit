import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/core/ui/motion/glass_tab_transition.dart';
import 'package:req_rsab/core/ui/shell/app_glass_nav_bar.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';

void main() {
  const sampleItems = [
    AppGlassNavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Beranda',
    ),
    AppGlassNavItem(
      icon: Icons.add_box_outlined,
      selectedIcon: Icons.add_box_rounded,
      label: 'Permintaan',
      badge: '3',
    ),
    AppGlassNavItem(
      icon: Icons.pending_actions_outlined,
      selectedIcon: Icons.pending_actions_rounded,
      label: 'Status',
    ),
    AppGlassNavItem(
      icon: Icons.build_circle_outlined,
      selectedIcon: Icons.build_circle_rounded,
      label: 'Komplain',
    ),
  ];

  testWidgets(
    'AppGlassNavBar supports tap, slide-to-select across tabs, re-tap bounce, and uses exactly 1 BackdropFilter',
    (WidgetTester tester) async {
      int active = 0;
      final visited = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                extendBody: true,
                body: GlassDirectionalTabTransition(
                  activeIndex: active,
                  child: Center(child: Text('Tab-$active')),
                ),
                bottomNavigationBar: AppGlassNavBar(
                  items: sampleItems,
                  currentIndex: active,
                  onChanged: (idx) {
                    visited.add(idx);
                    setState(() => active = idx);
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tepat 1 BackdropFilter untuk seluruh bar
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Tab-0'), findsOneWidget);

      // Re-tap tab aktif (bounce tanpa crash)
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(active, 0);

      // Tekan-tahan di Beranda lalu geser ke Permintaan -> Status -> Komplain
      final start = tester.getCenter(find.text('Beranda'));
      final mid = tester.getCenter(find.text('Status'));
      final end = tester.getCenter(find.text('Komplain'));

      final gesture = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveTo(mid);
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.moveTo(end);
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(active, 3);
      expect(find.text('Tab-3'), findsOneWidget);
      expect(visited, containsAll([2, 3]));
    },
  );

  testWidgets(
    'AppGlassNavBar enforces 0 BackdropFilters in lowEndFallbackMode, hides on keyboard, and zero overflow at 320dp @ 1.3x',
    (WidgetTester tester) async {
      // 1. Low-end fallback mode -> 0 BackdropFilter
      AppGlassNavBar.lowEndFallbackMode = true;
      addTearDown(() => AppGlassNavBar.lowEndFallbackMode = false);

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.dark(),
          home: Scaffold(
            bottomNavigationBar: AppGlassNavBar(
              items: sampleItems,
              currentIndex: 1,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);

      // 2. Layar kecil 320dp + text scale 1.3x + reduce motion + keyboard terbuka
      AppGlassNavBar.lowEndFallbackMode = false;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.3),
              disableAnimations: true,
              viewInsets: EdgeInsets.only(bottom: 260),
            ),
            child: Scaffold(
              bottomNavigationBar: AppGlassNavBar(
                items: sampleItems,
                currentIndex: 2,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final opacityWidget = tester.widget<AnimatedOpacity>(
        find.descendant(
          of: find.byType(AppGlassNavBar),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(opacityWidget.opacity, 0.0);
    },
  );
}
