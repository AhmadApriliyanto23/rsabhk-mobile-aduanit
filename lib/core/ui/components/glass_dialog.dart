import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import '../motion/liquid_motion.dart';
import '../tokens/liquid_glass_tokens.dart';
import 'glass_button.dart';

/// Dialog Liquid Glass (v2) dengan [GlassSurface] premium, highlight specular,
/// dan tampilan bersih selaras dengan Dashboard v2.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
    this.icon,
  });

  final Widget title;
  final Widget content;
  final List<Widget>? actions;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg = isDark
        ? const Color(0xFF0F1E2E).withValues(alpha: 0.96)
        : Colors.white.withValues(alpha: 0.96);
    final surfaceBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFFCBD5E1);
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final bodyColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: surfaceBorder, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.18),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (icon != null) ...[
                Center(child: icon!),
                const SizedBox(height: 16),
              ],
              DefaultTextStyle(
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
                child: title,
              ),
              const SizedBox(height: 12),
              Flexible(
                child: DefaultTextStyle(
                  style: TextStyle(
                    fontSize: 13.5,
                    color: bodyColor,
                    height: 1.45,
                  ),
                  child: content,
                ),
              ),
              if (actions != null && actions!.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Helper untuk menampilkan [GlassDialog] dengan animasi FadeScale
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required Widget title,
  required Widget content,
  List<Widget>? actions,
  Widget? icon,
}) {
  return showModal<T>(
    context: context,
    configuration: FadeScaleTransitionConfiguration(
      barrierColor: Colors.black.withValues(alpha: 0.56),
      transitionDuration: LiquidMotion.duration(
        context,
        const Duration(milliseconds: 260),
      ),
      reverseTransitionDuration: LiquidMotion.duration(
        context,
        const Duration(milliseconds: 180),
      ),
    ),
    builder: (ctx) => GlassDialog(
      title: title,
      content: content,
      actions: actions,
      icon: icon,
    ),
  );
}

/// Dialog konfirmasi logout bergaya Liquid Glass v2 untuk User & Admin.
Future<bool> showLogoutConfirmDialog(
  BuildContext context, {
  bool isAdmin = false,
}) async {
  final confirmed = await showGlassDialog<bool>(
    context: context,
    icon: Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: LiquidGlassTokens.accentRed.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(
          color: LiquidGlassTokens.accentRed.withValues(alpha: 0.30),
        ),
      ),
      child: const Icon(
        Icons.logout_rounded,
        color: LiquidGlassTokens.accentRed,
        size: 24,
      ),
    ),
    title: const Text('Keluar dari Akun?'),
    content: Text(
      isAdmin
          ? 'Anda akan keluar dari Panel Admin IT dan kembali ke halaman login.'
          : 'Anda akan keluar dari Portal Layanan IT dan kembali ke halaman login.',
      textAlign: TextAlign.center,
    ),
    actions: [
      Expanded(
        child: GlassButton(
          variant: GlassButtonVariant.glass,
          label: 'Batal',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: GlassButton(
          variant: GlassButtonVariant.destructive,
          label: 'Keluar',
          icon: Icons.logout_rounded,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ),
    ],
  );
  return confirmed == true;
}
