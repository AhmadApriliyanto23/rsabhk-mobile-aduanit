import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_floating_nav_bar.dart';

void main() {
  testWidgets(
    'LiquidStaggeredEntrance mounts and disposes cleanly after single frame',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: LiquidStaggeredEntrance(
              index: 2,
              child: Text('Item Terstagger'),
            ),
          ),
        ),
      );

      expect(find.text('Item Terstagger'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(LiquidStaggeredEntrance),
          matching: find.byType(FadeTransition),
        ),
        findsOneWidget,
      );

      // Unmount immediately without pumpAndSettle to confirm zero pending timers.
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'LiquidStaggeredEntrance renders immediately when Reduce Motion is enabled',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: LiquidStaggeredEntrance(
                index: 3,
                child: Text('Reduce Motion Child'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Reduce Motion Child'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(LiquidStaggeredEntrance),
          matching: find.byType(FadeTransition),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'LiquidContentTransition switches skeleton and content smoothly in normal and reduce motion',
    (WidgetTester tester) async {
      Widget buildHarness({
        required bool showContent,
        required bool disableAnimations,
      }) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: Scaffold(
              body: LiquidContentTransition(
                child: showContent
                    ? const Text('Konten Asli', key: ValueKey('content'))
                    : const Text('Skeleton View', key: ValueKey('skeleton')),
              ),
            ),
          ),
        );
      }

      // Normal motion
      await tester.pumpWidget(
        buildHarness(showContent: false, disableAnimations: false),
      );
      expect(find.text('Skeleton View'), findsOneWidget);

      await tester.pumpWidget(
        buildHarness(showContent: true, disableAnimations: false),
      );
      await tester.pumpAndSettle();
      expect(find.text('Konten Asli'), findsOneWidget);
      expect(find.text('Skeleton View'), findsNothing);

      // Reduce motion
      await tester.pumpWidget(
        buildHarness(showContent: false, disableAnimations: true),
      );
      await tester.pump();
      expect(find.text('Skeleton View'), findsOneWidget);

      await tester.pumpWidget(
        buildHarness(showContent: true, disableAnimations: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('Konten Asli'), findsOneWidget);
      expect(find.text('Skeleton View'), findsNothing);
    },
  );

  testWidgets(
    'GlassFloatingNavBar hides/shows cleanly and respects disableAnimations',
    (WidgetTester tester) async {
      int tappedIndex = -1;
      const items = [
        GlassNavItem(icon: Icons.home_outlined, label: 'Beranda'),
        GlassNavItem(icon: Icons.list_alt_outlined, label: 'Status'),
      ];

      Widget buildNav({required bool visible, required bool disableAnimations}) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: Scaffold(
              bottomNavigationBar: GlassFloatingNavBar(
                items: items,
                currentIndex: 0,
                visible: visible,
                onTap: (index) => tappedIndex = index,
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(
        buildNav(visible: true, disableAnimations: false),
      );
      await tester.tap(find.text('Status'));
      await tester.pumpAndSettle();
      expect(tappedIndex, 1);

      await tester.pumpWidget(
        buildNav(visible: false, disableAnimations: false),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        buildNav(visible: true, disableAnimations: true),
      );
      await tester.pump();
      expect(find.text('Beranda'), findsOneWidget);
    },
  );

  testWidgets(
    'GlassCard invokes onTap and animates press scale cleanly',
    (WidgetTester tester) async {
      bool pressed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GlassCard(
                onTap: () => pressed = true,
                child: const Text('Kartu Interaktif'),
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Kartu Interaktif')),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(pressed, isTrue);
    },
  );
}
