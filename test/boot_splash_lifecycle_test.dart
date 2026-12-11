import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:req_rsab/core/ui/shell/app_boot_splash.dart';
import 'package:req_rsab/core/ui/theme/liquid_glass_theme.dart';

class _StatefulProbe extends StatefulWidget {
  const _StatefulProbe({required this.onInit, required this.onDispose});

  final VoidCallback onInit;
  final VoidCallback onDispose;

  @override
  State<_StatefulProbe> createState() => _StatefulProbeState();
}

class _StatefulProbeState extends State<_StatefulProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Scaffold(
      body: Center(child: Text('Probe-$brightness')),
    );
  }
}

void main() {
  testWidgets(
    'AppBootSplashGate dismissal keeps child Element mounted without _dependents.isEmpty assertion',
    (WidgetTester tester) async {
      var initCount = 0;
      var disposeCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: LiquidGlassTheme.light(),
            builder: (context, child) => AppBootSplashGate(
              forceShowInTests: true,
              minDuration: const Duration(milliseconds: 50),
              child: child ?? const SizedBox.shrink(),
            ),
            home: _StatefulProbe(
              onInit: () => initCount++,
              onDispose: () => disposeCount++,
            ),
          ),
        ),
      );

      // Tunggu boot splash selesai & fade-out tuntas tanpa pumpAndSettle pada LinearProgressIndicator
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(tester.takeException(), isNull);
      expect(initCount, 1);
      expect(disposeCount, 0);
      expect(find.textContaining('Probe-'), findsOneWidget);
    },
  );
}
