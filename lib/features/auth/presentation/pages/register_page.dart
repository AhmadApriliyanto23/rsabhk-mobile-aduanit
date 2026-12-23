import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/components/profile_dropdown.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/home/presentation/pages/home_page.dart';
import 'package:req_rsab/services/api_service.dart';

/// Halaman Buat Akun Pengguna / Unit RS dari halaman Login.
/// Data diri & unit langsung tersimpan ke database agar Form Komplain,
/// Form Permintaan, dan QR Code otomatis terisi tanpa input manual ulang.
class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const EnsureProviderScope(child: _RegisterView());
  }
}

class _RegisterView extends ConsumerStatefulWidget {
  const _RegisterView();

  @override
  ConsumerState<_RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends ConsumerState<_RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _ruanganCtrl = TextEditingController();
  final _teleponCtrl = TextEditingController();
  final _extCtrl = TextEditingController();

  String _jenisPelapor = 'Internal';
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _unitCtrl.dispose();
    _ruanganCtrl.dispose();
    _teleponCtrl.dispose();
    _extCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      final user = await ref.read(apiServiceProvider).register(
        name: _nameCtrl.text.trim(),
        username: _usernameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        jenisPelapor: _jenisPelapor,
        unitKerja: _unitCtrl.text.trim(),
        ruangan: _ruanganCtrl.text.trim(),
        noTelepon: _teleponCtrl.text.trim(),
        extension: _extCtrl.text.trim(),
      );
      if (!mounted) return;

      // Persist pilihan jenis pelapor secara lokal karena server 8002 belum
      // menyimpan kolom `jenis_pelapor`.
      try {
        final prefs = await SharedPreferences.getInstance();
        final idPart = user.id > 0
            ? '${user.id}'
            : user.username.trim().toLowerCase();
        await prefs.setString('profile_jenis_pelapor_$idPart', _jenisPelapor);
      } catch (_) {}
      if (!mounted) return;

      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Akun ${user.username} berhasil dibuat! Data form & QR otomatis siap.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );

      final router = GoRouter.maybeOf(context);
      if (router != null) {
        ref.read(authSessionProvider.notifier).signIn(
              username: user.username,
              displayName: user.name,
              isAdmin: user.isAdmin,
              userId: user.id,
              roleId: user.roleId,
              isTeknisi: user.isTeknisi,
              isOnDuty: user.isOnDuty,
              profile: user.profile,
              email: user.email,
              token: user.token,
              expiresAt: user.expiresAt,
              rememberMe: true,
              firebaseCustomToken: user.firebaseCustomToken,
            );
        router.go(AppRoutes.home);
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      String msg = e.message;
      if (e.statusCode == 422 && e.fieldErrors.isNotEmpty) {
        msg = e.fieldErrors.values.expand((v) => v).join('\n');
      }
      showGlassSnackBar(
        context,
        message: msg,
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal membuat akun: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.cloud_off_rounded,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Buat Akun Unit / Pengguna'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: GlassCard(
            quality: GlassQuality.standard,
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Daftar Akun Layanan IT RSAB',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Isi sekali saat pendaftaran — data unit & identitas otomatis terisi di form dan QR Code Anda.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _label('Jenis Pelapor'),
                  Wrap(
                    spacing: 8,
                    children: ['Internal', 'External'].map((type) {
                      return GlassChip(
                        label: type,
                        selected: _jenisPelapor == type,
                        onSelected: (_) => setState(() => _jenisPelapor = type),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  _label('Nama Lengkap / PIC Unit'),
                  GlassTextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Ns. Rina Kusuma',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _label('Username Login'),
                  GlassTextFormField(
                    controller: _usernameCtrl,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(50),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Contoh: farmasi_01 (tanpa spasi)',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                    validator: (v) {
                      final val = v?.trim() ?? '';
                      if (val.length < 3) return 'Username minimal 3 karakter';
                      if (val.length > 50) return 'Username maksimal 50 karakter';
                      if (!RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(val)) {
                        return 'Hanya huruf, angka, titik, _ atau -';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _label('Email Aktif'),
                  GlassTextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(255),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Contoh: farmasi@rsabhk.co.id',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) {
                      final val = v?.trim() ?? '';
                      if (val.isEmpty ||
                          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(val)) {
                        return 'Masukkan email yang valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _label('Unit Kerja'),
                  ProfileDropdown(
                    endpoint: 'unit-kerja',
                    label: 'unit kerja',
                    icon: Icons.apartment_rounded,
                    controller: _unitCtrl,
                    optional: false,
                    enabled: !_isSubmitting,
                  ),
                  const SizedBox(height: 12),
                  _label('Ruangan / Lokasi'),
                  ProfileDropdown(
                    endpoint: 'ruangan',
                    label: 'ruangan',
                    icon: Icons.meeting_room_outlined,
                    controller: _ruanganCtrl,
                    optional: false,
                    enabled: !_isSubmitting,
                  ),
                  const SizedBox(height: 12),
                  _label('No. Telepon / WhatsApp'),
                  GlassTextFormField(
                    controller: _teleponCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(13),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 081234567890 (maks. 13 angka)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) {
                      final val = v?.trim() ?? '';
                      if (val.isEmpty) return 'No. telepon wajib diisi';
                      if (val.length < 8) return 'No. telepon minimal 8 angka';
                      if (val.length > 13) return 'No. telepon maksimal 13 angka';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _label('No. Extension'),
                  GlassTextFormField(
                    controller: _extCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 1204 (isi 0 jika tidak ada)',
                      prefixIcon: Icon(Icons.dialpad_rounded),
                    ),
                    validator: (v) {
                      final text = v?.trim() ?? '';
                      if (text.isEmpty) {
                        return 'No. extension wajib diisi (isi 0 jika tidak ada)';
                      }
                      final numVal = int.tryParse(text);
                      if (numVal == null || numVal < 0) {
                        return 'No. extension harus berupa angka >= 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _label('Password'),
                  GlassTextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      hintText: 'Minimal 8 karakter',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Tampilkan password'
                            : 'Sembunyikan password',
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 8)
                        ? 'Password minimal 8 karakter'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _label('Konfirmasi Password'),
                  GlassTextFormField(
                    controller: _confirmPasswordCtrl,
                    obscureText: _obscurePassword,
                    decoration: const InputDecoration(
                      hintText: 'Ulangi password',
                      prefixIcon: Icon(Icons.lock_reset_rounded),
                    ),
                    validator: (v) => v != _passwordCtrl.text
                        ? 'Konfirmasi password tidak cocok'
                        : null,
                  ),
                  const SizedBox(height: 22),
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.person_add_alt_1_rounded,
                    isLoading: _isSubmitting,
                    onPressed: _isSubmitting ? null : _submitRegister,
                    label: 'Daftar & Masuk',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: DashboardV2Tokens.primaryText(context),
          ),
        ),
      );
}
