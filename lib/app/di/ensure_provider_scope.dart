import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Memastikan subtree selalu berada di dalam [ProviderScope].
/// - Saat dijalankan di dalam [MyApp], langsung memakai [ProviderScope] root.
/// - Saat halaman di-mount standalone pada widget test tanpa [ProviderScope],
///   otomatis membungkus dengan [ProviderScope] lokal agar tidak throw error.
class EnsureProviderScope extends StatelessWidget {
  const EnsureProviderScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasScope =
        context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
            context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
                null;
    if (hasScope) return child;
    return ProviderScope(child: child);
  }
}
