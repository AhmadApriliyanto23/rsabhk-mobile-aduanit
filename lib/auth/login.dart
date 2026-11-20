import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../admin/admin_dashboard_page.dart';
import '../core/ui/components/components.dart';
import '../core/ui/glass/liquid_glass_surface.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../screens/home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController unitController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  bool _logoPrecached = false;
  bool _isAdminRole = false;

  static const String _logoAsset = 'icons/logo-fullname.png';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_logoPrecached) {
      _logoPrecached = true;
      precacheImage(const AssetImage(_logoAsset), context);
    }
  }

  @override
  void dispose() {
    unitController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    // Simulasi proses autentikasi singkat
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      LiquidHaptics.confirm();
      final username = unitController.text.trim();
      showGlassSnackBar(
        context,
        message: _isAdminRole
            ? 'Selamat datang Admin IT, $username!'
            : 'Selamat datang, $username!',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
        duration: const Duration(seconds: 2),
      );

      // Masuk ke HomePage (User Pemohon) atau AdminDashboardPage (Admin IT)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => _isAdminRole
              ? const AdminDashboardPage()
              : const HomePage(),
        ),
      );
    });
  }

  Widget _buildRoleSwitcher(BuildContext context, bool isDark) {
    final activeIndex = _isAdminRole ? 1 : 0;
    final activeColor = DashboardV2Tokens.primaryIcon(context);
    final inactiveColor = DashboardV2Tokens.subtitleText(context);

    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.90),
          width: 1.0,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: LiquidMotion.duration(
                  context,
                  const Duration(milliseconds: 240),
                ),
                curve: LiquidGlassTokens.springBounceCurve,
                left: activeIndex * tabWidth,
                width: tabWidth,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              Colors.white.withValues(alpha: 0.22),
                              Colors.white.withValues(alpha: 0.10),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.96),
                              Colors.white.withValues(alpha: 0.62),
                            ],
                    ),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.28)
                          : Colors.white,
                      width: 1.0,
                    ),
                    boxShadow: const [DashboardV2Tokens.navActiveShadow],
                  ),
                ),
              ),
              Row(
                children: [
                  _buildRoleTab(
                    label: 'User Pemohon',
                    icon: Icons.person_outline_rounded,
                    selected: !_isAdminRole,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (_isAdminRole) {
                        HapticFeedback.selectionClick();
                        setState(() => _isAdminRole = false);
                      }
                    },
                  ),
                  _buildRoleTab(
                    label: 'Admin IT',
                    icon: Icons.admin_panel_settings_outlined,
                    selected: _isAdminRole,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (!_isAdminRole) {
                        HapticFeedback.selectionClick();
                        setState(() => _isAdminRole = true);
                      }
                    },
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRoleTab({
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required Color inactiveColor,
    required VoidCallback onTap,
  }) {
    final color = selected ? activeColor : inactiveColor;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: SizedBox.expand(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 17, color: color),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Card Utama Login Liquid Glass v2 (1 BackdropFilter aktif)
                  LiquidStaggeredEntrance(
                    index: 0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: GlassCard(
                        quality: GlassQuality.standard,
                        borderRadius: BorderRadius.circular(28),
                        elevation: 4.0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 30,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 1. Kapsul Logo RSAB v2
                              Center(
                                child: RepaintBoundary(
                                  child: Container(
                                    height: 56,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.90),
                                      borderRadius: BorderRadius.circular(28),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.94,
                                        ),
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
                                          semanticLabel:
                                              'Logo Kemenkes RSAB Harapan Kita',
                                          fit: BoxFit.contain,
                                          errorBuilder: (
                                            context,
                                            error,
                                            stackTrace,
                                          ) {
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

                              const SizedBox(height: 22),

                              // Judul & Subjudul Login (Test ident: Masuk ke Sistem)
                              Text(
                                'Masuk ke Sistem',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: DashboardV2Tokens.eyebrow(context),
                                  letterSpacing: 0.8,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Login Admin Permintaan IT',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: DashboardV2Tokens.primaryText(context),
                                    letterSpacing: -0.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Silakan masukkan username dan password Anda',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: DashboardV2Tokens.subtitleText(context),
                                ),
                                textAlign: TextAlign.center,
                              ),

                              const SizedBox(height: 18),

                              // Switch Role: User Pemohon vs Admin IT
                              _buildRoleSwitcher(context, isDark),

                              LiquidAnimatedExpand(
                                show: _isAdminRole,
                                child: Padding(
                                  key: const ValueKey('admin-role-badge'),
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(
                                        alpha: isDark ? 0.18 : 0.10,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.verified_user_outlined,
                                          size: 15,
                                          color: accent,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            'Mode Administrator & Teknisi IT Aktif',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: accent,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // 2. Input Nama Unit (Test ident: Nama Unit)
                              buildLabel('Nama Unit'),
                              GlassTextFormField(
                                controller: unitController,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: _isAdminRole
                                      ? 'Masukkan Username Admin IT'
                                      : 'Masukkan Nama Unit',
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                    size: 20,
                                    color: accent,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Username wajib diisi';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: 18),

                              // 3. Input Password (Test ident: Password)
                              buildLabel('Password'),
                              GlassTextFormField(
                                controller: passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _handleLogin(),
                                decoration: InputDecoration(
                                  hintText: 'Masukkan password',
                                  prefixIcon: Icon(
                                    Icons.lock_outline_rounded,
                                    size: 20,
                                    color: accent,
                                  ),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Tampilkan password'
                                        : 'Sembunyikan password',
                                    icon: AnimatedSwitcher(
                                      duration: LiquidMotion.duration(
                                        context,
                                        LiquidGlassTokens.durationFast,
                                      ),
                                      transitionBuilder: (child, anim) =>
                                          ScaleTransition(
                                        scale: anim,
                                        child: FadeTransition(
                                          opacity: anim,
                                          child: child,
                                        ),
                                      ),
                                      child: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        key: ValueKey(_obscurePassword),
                                        size: 20,
                                        color: DashboardV2Tokens.chevronColor(
                                          context,
                                        ),
                                      ),
                                    ),
                                    onPressed: () {
                                      LiquidHaptics.selection();
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Password wajib diisi';
                                  }
                                  return null;
                                },
                              ),

                              const SizedBox(height: 10),

                              // Ingat Saya & Lupa Password
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Semantics(
                                    checked: _rememberMe,
                                    label: 'Ingat Saya',
                                    child: LiquidTapScale(
                                      child: InkWell(
                                        borderRadius:
                                            LiquidGlassTokens.borderRadiusSm,
                                        onTap: () {
                                          LiquidHaptics.selection();
                                          setState(() {
                                            _rememberMe = !_rememberMe;
                                          });
                                        },
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                ExcludeSemantics(
                                                  child: Checkbox(
                                                    value: _rememberMe,
                                                    activeColor: accent,
                                                    materialTapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                    ),
                                                    onChanged: (val) {
                                                      LiquidHaptics.selection();
                                                      setState(() {
                                                        _rememberMe =
                                                            val ?? false;
                                                      });
                                                    },
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Ingat Saya',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: DashboardV2Tokens
                                                        .subtitleText(context),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  LiquidTapScale(
                                    child: TextButton(
                                      onPressed: () {
                                        LiquidHaptics.tap();
                                        showGlassSnackBar(
                                          context,
                                          message:
                                              'Silakan hubungi administrator IT untuk reset password.',
                                          icon: Icons.info_outline_rounded,
                                        );
                                      },
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        minimumSize: const Size(48, 48),
                                        tapTargetSize:
                                            MaterialTapTargetSize.padded,
                                      ),
                                      child: Text(
                                        'Lupa Password?',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: accent,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              // 4. Tombol Login (Test ident: Masuk ke Akun)
                              GlassButton(
                                onPressed: _handleLogin,
                                isLoading: _isLoading,
                                label: 'Masuk ke Akun',
                                icon: Icons.login_rounded,
                                height: 50,
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Footer
                  LiquidStaggeredEntrance(
                    index: 1,
                    child: Text(
                      'RSAB Harapan Kita © 2026\nSistem Layanan dan Monitoring IT',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? DashboardV2Tokens.chevronDark
                            : DashboardV2Tokens.subheadingText(context),
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: DashboardV2Tokens.subtitleText(context),
        ),
      ),
    );
  }
}
