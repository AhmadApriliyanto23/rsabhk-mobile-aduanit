import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/app_glass_nav_bar.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/admin/presentation/models/admin_models.dart';
import 'package:req_rsab/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';
import 'package:req_rsab/features/auth/presentation/pages/login_page.dart';
import 'package:req_rsab/features/dashboard_req/presentation/pages/dashboard_req_page.dart';
import 'package:req_rsab/features/home/presentation/widgets/public_aplikasi_sheet.dart';
import 'package:req_rsab/features/komplain/presentation/pages/komplain_form_page.dart';
import 'package:req_rsab/features/notifications/presentation/widgets/notification_bell_button.dart';
import 'package:req_rsab/features/permintaan/presentation/pages/request_form_page.dart';
import 'package:req_rsab/features/profile/presentation/pages/profile_page.dart';
import 'package:req_rsab/features/qr/presentation/pages/qr_petugas_page.dart';
import 'package:req_rsab/features/status/presentation/pages/cek_status_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/antrean_teknisi_page.dart';
import 'package:req_rsab/features/teknisi/presentation/pages/riwayat_teknisi_page.dart';
import 'package:req_rsab/features/teknisi/presentation/widgets/teknisi_ticket_detail_sheet.dart';
import 'package:req_rsab/features/tiket_saya/presentation/pages/my_tickets_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _HomePageView());
  }
}

class _HomePageView extends ConsumerStatefulWidget {
  const _HomePageView();

  @override
  ConsumerState<_HomePageView> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<_HomePageView>
    with WidgetsBindingObserver {
  int _currentNavIndex = 0;
  bool _isNavVisible = true;
  bool _logoPrecached = false;
  int _permintaanTotal = 0;
  int _komplainTotal = 0;
  int _queueAvailable = 0;
  int _queueActive = 0;
  int _queuePending = 0;
  int _teknisiRefreshTick = 0;
  bool _isTogglingDuty = false;
  List<Map<String, dynamic>> _techHighlightTickets = const [];
  bool _summarySynced = false;
  bool _queueSynced = false;
  bool _summaryError = false;
  bool _queueError = false;
  List<_RecentTicketPreview> _recentTickets = const [];
  List<Map<String, dynamic>> _announcements = const [];
  final Set<int> _dismissedAnnouncementIds = <int>{};
  Timer? _liveRefreshTimer;

  static const String _logoAsset = 'icons/logo-fullname.png';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLiveSummary();
    _startLiveRefreshTimer();
  }

