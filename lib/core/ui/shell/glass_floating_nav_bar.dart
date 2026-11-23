import 'package:flutter/material.dart';

import 'app_glass_nav_bar.dart';

export 'app_glass_nav_bar.dart';

/// Item data model untuk [GlassFloatingNavBar] (kompatibel dengan [AppGlassNavItem]).
class GlassNavItem {
  const GlassNavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final String? badge;
}

/// Floating Pill Bottom Navigation Bar yang mendelegasikan seluruh render
/// dan animasi slide-glass ke wrapper tunggal [AppGlassNavBar].
class GlassFloatingNavBar extends StatelessWidget {
  const GlassFloatingNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.visible = true,
    this.style,
  });

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool visible;
  final AppGlassNavBarStyle? style;

  @override
  Widget build(BuildContext context) {
    return AppGlassNavBar(
      currentIndex: currentIndex,
      onChanged: onTap,
      visible: visible,
      style: style,
      items: items
          .map(
            (item) => AppGlassNavItem(
              icon: item.icon,
              selectedIcon: item.selectedIcon,
              label: item.label,
              badge: item.badge,
            ),
          )
          .toList(),
    );
  }
}
