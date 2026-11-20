import 'package:flutter/material.dart';
import '../glass/liquid_glass_surface.dart';
import '../tokens/liquid_glass_tokens.dart';

/// Glass AppBar modern dengan refraksi Liquid Glass, 1px specular bottom highlight,
/// semantics header, dan overflow guard pada skala teks besar.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.bottom,
    this.centerTitle = false,
    this.elevation = 0.5,
    this.quality = GlassQuality.premium,
    this.automaticallyImplyLeading = true,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool centerTitle;
  final double elevation;
  final GlassQuality quality;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize {
    final bottomHeight = bottom?.preferredSize.height ?? 0.0;
    return Size.fromHeight(kToolbarHeight + bottomHeight);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ModalRoute<dynamic>? parentRoute = ModalRoute.of(context);
    final bool canPop = parentRoute?.canPop ?? false;

    Widget? effectiveLeading = leading;
    if (effectiveLeading == null && automaticallyImplyLeading && canPop) {
      effectiveLeading = IconButton(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isDark ? Colors.white : Colors.black)
                .withValues(alpha: 0.06),
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 16,
            color: LiquidGlassTokens.textPrimary(context),
          ),
        ),
        tooltip: 'Kembali',
        onPressed: () => Navigator.maybePop(context),
      );
    }

    final titleWidget = Semantics(
      header: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: centerTitle
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          DefaultTextStyle(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: LiquidGlassTokens.textPrimary(context),
              letterSpacing: -0.4,
            ),
            child: title,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            DefaultTextStyle(
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: LiquidGlassTokens.textSecondary(context),
              ),
              child: subtitle!,
            ),
          ],
        ],
      ),
    );

    return LiquidGlassSurface(
      quality: quality,
      elevation: elevation,
      borderRadius: BorderRadius.zero,
      padding: EdgeInsets.zero,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: kToolbarHeight,
              child: NavigationToolbar(
                leading: effectiveLeading,
                middle: titleWidget,
                trailing: actions == null
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: actions!,
                      ),
                centerMiddle: centerTitle,
                middleSpacing: NavigationToolbar.kMiddleSpacing,
              ),
            ),
            ?bottom,
          ],
        ),
      ),
    );
  }
}
