import 'package:flutter/material.dart';
import '../glass/glass_surface.dart';
import '../glass/liquid_glass_surface.dart';
import '../motion/liquid_motion.dart';
import '../tokens/dashboard_v2_tokens.dart';

/// Glass AppBar modern berbasis [GlassSurface] varian `bar` (v2),
/// lengkap dengan tombol kembali kaca bulat 48dp dan semantics header.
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

  GlassSurfaceTier _mapTier(GlassQuality quality) => switch (quality) {
        GlassQuality.premium => GlassSurfaceTier.premium,
        GlassQuality.standard => GlassSurfaceTier.standard,
        GlassQuality.fallback => GlassSurfaceTier.simulated,
      };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ModalRoute<dynamic>? parentRoute = ModalRoute.of(context);
    final bool canPop = parentRoute?.canPop ?? false;

    Widget? effectiveLeading = leading;
    if (effectiveLeading == null && automaticallyImplyLeading && canPop) {
      effectiveLeading = LiquidTapScale(
        pressedScale: 0.92,
        child: IconButton(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Kembali',
          onPressed: () {
            LiquidHaptics.selection();
            Navigator.maybePop(context);
          },
          icon: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        Colors.white.withValues(alpha: 0.16),
                        Colors.white.withValues(alpha: 0.08),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.92),
                        Colors.white.withValues(alpha: 0.58),
                      ],
              ),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.25)
                    : Colors.white,
                width: 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  offset: Offset(0, 4),
                  blurRadius: 12,
                  color: Color.fromRGBO(30, 70, 150, 0.12),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
        ),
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
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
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
                color: DashboardV2Tokens.subtitleText(context),
              ),
              child: subtitle!,
            ),
          ],
        ],
      ),
    );

    return GlassSurface(
      variant: GlassSurfaceVariant.bar,
      tier: _mapTier(quality),
      borderRadius: BorderRadius.zero,
      shadows: elevation > 0
          ? const [
              BoxShadow(
                offset: Offset(0, 6),
                blurRadius: 20,
                color: Color.fromRGBO(30, 70, 150, 0.08),
              ),
            ]
          : const [],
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
