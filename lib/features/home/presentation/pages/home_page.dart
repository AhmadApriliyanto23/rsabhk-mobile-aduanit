import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_floating_nav_bar.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentNavIndex = 0;
  bool _isNavVisible = true;
  bool _logoPrecached = false;

  static const String _logoAsset = 'icons/logo-fullname.png';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logoPrecached) {
      _logoPrecached = true;
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

  void _navigateTo(Widget page, int navIndex) {
    setState(() {
      _currentNavIndex = navIndex;
      _isNavVisible = true;
    });
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    ).then((_) {
      if (mounted) {
        setState(() {
          _currentNavIndex = 0;
          _isNavVisible = true;
        });
      }
    });
  }

  void _showNotificationSheet() {
    LiquidHaptics.tap();
    showGlassBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final accent = DashboardV2Tokens.primaryIcon(ctx);
        final primaryText = DashboardV2Tokens.primaryText(ctx);
        final subtitleText = DashboardV2Tokens.subtitleText(ctx);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Notifikasi Layanan IT',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: Icon(Icons.close_rounded, color: primaryText),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: Icon(Icons.support_agent_rounded, color: accent),
                title: Text(
                  'Layanan Helpdesk IT Aktif',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
                subtitle: Text(
                  'Pantau progres tiket permintaan atau komplain hardware Anda secara real-time.',
                  style: TextStyle(fontSize: 12.5, color: subtitleText),
                ),
              ),
              const SizedBox(height: 12),
              GlassButton(
                variant: GlassButtonVariant.primary,
                icon: Icons.assignment_turned_in_outlined,
                label: 'Cek Status Tiket Sekarang',
                onPressed: () {
                  Navigator.pop(ctx);
                  _navigateTo(const CekStatusPage(), 2);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);

    const navItems = [
      GlassNavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Beranda',
      ),
      GlassNavItem(
        icon: Icons.add_box_outlined,
        selectedIcon: Icons.add_box_rounded,
        label: 'Permintaan',
      ),
      GlassNavItem(
        icon: Icons.pending_actions_outlined,
        selectedIcon: Icons.pending_actions_rounded,
        label: 'Status',
      ),
      GlassNavItem(
        icon: Icons.build_circle_outlined,
        selectedIcon: Icons.build_circle_rounded,
        label: 'Komplain',
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: GlassFloatingNavBar(
        items: navItems,
        currentIndex: _currentNavIndex,
        visible: _isNavVisible,
        onTap: (index) {
          switch (index) {
            case 0:
              setState(() => _currentNavIndex = 0);
              break;
            case 1:
              _navigateTo(const RequestFormPage(), index);
              break;
            case 2:
              _navigateTo(const CekStatusPage(), index);
              break;
            case 3:
              _navigateTo(const KomplainFormPage(), index);
              break;
          }
        },
      ),
      body: AuroraBackground(
        child: NotificationListener<UserScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.pixels <= 8 ||
                notification.direction == ScrollDirection.forward) {
              if (!_isNavVisible) setState(() => _isNavVisible = true);
            } else if (notification.direction == ScrollDirection.reverse) {
              if (_isNavVisible) setState(() => _isNavVisible = false);
            }
            return false;
          },
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20,
              padding.top + 16,
              20,
              72 + 26 + padding.bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header: kapsul logo di kiri + tombol lonceng kaca bulat 48 di kanan
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: RepaintBoundary(
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.92),
                              width: 1.0,
                            ),
                            boxShadow: const [
                              DashboardV2Tokens.logoCapsuleShadow,
                            ],
                          ),
                          child: Center(
                            widthFactor: 1.0,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Image.asset(
                                _logoAsset,
                                height: 38,
                                cacheHeight: 114,
                                fit: BoxFit.contain,
                                semanticLabel: 'Logo Kemenkes RSAB Harapan Kita',
                                errorBuilder: (context, error, stackTrace) {
                                  return const SizedBox(width: 96, height: 38);
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassSurface(
                          variant: GlassSurfaceVariant.frosted,
                          tier: GlassSurfaceTier.premium,
                          width: 48,
                          height: 48,
                          borderRadius: BorderRadius.circular(24),
                          tooltip: 'Notifikasi',
                          semanticLabel: 'Notifikasi',
                          onTap: _showNotificationSheet,
                          child: Center(
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 22,
                              color: isDark
                                  ? Colors.white
                                  : DashboardV2Tokens.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassSurface(
                          variant: GlassSurfaceVariant.frosted,
                          tier: GlassSurfaceTier.simulated,
                          width: 48,
                          height: 48,
                          borderRadius: BorderRadius.circular(24),
                          tooltip: 'Keluar',
                          semanticLabel: 'Keluar',
                          onTap: () {
                            LiquidHaptics.tap();
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              ProviderScope.containerOf(context, listen: false)
                                  .read(authSessionProvider.notifier)
                                  .signOut();
                              router.go(AppRoutes.login);
                              return;
                            }
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const LoginPage(),
                              ),
                            );
                          },
                          child: Center(
                            child: Icon(
                              Icons.logout_rounded,
                              size: 21,
                              color: isDark
                                  ? Colors.white
                                  : DashboardV2Tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // 2. Blok Judul
                LiquidStaggeredEntrance(
                  index: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DASHBOARD',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: DashboardV2Tokens.eyebrow(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        header: true,
                        child: Text(
                          'Portal Layanan IT',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.56,
                            height: 1.15,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'RSAB Harapan Kita',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: DashboardV2Tokens.subheadingText(context),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // 3. Kartu Aksi Utama "Request Permintaan Baru" (tinted BackdropFilter #2)
                LiquidStaggeredEntrance(
                  index: 1,
                  child: GlassSurface(
                    variant: GlassSurfaceVariant.tinted,
                    tier: GlassSurfaceTier.premium,
                    borderRadius: BorderRadius.circular(28),
                    constraints: const BoxConstraints(minHeight: 104),
                    padding: const EdgeInsets.all(18),
                    onTap: () {
                      _navigateTo(const RequestFormPage(), 1);
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1.0,
                            ),
                          ),
                          child: const Icon(
                            Icons.note_add_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Request Permintaan Baru',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Buat dan ajukan permintaan layanan IT baru',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: DashboardV2Tokens.tintedSubtitle,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: DashboardV2Tokens.tintedArrowIcon,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // 4. Judul Seksi "Menu Utama"
                Semantics(
                  header: true,
                  child: Text(
                    'Menu Utama',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                      letterSpacing: -0.2,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 5. Tiga Kartu Menu (menggunakan tier simulated agar maksimal 3 BackdropFilter aktif)
                LiquidStaggeredEntrance(
                  index: 2,
                  child: _DashboardMenuCard(
                    icon: Icons.assignment_turned_in_outlined,
                    title: 'Cek Status Permintaan',
                    subtitle: 'Pantau status dan progres permintaan IT',
                    onTap: () {
                      _navigateTo(const CekStatusPage(), 2);
                    },
                  ),
                ),

                const SizedBox(height: 12),

                LiquidStaggeredEntrance(
                  index: 3,
                  child: _DashboardMenuCard(
                    icon: Icons.build_outlined,
                    title: 'Permintaan Komplain Hardware',
                    subtitle:
                        'Laporkan kendala atau kerusakan perangkat hardware',
                    onTap: () {
                      _navigateTo(const KomplainFormPage(), 3);
                    },
                  ),
                ),

                const SizedBox(height: 12),

                LiquidStaggeredEntrance(
                  index: 4,
                  child: _DashboardMenuCard(
                    icon: Icons.grid_view_outlined,
                    title: 'Dashboard Permintaan',
                    subtitle:
                        'Lihat ringkasan dan statistik seluruh permintaan IT',
                    onTap: () {
                      _navigateTo(const DashboardReqPage(), 0);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardMenuCard extends StatelessWidget {
  const _DashboardMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        Colors.white.withValues(alpha: 0.16),
                        Colors.white.withValues(alpha: 0.06),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.96),
                        Colors.white.withValues(alpha: 0.55),
                      ],
              ),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.24)
                    : Colors.white,
                width: 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  offset: Offset(0, 4),
                  blurRadius: 12,
                  color: Color.fromRGBO(30, 70, 150, 0.10),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 22,
              color: DashboardV2Tokens.primaryIcon(context),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryText(context),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: DashboardV2Tokens.subtitleText(context),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: DashboardV2Tokens.chevronColor(context),
          ),
        ],
      ),
    );
  }
}
