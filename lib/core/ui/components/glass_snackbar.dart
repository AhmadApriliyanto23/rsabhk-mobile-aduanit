import 'package:flutter/material.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Floating Glass SnackBar utility selaras dengan tema Dashboard v2.
void showGlassSnackBar(
  BuildContext context, {
  required String message,
  Color? backgroundColor,
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
  SnackBarAction? action,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final bool highContrast = MediaQuery.maybeOf(context)?.highContrast ?? false;
  final effectiveBg = backgroundColor ??
      (isDark
          ? const Color(0xFF0F1D36)
          : const Color(0xFF093A80));

  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      padding: EdgeInsets.zero,
      duration: duration,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: effectiveBg.withValues(alpha: highContrast ? 1.0 : 0.94),
          borderRadius: LiquidGlassTokens.borderRadiusPill,
          border: Border.all(
            color: Colors.white.withValues(alpha: highContrast ? 0.9 : 0.32),
            width: highContrast ? 1.5 : 1.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(30, 70, 150, 0.28),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (action != null) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: action.onPressed,
                style: TextButton.styleFrom(
                  foregroundColor: LiquidGlassTokens.primaryBlueDark,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                child: Text(
                  action.label,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
