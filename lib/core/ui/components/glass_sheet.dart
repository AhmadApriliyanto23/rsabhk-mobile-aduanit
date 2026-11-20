import 'package:flutter/material.dart';
import '../glass/liquid_glass_surface.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Fungsi helper untuk menampilkan modal bottom sheet Liquid Glass
Future<T?> showGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  Color? backgroundColor,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;

      return Container(
        margin: const EdgeInsets.only(top: 40),
        child: LiquidGlassSurface(
          quality: GlassQuality.premium,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(LiquidGlassTokens.radiusXl),
          ),
          elevation: 6.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top pill drag handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 38,
                height: 4.5,
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black)
                      .withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              Flexible(
                child: Material(
                  type: MaterialType.transparency,
                  child: builder(ctx),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