  void _startLiveRefreshTimer() {
    _liveRefreshTimer?.cancel();
    _liveRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted && _currentNavIndex == 0) {
          _loadLiveSummary();
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startLiveRefreshTimer();
      if (mounted && _currentNavIndex == 0) {
        _loadLiveSummary();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _liveRefreshTimer?.cancel();
      _liveRefreshTimer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _liveRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logoPrecached) {
      _logoPrecached = true;
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

  Future<void> _loadLiveSummary() async {
    if (mounted) setState(() => _summaryError = false);
    final role = _homeRole(ref.read(authSessionProvider));
    final api = ref.read(apiServiceProvider);

    _loadActiveAnnouncements();

    final session = ref.read(authSessionProvider);
    if (session.token.isNotEmpty) {
      api.getProfile().then((freshProfile) {
        if (!mounted) return;
        ref.read(authSessionProvider.notifier).updateProfile(freshProfile);
      }).catchError((_) {});
    }

    // Khusus Teknisi IT, ringkasan dashboard berasal langsung dari antrean teknisi
    // (tidak perlu memanggil /dashboard umum agar pull-to-refresh menunggu data antrean).
    if (role == _HomeRole.teknisi) {
      await _loadQueueSummary();
      return;
    }

    try {
      final dash = await api.getDashboard(
        userId: session.userId,
        accountName: (session.profile?.name.isNotEmpty ?? false)
            ? session.profile!.name
            : session.displayName,
        accountPhone: session.profile?.noTelepon,
        accountEmail: (session.profile?.email.isNotEmpty ?? false)
            ? session.profile!.email
            : session.email,
        accountUsername: session.username,
      );
      final summary = dash.raw['summary'] as Map<String, dynamic>? ?? {};
      final previews = <_RecentTicketPreview>[];

      void collect(dynamic rawList, String jenis) {
        if (rawList is! List) return;
        for (final entry in rawList) {
          if (entry is! Map) continue;
          final map = Map<String, dynamic>.from(entry);
          final ticketNo = map['ticket_no']?.toString().trim() ?? '';
          if (ticketNo.isEmpty) continue;
          previews.add(
            _RecentTicketPreview(
              ticketNo: ticketNo,
              jenis: jenis,
              judul: (map['kerusakan'] ?? map['permintaan'] ?? 'Tiket IT')
                  .toString(),
              unit: (map['unit_kerja'] ?? '-').toString(),
              tanggal: (map['created_at'] ?? '').toString(),
            ),
          );
        }
      }

      collect(dash.raw['latest_komplains'], 'Komplain');
      collect(dash.raw['latest_permintaans'], 'Permintaan');

      if (!mounted) return;
      setState(() {
        _permintaanTotal = (summary['permintaan_total'] as num?)?.toInt() ?? 0;
        _komplainTotal = (summary['komplain_total'] as num?)?.toInt() ?? 0;
        _recentTickets = previews.take(3).toList();
        _summarySynced = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _summaryError = true);
    }
  }

  Future<void> _loadActiveAnnouncements() async {
    try {
      final list = await ref.read(apiServiceProvider).getActiveAnnouncements();
      if (!mounted) return;
      setState(() => _announcements = list);
    } catch (_) {
      // Abaikan jika offline
    }
  }

  /// Ringkasan antrean teknisi — teknisi tidak melihat ringkasan pengajuan user.
  Future<void> _loadQueueSummary() async {
    if (mounted) setState(() => _queueError = false);
    try {
      final queue = await ref.read(apiServiceProvider).getTechnicianQueue();
      if (!mounted) return;
      final highlights = <Map<String, dynamic>>[
        ...queue.mine,
        ...queue.available,
      ].take(3).toList();
      setState(() {
        _queueAvailable = queue.availableCount;
        _queueActive = queue.activeCount;
        _queuePending = queue.pendingCount;
        _techHighlightTickets = highlights;
        _queueSynced = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _queueError = true);
    }
  }

  Future<void> _toggleOnDutyFromHome(bool nextValue) async {
    if (_isTogglingDuty) return;
    setState(() => _isTogglingDuty = true);
    try {
      await ref.read(apiServiceProvider).toggleAdminOnDuty(isOnDuty: nextValue);
      if (!mounted) return;
      ref.read(authSessionProvider.notifier).setOnDuty(nextValue);
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: nextValue
            ? 'Shift On-Duty aktif — nama Anda otomatis tampil di QR Petugas.'
            : 'Shift On-Duty dinonaktifkan.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal mengubah status bertugas: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isTogglingDuty = false);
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
        _loadLiveSummary();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authSessionProvider, (prev, next) {
      final userChanged = prev?.userId != next.userId ||
          prev?.isTechnician != next.isTechnician ||
          prev?.isAdmin != next.isAdmin ||
          (prev?.isAuthenticated != true && next.isAuthenticated);
      if (userChanged && next.isAuthenticated) {
        Future.microtask(_loadLiveSummary);
      }
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final padding = MediaQuery.paddingOf(context);
    final session = ref.watch(authSessionProvider);
    final role = _homeRole(session);
    final isTeknisiHome = role == _HomeRole.teknisi;
    final isAdminHome = role == _HomeRole.admin;

    // Menu mengikuti peran:
    // - Teknisi: Beranda (Dashboard), Antrean, QR Saya, Riwayat (tanpa menu duplikat)
    // - Admin: Beranda, Panel Admin, Laporan Rating, Status
    // - Pelapor: Beranda, Permintaan, Status, Komplain
    final navItems = isTeknisiHome
        ? const [
            AppGlassNavItem(
              icon: Icons.dashboard_outlined,
              selectedIcon: Icons.dashboard_rounded,
              label: 'Beranda',
            ),
            AppGlassNavItem(
              icon: Icons.engineering_outlined,
              selectedIcon: Icons.engineering_rounded,
              label: 'Antrean',
            ),
            AppGlassNavItem(
              icon: Icons.qr_code_2_rounded,
              selectedIcon: Icons.qr_code_2_rounded,
              label: 'QR Saya',
            ),
            AppGlassNavItem(
              icon: Icons.history_rounded,
              selectedIcon: Icons.history_rounded,
              label: 'Riwayat',
            ),
            AppGlassNavItem(
              icon: Icons.assignment_outlined,
              selectedIcon: Icons.assignment_rounded,
              label: 'Daftar Tiket',
            ),
          ]
        : isAdminHome
            ? const [
                AppGlassNavItem(
                  icon: Icons.dashboard_outlined,
                  selectedIcon: Icons.dashboard_rounded,
                  label: 'Beranda',
                ),
                AppGlassNavItem(
                  icon: Icons.admin_panel_settings_outlined,
                  selectedIcon: Icons.admin_panel_settings_rounded,
                  label: 'Panel Admin',
                ),
                AppGlassNavItem(
                  icon: Icons.pending_actions_outlined,
                  selectedIcon: Icons.pending_actions_rounded,
                  label: 'Status',
                ),
              ]
            : const [
                AppGlassNavItem(
                  icon: Icons.dashboard_outlined,
                  selectedIcon: Icons.dashboard_rounded,
                  label: 'Beranda',
                ),
                AppGlassNavItem(
                  icon: Icons.add_box_outlined,
                  selectedIcon: Icons.add_box_rounded,
                  label: 'Permintaan',
                ),
                AppGlassNavItem(
                  icon: Icons.confirmation_number_outlined,
                  selectedIcon: Icons.confirmation_number_rounded,
                  label: 'Tiket Saya',
                ),
                AppGlassNavItem(
                  icon: Icons.pending_actions_outlined,
                  selectedIcon: Icons.pending_actions_rounded,
                  label: 'Status',
                ),
                AppGlassNavItem(
                  icon: Icons.build_circle_outlined,
                  selectedIcon: Icons.build_circle_rounded,
                  label: 'Komplain',
                ),
              ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: AppGlassNavBar(
        items: navItems,
        currentIndex: _currentNavIndex,
        visible: _isNavVisible,
        onChanged: (index) {
          if (isTeknisiHome && index == 4) {
            _navigateTo(
              AdminDashboardPage(
                adminName: session.displayName.isEmpty
                    ? 'Teknisi IT'
                    : session.displayName,
                initialSection: AdminSection.listPermintaan,
                initialTicketTab: 'semua',
              ),
              index,
            );
            return;
          }
          if (isTeknisiHome || !isAdminHome) {
            LiquidHaptics.selection();
            setState(() {
              _currentNavIndex = index;
              _isNavVisible = true;
            });
            if (index == 0) {
              _loadLiveSummary();
            }
            return;
          }
          switch (index) {
            case 0:
              setState(() => _currentNavIndex = 0);
              _loadLiveSummary();
              break;
            case 1:
              _navigateTo(
                AdminDashboardPage(
                  adminName: session.displayName.isEmpty
                      ? 'Admin IT'
                      : session.displayName,
                ),
                index,
              );
              break;
            case 2:
              _navigateTo(const CekStatusPage(), index);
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
          child: RefreshIndicator(
            onRefresh: _loadLiveSummary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                padding.top + 16,
                20,
                72 + 26 + padding.bottom + 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header bersih: kapsul logo + tombol Keluar kaca (BackdropFilter #1)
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
                                  semanticLabel:
                                      'Logo Kemenkes RSAB Harapan Kita',
                                  errorBuilder: (context, error, stackTrace) {
                                    return const SizedBox(
                                      width: 96,
                                      height: 38,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _AdminShortcut(),
                          // Profil Saya untuk Unit Pelapor & Teknisi (non-Admin)
                          if (!isAdminHome) ...[
                            GlassSurface(
                              variant: GlassSurfaceVariant.frosted,
                              tier: GlassSurfaceTier.simulated,
                              width: 48,
                              height: 48,
                              borderRadius: BorderRadius.circular(24),
                              tooltip: 'Profil Saya',
                              semanticLabel: 'Profil Saya',
                              onTap: () async {
                                LiquidHaptics.tap();
                                final updated = await Navigator.push<UserProfile>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const ProfilePage(),
                                  ),
                                );
                                if (!mounted) return;
                                if (updated != null) {
                                  ref
                                      .read(authSessionProvider.notifier)
                                      .updateProfile(updated);
                                }
                              },
                              child: Center(
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  size: 22,
                                  color: isDark
                                      ? Colors.white
                                      : DashboardV2Tokens.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (session.isAuthenticated) ...[
                            NotificationBellButton(
                              onNewNotification: () {
                                _loadLiveSummary();
                                if (isTeknisiHome && mounted) {
                                  setState(() => _teknisiRefreshTick++);
                                }
                              },
                              onNotificationTap: (notif) {
                                final type = notif['type']?.toString() ?? '';
                                if (isTeknisiHome) {
                                  setState(() {
                                    _teknisiRefreshTick++;
                                    _currentNavIndex =
                                        type == 'ticket_rated' ? 3 : 1;
                                  });
                                  _loadQueueSummary();
                                } else if (!isAdminHome) {
                                  setState(() => _currentNavIndex = 2);
                                }
                              },
                              primaryActionLabelBuilder: (notif) {
                                final type = notif['type']?.toString() ?? '';
                                if (isTeknisiHome) {
                                  return type == 'ticket_rated'
                                      ? 'Buka Riwayat'
                                      : 'Buka Antrean';
                                }
                                if (!isAdminHome) return 'Buka Tiket Saya';
                                return null;
                              },
                              onOpenTicketPage: (notif) {
                                final type = notif['type']?.toString() ?? '';
                                if (isTeknisiHome) {
                                  setState(() {
                                    _currentNavIndex =
                                        type == 'ticket_rated' ? 3 : 1;
                                  });
                                  return;
                                }
                                if (!isAdminHome) {
                                  setState(() => _currentNavIndex = 2);
                                }
                              },
                            ),
                            const SizedBox(width: 8),
                          ],
                          GlassSurface(
                            variant: GlassSurfaceVariant.frosted,
                            tier: GlassSurfaceTier.premium,
                            width: 48,
                            height: 48,
                            borderRadius: BorderRadius.circular(24),
                            tooltip: 'Keluar',
                            semanticLabel: 'Keluar',
                            onTap: () async {
                              LiquidHaptics.tap();
                              final confirmed = await showLogoutConfirmDialog(
                                context,
                              );
                              if (!confirmed || !context.mounted) return;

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

                  // Render in-place untuk semua tab Teknisi & Unit Pelapor agar bottom bar selalu muncul.
                  // Hapus MediaQuery top/bottom padding agar GridView/ListView di dalam tab embedded
                  // tidak mewarisi ruang kosong dari status bar atau floating bottom bar (extendBody: true).
                  if ((isTeknisiHome && _currentNavIndex >= 1 && _currentNavIndex <= 3) ||
                      (!isTeknisiHome && !isAdminHome && _currentNavIndex >= 1 && _currentNavIndex <= 4))
                    MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      removeBottom: true,
                      child: isTeknisiHome
                          ? (_currentNavIndex == 1
                              ? AntreanTeknisiPage(
                                  key: ValueKey('antrean-$_teknisiRefreshTick'),
                                  embedded: true,
                                )
                              : _currentNavIndex == 2
                                  ? const QrPetugasPage(embedded: true)
                                  : RiwayatTeknisiPage(
                                      key: ValueKey(
                                        'riwayat-$_teknisiRefreshTick',
                                      ),
                                      embedded: true,
                                    ))
                          : (_currentNavIndex == 1
                              ? RequestFormPage(
                                  embedded: true,
                                  onSubmitted: (ticketNo) {
                                    if (!mounted) return;
                                    setState(() => _currentNavIndex = 0);
                                    _loadLiveSummary();
                                    showGlassSnackBar(
                                      context,
                                      message:
                                          'Permintaan berhasil dikirim (No. Tiket: $ticketNo).',
                                      backgroundColor: LiquidGlassTokens
                                          .accentGreenAccessible,
                                      icon: Icons.check_circle_rounded,
                                    );
                                  },
                                )
                              : _currentNavIndex == 2
                                  ? const MyTicketsPage(embedded: true)
                                  : _currentNavIndex == 3
                                      ? const CekStatusPage(embedded: true)
                                      : KomplainFormPage(
                                          embedded: true,
                                          onSubmitted: (ticketNo) {
                                            if (!mounted) return;
                                            setState(() => _currentNavIndex = 0);
                                            _loadLiveSummary();
                                            showGlassSnackBar(
                                              context,
                                              message:
                                                  'Komplain berhasil dikirim (No. Tiket: $ticketNo).',
                                              backgroundColor: LiquidGlassTokens
                                                  .accentGreenAccessible,
                                              icon: Icons.check_circle_rounded,
                                            );
                                          },
                                        )),
                    )
                  else ...[
                  // 2. Blok Judul
                  LiquidStaggeredEntrance(
                    index: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTeknisiHome
                              ? 'DASHBOARD TEKNISI IT'
                              : isAdminHome
                                  ? 'DASHBOARD ADMIN IT'
                                  : 'DASHBOARD',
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
                            isTeknisiHome
                                ? 'Halo, ${session.displayName.isEmpty ? "Teknisi IT" : session.displayName}'
                                : 'Portal Layanan IT',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              height: 1.15,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isTeknisiHome
                              ? (session.isOnDuty
                                  ? 'Status: Aktif Bertugas (Nama tampil di QR Sistem)'
                                  : 'Status: Tidak Bertugas • Ketuk QR Saya untuk aktifkan shift')
                              : 'RSAB Harapan Kita',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: DashboardV2Tokens.subheadingText(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Banner Broadcast Gangguan Massal dari Admin IT (jika aktif)
                  ..._announcements
                      .where(
                        (a) => !_dismissedAnnouncementIds.contains(
                          (a['id'] as num?)?.toInt() ?? -1,
                        ),
                      )
                      .take(2)
                      .map((a) {
                    final id = (a['id'] as num?)?.toInt() ?? 0;
                    final sev = a['severity']?.toString() ?? 'info';
                    final Color tone = switch (sev) {
                      'critical' => const Color(0xFFDC2626),
                      'warning' => const Color(0xFFD97706),
                      _ => const Color(0xFF0284C7),
                    };
                    final IconData icon = switch (sev) {
                      'critical' => Icons.error_outline_rounded,
                      'warning' => Icons.warning_amber_rounded,
                      _ => Icons.campaign_outlined,
                    };
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? tone.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: tone.withValues(alpha: 0.55),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tone.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, color: tone, size: 19),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a['title']?.toString() ?? 'Pengumuman IT',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF041434),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  a['message']?.toString() ?? '',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? const Color(0xFFE2E8F0)
                                        : const Color(0xFF334155),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup pengumuman',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: tone,
                            ),
                            onPressed: () {
                              setState(() => _dismissedAnnouncementIds.add(id));
                            },
                          ),
                        ],
                      ),
                    );
                  }),

                  // 3. Hero CTA Utama (tinted BackdropFilter #2)
                  LiquidStaggeredEntrance(
                    index: 1,
                    child: isTeknisiHome
                        ? _buildTechnicianHeroCard(context, session)
                        : GlassSurface(
                      variant: GlassSurfaceVariant.tinted,
                      tier: GlassSurfaceTier.premium,
                      borderRadius: BorderRadius.circular(28),
                      constraints: const BoxConstraints(minHeight: 104),
                      padding: const EdgeInsets.all(18),
                      onTap: () {
                        if (isAdminHome) {
                          _navigateTo(
                            AdminDashboardPage(
                              adminName: session.displayName.isEmpty
                                  ? 'Admin IT'
                                  : session.displayName,
                            ),
                            1,
                          );
                        } else {
                          LiquidHaptics.selection();
                          setState(() {
                            _currentNavIndex = 1;
                            _isNavVisible = true;
                          });
                        }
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
                            child: Icon(
                              isAdminHome
                                  ? Icons.admin_panel_settings_outlined
                                  : Icons.note_add_outlined,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isAdminHome
                                      ? 'Panel Monitoring Admin'
                                      : 'Request Permintaan Baru',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isAdminHome
                                      ? 'Monitoring, master data, dan laporan rating'
                                      : 'Buat dan ajukan permintaan layanan IT baru',
                                  style: const TextStyle(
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

                  const SizedBox(height: 16),

                  // 4. Ringkasan Real-Time & Akses Dashboard Permintaan (non-duplikat)
                  LiquidStaggeredEntrance(
                    index: 2,
                    child: GlassSurface(
                      variant: GlassSurfaceVariant.frosted,
                      tier: GlassSurfaceTier.simulated,
                      borderRadius: BorderRadius.circular(24),
                      constraints: const BoxConstraints(minHeight: 92),
                      padding: const EdgeInsets.all(16),
                      onTap: () {
                        if (isTeknisiHome) {
                          LiquidHaptics.selection();
                          setState(() {
                            _currentNavIndex = 1;
                            _isNavVisible = true;
                          });
                        } else if (isAdminHome) {
                          _navigateTo(
                            AdminDashboardPage(
                              adminName: session.displayName.isEmpty
                                  ? 'Admin IT'
                                  : session.displayName,
                            ),
                            0,
                          );
                        } else {
                          _navigateTo(const DashboardReqPage(), 0);
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.grid_view_rounded,
                                size: 20,
                                color: DashboardV2Tokens.primaryIcon(context),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isTeknisiHome
                                      ? 'Antrean Teknisi'
                                      : isAdminHome
                                          ? 'Dashboard Admin IT'
                                          : 'Dashboard Permintaan',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: DashboardV2Tokens.primaryText(
                                      context,
                                    ),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              if (isTeknisiHome
                                  ? _queueSynced
                                  : _summarySynced)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: LiquidGlassTokens.accentGreen
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'Live',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: LiquidGlassTokens
                                          .accentGreenAccessible,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: DashboardV2Tokens.chevronColor(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _LiveCounterTile(
                                  label: isTeknisiHome ? 'Tersedia' : 'Permintaan IT',
                                  value: isTeknisiHome
                                      ? '$_queueAvailable'
                                      : '$_permintaanTotal',
                                  color: LiquidGlassTokens.primaryBlue,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LiveCounterTile(
                                  label: isTeknisiHome
                                      ? 'Proses / Pending'
                                      : 'Komplain IT',
                                  value: isTeknisiHome
                                      ? '${(_queueActive - _queuePending).clamp(0, _queueActive)} / $_queuePending'
                                      : '$_komplainTotal',
                                  color: LiquidGlassTokens.accentOrange,
                                ),
                              ),
                            ],
                          ),
                          if (isTeknisiHome ? _queueError : _summaryError)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: TextButton.icon(
                                onPressed: isTeknisiHome
                                    ? _loadQueueSummary
                                    : _loadLiveSummary,
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text(
                                  'Gagal memuat ringkasan • Ulangi',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          if (!isTeknisiHome && _recentTickets.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              'Tiket Terbaru',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ..._recentTickets.map(
                              (ticket) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (ticket.jenis == 'Komplain'
                                                ? LiquidGlassTokens.accentOrange
                                                : LiquidGlassTokens.primaryBlue)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '#${ticket.ticketNo}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: ticket.jenis == 'Komplain'
                                              ? LiquidGlassTokens.accentOrange
                                              : DashboardV2Tokens.primaryIcon(
                                                  context,
                                                ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${ticket.judul} • ${ticket.unit}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: DashboardV2Tokens.primaryText(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (!isTeknisiHome && !isAdminHome) ...[
                    const SizedBox(height: 14),
                    LiquidStaggeredEntrance(
                      index: 3,
                      child: GlassSurface(
                        variant: GlassSurfaceVariant.frosted,
                        tier: GlassSurfaceTier.simulated,
                        borderRadius: BorderRadius.circular(20),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        onTap: () {
                          LiquidHaptics.tap();
                          showPublicAplikasiCatalogSheet(
                            context,
                            api: ref.read(apiServiceProvider),
                          );
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: LiquidGlassTokens.kemenkesTurquoise
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.apps_rounded,
                                color: DashboardV2Tokens.primaryIcon(context),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Daftar Aplikasi SIMRS',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: DashboardV2Tokens.primaryText(
                                        context,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lihat tautan portal & buku panduan (Juknis) RSAB',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: DashboardV2Tokens.subtitleText(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: DashboardV2Tokens.chevronColor(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (isTeknisiHome) ...[
                    const SizedBox(height: 14),
                    LiquidStaggeredEntrance(
                      index: 3,
                      child: GlassSurface(
                        variant: GlassSurfaceVariant.frosted,
                        tier: GlassSurfaceTier.simulated,
                        borderRadius: BorderRadius.circular(24),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.bolt_rounded,
                                  size: 19,
                                  color: DashboardV2Tokens.primaryIcon(context),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Tiket Prioritas Saat Ini',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: DashboardV2Tokens.primaryText(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    LiquidHaptics.selection();
                                    setState(() {
                                      _currentNavIndex = 1;
                                      _isNavVisible = true;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  child: const Text('Buka Antrean'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_techHighlightTickets.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 20,
                                      color: LiquidGlassTokens
                                          .accentGreenAccessible,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Semua antrean bersih. Belum ada tiket aktif atau menunggu klaim saat ini.',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: DashboardV2Tokens.subtitleText(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ..._techHighlightTickets.map((ticket) {
                                final no = ticket['ticket_no']?.toString() ?? '-';
                                final title = (ticket['kerusakan'] ??
                                        ticket['permintaan'] ??
                                        'Komplain IT')
                                    .toString();
                                final unit =
                                    ticket['unit_kerja']?.toString() ?? '-';
                                final status =
                                    ticket['status']?.toString() ?? '-';
                                final remaining =
                                    (ticket['remaining_seconds'] as num?)
                                            ?.toInt() ??
                                        0;
                                final expired = ticket['is_expired'] == true;
                                return InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => showTeknisiTicketDetailSheet(
                                    context,
                                    ticket: ticket,
                                    actionBar: SizedBox(
                                      width: double.infinity,
                                      child: FilledButton.icon(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          setState(() {
                                            _currentNavIndex = 1;
                                            _isNavVisible = true;
                                          });
                                        },
                                        style: FilledButton.styleFrom(
                                          minimumSize:
                                              const Size.fromHeight(46),
                                          backgroundColor:
                                              const Color(0xFF00796B),
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.engineering_outlined,
                                          size: 18,
                                        ),
                                        label: const Text(
                                          'Buka di Antrean Teknisi',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.06)
                                          : Colors.white.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.14)
                                            : Colors.white,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '#$no • $unit',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: DashboardV2Tokens
                                                      .primaryIcon(context),
                                                ),
                                              ),
                                            ),
                                            TicketStatusBadge(
                                              status: status,
                                              compact: true,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: DashboardV2Tokens.primaryText(
                                              context,
                                            ),
                                          ),
                                        ),
                                        if (expired || remaining > 0) ...[
                                          const SizedBox(height: 6),
                                          TicketCountdownBadge(
                                            remainingSeconds: remaining,
                                            isExpired: expired,
                                            isPaused:
                                                ticket['is_timer_paused'] ==
                                                    true,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
                  ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  /// Kartu Shift & Aksi Cepat Teknisi (1 kontrol On-Duty live + 1 CTA utama, tanpa duplikasi menu).
  Widget _buildTechnicianHeroCard(BuildContext context, AuthSession session) {
    return GlassSurface(
      variant: GlassSurfaceVariant.tinted,
      tier: GlassSurfaceTier.premium,
      borderRadius: BorderRadius.circular(28),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  session.isOnDuty
                      ? Icons.verified_user_rounded
                      : Icons.person_off_outlined,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status Shift Bertugas',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      session.isOnDuty
                          ? 'On-Duty Aktif • Nama termuat di QR Sistem'
                          : 'Off-Duty • Aktifkan saat mulai piket',
                      style: const TextStyle(
                        fontSize: 12,
                        color: DashboardV2Tokens.tintedSubtitle,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: session.isOnDuty,
                activeThumbColor: Colors.white,
                activeTrackColor: LiquidGlassTokens.webMintEmerald,
                onChanged: _isTogglingDuty ? null : _toggleOnDutyFromHome,
              ),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              LiquidHaptics.selection();
              setState(() {
                _currentNavIndex = 1;
                _isNavVisible = true;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.support_agent_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Jawab Kendala User',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTicketPreview {
  const _RecentTicketPreview({
    required this.ticketNo,
    required this.jenis,
    required this.judul,
    required this.unit,
    required this.tanggal,
  });

  final String ticketNo;
  final String jenis;
  final String judul;
  final String unit;
  final String tanggal;
}

class _LiveCounterTile extends StatelessWidget {
  const _LiveCounterTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.30 : 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Peran beranda. Widget test tanpa ProviderScope tetap memakai tampilan pelapor.
enum _HomeRole { pelapor, teknisi, admin }

AuthSession? _sessionOf(BuildContext context) {
  final hasScope =
      context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
      context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() != null;
  if (!hasScope) return null;
  return ProviderScope.containerOf(context, listen: false).read(authSessionProvider);
}

_HomeRole _homeRole(AuthSession? session) {
  if (session == null) return _HomeRole.pelapor;
  if (session.isAdmin) return _HomeRole.admin;
  if (session.isTechnician) return _HomeRole.teknisi;
  return _HomeRole.pelapor;
}

/// Pintasan Panel Admin — hanya muncul untuk akun Admin IT (role_id > 0).
class _AdminShortcut extends StatelessWidget {
  const _AdminShortcut();

  @override
  Widget build(BuildContext context) {
    final session = _sessionOf(context);
    if (session == null || !session.isAdmin) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.simulated,
        width: 48,
        height: 48,
        borderRadius: BorderRadius.circular(24),
        tooltip: 'Panel Admin',
        semanticLabel: 'Panel Admin',
        onTap: () {
          LiquidHaptics.tap();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminDashboardPage(
                adminName: session.displayName.isEmpty
                    ? 'Admin IT'
                    : session.displayName,
              ),
            ),
          );
        },
        child: Center(
          child: Icon(
            Icons.admin_panel_settings_outlined,
            size: 22,
            color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}
