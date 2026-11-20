import 'package:flutter/material.dart';
import '../core/ui/background/liquid_aurora_background.dart';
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
      showGlassSnackBar(
        context,
        message: 'Selamat datang, ${unitController.text.trim()}!',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
        duration: const Duration(seconds: 2),
      );

      // Masuk ke Halaman HomePage (screens/home_page.dart)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const HomePage(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidAuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Card Utama Login Liquid Glass
                  LiquidStaggeredEntrance(
                    index: 0,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: GlassCard(
                      quality: GlassQuality.standard,
                      borderRadius: LiquidGlassTokens.borderRadiusXl,
                      elevation: 4.0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // 1. Logo RSAB
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                    alpha: isDark ? 0.08 : 0.9,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 16,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/icons/logo-fullname.png',
                                  height: 48,
                                  cacheHeight: 144,
                                  semanticLabel: 'Logo RSAB Harapan Kita',
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Image.asset(
                                      'web/icons/logo-fullname.png',
                                      height: 48,
                                      cacheHeight: 144,
                                      semanticLabel: 'Logo RSAB Harapan Kita',
                                      fit: BoxFit.contain,
                                    );
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Judul & Subjudul Login (Test ident: Masuk ke Sistem)
                            Text(
                              'Masuk ke Sistem',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: LiquidGlassTokens.primaryAccent(context),
                                letterSpacing: 0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Login Admin Permintaan IT',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: LiquidGlassTokens.textPrimary(context),
                                letterSpacing: -0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Silakan masukkan username dan password Anda',
                              style: TextStyle(
                                fontSize: 13,
                                color: LiquidGlassTokens.textSecondary(context),
                              ),
                              textAlign: TextAlign.center,
                            ),

                            const SizedBox(height: 28),

                            // 2. Input Nama Unit (Test ident: Nama Unit)
                            buildLabel('Nama Unit'),
                            GlassTextFormField(
                              controller: unitController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                hintText: 'Masukkan Nama Unit',
                                prefixIcon: Icon(
                                  Icons.person_outline,
                                  size: 20,
                                  color: LiquidGlassTokens.primaryBlue,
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
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 20,
                                  color: LiquidGlassTokens.primaryBlue,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Tampilkan password'
                                      : 'Sembunyikan password',
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 20,
                                    color:
                                        LiquidGlassTokens.textMuted(context),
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

                            // Ingat Saya & Lupa Password (Wrap mencegah overflow di skala teks besar + target sentuh >= 48dp)
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Semantics(
                                  checked: _rememberMe,
                                  label: 'Ingat Saya',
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
                                        padding: const EdgeInsets.only(right: 8),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            ExcludeSemantics(
                                              child: Checkbox(
                                                value: _rememberMe,
                                                activeColor: LiquidGlassTokens
                                                    .primaryAccent(context),
                                                materialTapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                onChanged: (val) {
                                                  LiquidHaptics.selection();
                                                  setState(() {
                                                    _rememberMe = val ?? false;
                                                  });
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Ingat Saya',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: LiquidGlassTokens
                                                    .textSecondary(context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                TextButton(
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
                                    tapTargetSize: MaterialTapTargetSize.padded,
                                  ),
                                  child: Text(
                                    'Lupa Password?',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: LiquidGlassTokens.primaryAccent(
                                        context,
                                      ),
                                      fontWeight: FontWeight.w600,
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
                              height: 48,
                              borderRadius: LiquidGlassTokens.borderRadiusMd,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ),

                  const SizedBox(height: 24),

                  // Footer
                  LiquidStaggeredEntrance(
                    index: 1,
                    child: Text(
                      'RSAB Harapan Kita © 2026\nSistem Layanan dan Monitoring IT',
                      style: TextStyle(
                        fontSize: 12,
                        color: LiquidGlassTokens.textMuted(context),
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
          color: LiquidGlassTokens.textSecondary(context),
        ),
      ),
    );
  }
}
