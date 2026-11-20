import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/ui/components/components.dart';
import '../core/ui/glass/liquid_glass_surface.dart';
import '../core/ui/shell/glass_app_bar.dart';
import '../core/ui/shell/glass_floating_nav_bar.dart';
import '../core/ui/shell/glass_scaffold.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../cek_status/form.dart';
import '../dashboard_req/index.dart';
import '../req_komplain/form.dart';
import '../req_permintaan/form.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentNavIndex = 0;
  bool _isNavVisible = true;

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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final navItems = const [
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

    return GlassScaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      appBar: GlassAppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.notifications_none_rounded,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
            tooltip: 'Notifikasi',
            onPressed: () {
              LiquidHaptics.tap();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: GlassFloatingNavBar(
        items: navItems,
        currentIndex: _currentNavIndex,
        visible: _isNavVisible,
        onTap: (index) {
          switch (index) {
            case 0:
              // Tetap di halaman home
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
      body: SafeArea(
        bottom: false,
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
              LiquidGlassTokens.space16,
              LiquidGlassTokens.space16,
              LiquidGlassTokens.space16,
              // Berikan padding bawah ekstra agar konten tidak tertutup floating nav bar
              100 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Welcome Glass Banner
                LiquidStaggeredEntrance(
                  index: 0,
                  child: LiquidGlassSurface(
                    quality: GlassQuality.standard,
                    padding: const EdgeInsets.all(LiquidGlassTokens.space20),
                    elevation: 2.0,
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                LiquidGlassTokens.primaryBlue,
                                LiquidGlassTokens.auroraCyan,
                              ],
                            ),
                          ),
                          child: const Icon(
                            Icons.medical_services_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Portal Layanan IT',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'RSAB Harapan Kita',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: LiquidGlassTokens.space24),

                Text(
                  'Menu Utama',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),

                const SizedBox(height: LiquidGlassTokens.space12),

                // 4 Action Cards
                LiquidStaggeredEntrance(
                  index: 1,
                  child: buildGlassCard(
                    icon: Icons.add_box_rounded,
                    title: 'Request Permintaan Baru',
                    subtitle: 'Buat dan ajukan permintaan layanan IT baru',
                    color: LiquidGlassTokens.primaryBlue,
                    onTap: () {
                      _navigateTo(const RequestFormPage(), 1);
                    },
                  ),
                ),

                LiquidStaggeredEntrance(
                  index: 2,
                  child: buildGlassCard(
                    icon: Icons.pending_actions_rounded,
                    title: 'Cek Status Permintaan',
                    subtitle: 'Pantau status dan progres permintaan IT',
                    color: LiquidGlassTokens.accentGreen,
                    onTap: () {
                      _navigateTo(const CekStatusPage(), 2);
                    },
                  ),
                ),

                LiquidStaggeredEntrance(
                  index: 3,
                  child: buildGlassCard(
                    icon: Icons.build_circle_rounded,
                    title: 'Permintaan Komplain Hardware',
                    subtitle:
                        'Laporkan kendala atau kerusakan perangkat hardware',
                    color: LiquidGlassTokens.accentOrange,
                    onTap: () {
                      _navigateTo(const KomplainFormPage(), 3);
                    },
                  ),
                ),

                LiquidStaggeredEntrance(
                  index: 4,
                  child: buildGlassCard(
                    icon: Icons.dashboard_rounded,
                    title: 'Dashboard Permintaan',
                    subtitle:
                        'Lihat ringkasan dan statistik seluruh permintaan IT',
                    color: LiquidGlassTokens.accentPurple,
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

  Widget buildGlassCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: LiquidGlassTokens.space16),
      child: GlassCard(
        quality: GlassQuality.standard,
        elevation: 1.5,
        onTap: onTap,
        padding: const EdgeInsets.all(LiquidGlassTokens.space16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: isDark ? 0.25 : 0.12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: isDark
                  ? const Color(0xFF64748B)
                  : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
