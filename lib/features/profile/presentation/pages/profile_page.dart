import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/network/api_error_formatter.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/components/profile_dropdown.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/core/utils/display_name_formatter.dart';
import 'package:req_rsab/features/auth/data/auth_repository.dart';

/// Fitur 6: Input Data Diri Sekali di Awal & Edit Profil.
/// Data (nama, jenis pelapor, unit kerja, ruangan, no. telepon, extension)
/// disimpan ke server (`PUT /api/v1/profile`) agar Form Komplain otomatis terisi.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    this.isInitialSetup = false,
  });

  final bool isInitialSetup;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(
      child: _ProfileView(isInitialSetup: isInitialSetup),
    );
  }
}

class _ProfileView extends ConsumerStatefulWidget {
  const _ProfileView({required this.isInitialSetup});

  final bool isInitialSetup;

  @override
  ConsumerState<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends ConsumerState<_ProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _ruanganCtrl = TextEditingController();
  final _teleponCtrl = TextEditingController();
  final _extCtrl = TextEditingController();

  String _jenisPelapor = 'Internal';
  bool _isSaving = false;
  bool _isLoadingProfile = false;
  bool _hasUserEdited = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(authSessionProvider);
    _applyProfileToControllers(
      session.profile,
      fallbackName: session.displayName,
      fallbackEmail: session.email,
    );
    if (session.token.isNotEmpty) {
      _isLoadingProfile = true;
      Future.microtask(_hydrateProfileFromServer);
    }
  }

  void _applyProfileToControllers(
    UserProfile? profile, {
    String fallbackName = '',
    String fallbackEmail = '',
  }) {
    final resolvedName = cleanDisplayName(
      (profile?.name.isNotEmpty ?? false) ? profile!.name : fallbackName,
    );
    final resolvedEmail =
        (profile?.email.isNotEmpty ?? false) ? profile!.email : fallbackEmail;
    _nameCtrl.text = resolvedName;
    _emailCtrl.text = resolvedEmail;
    _jenisPelapor = (profile?.jenisPelapor == 'External') ? 'External' : 'Internal';
    _unitCtrl.text = profile?.unitKerja ?? '';
    _ruanganCtrl.text = profile?.ruangan ?? '';
    _teleponCtrl.text = profile?.noTelepon ?? '';
    _extCtrl.text = profile?.extension ?? '';
  }

  Future<void> _hydrateProfileFromServer() async {
    if (!mounted) return;

    try {
      final remote = await ref.read(apiServiceProvider).getProfile();
      if (!mounted) return;
      final existingJenis =
          ref.read(authSessionProvider).profile?.jenisPelapor ?? _jenisPelapor;
      final merged = UserProfile(
        id: remote.id,
        name: remote.name,
        username: remote.username,
        email: remote.email,
        jenisPelapor: existingJenis == 'External' ? 'External' : 'Internal',
        unitKerja: remote.unitKerja,
        ruangan: remote.ruangan,
        noTelepon: remote.noTelepon,
        extension: remote.extension,
        isOnDuty: remote.isOnDuty,
        profileCompleted: remote.profileCompleted || remote.hasCompleteIdentity,
      );
      ref.read(authSessionProvider.notifier).updateProfile(merged);
      if (_hasUserEdited || _isSaving) {
        setState(() => _isLoadingProfile = false);
        return;
      }
      setState(() {
        final session = ref.read(authSessionProvider);
        _applyProfileToControllers(
          merged,
          fallbackName: session.displayName,
          fallbackEmail: session.email,
        );
        _isLoadingProfile = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _unitCtrl.dispose();
    _ruanganCtrl.dispose();
    _teleponCtrl.dispose();
    _extCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    setState(() => _isSaving = true);

    try {
      final updated = await ref.read(apiServiceProvider).updateProfile(
            name: _nameCtrl.text.trim(),
            jenisPelapor: _jenisPelapor,
            unitKerja: _unitCtrl.text.trim(),
            ruangan: _ruanganCtrl.text.trim(),
            noTelepon: _teleponCtrl.text.trim(),
            extension: _extCtrl.text.trim(),
          );
      if (!mounted) return;
      ref.read(authSessionProvider.notifier).updateProfile(updated);
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Data profil berhasil disimpan. Form komplain akan terisi otomatis.',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.check_circle_rounded,
      );

      if (widget.isInitialSetup) {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          router.go(AppRoutes.home);
          return;
        }
      }
      if (Navigator.canPop(context)) {
        Navigator.pop(context, updated);
      }
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal menyimpan profil: ${formatUserFriendlyError(e)}',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isInitialSetup && _isLoadingProfile) {
      return GlassScaffold(
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return GlassScaffold(
      appBar: GlassAppBar(
        title: Text(
          widget.isInitialSetup ? 'Lengkapi Data Diri' : 'Profil Pelapor',
        ),
        automaticallyImplyLeading: !widget.isInitialSetup,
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
                    widget.isInitialSetup
                        ? 'Isi Sekali di Awal'
                        : 'Ubah Data Profil',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Data ini akan otomatis terisi setiap kali Anda membuat komplain atau permintaan IT tanpa perlu input ulang.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                  if (_isLoadingProfile) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: const LinearProgressIndicator(minHeight: 3),
                    ),
                  ],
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
                  _label('Nama Lengkap Pelapor'),
                  GlassTextFormField(
                    controller: _nameCtrl,
                    onChanged: (_) => _hasUserEdited = true,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Ns. Rina Kusuma',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama pelapor wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label('Email Akun'),
                  GlassTextFormField(
                    controller: _emailCtrl,
                    readOnly: true,
                    enabled: false,
                    decoration: const InputDecoration(
                      hintText: '-',
                      prefixIcon: Icon(Icons.email_outlined),
                      suffixIcon: Icon(Icons.lock_outline_rounded, size: 18),
                      helperText: 'Email terdaftar tidak dapat diubah.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _label(
                    _jenisPelapor == 'External'
                        ? 'Instansi / Unit Asal (Opsional)'
                        : 'Unit Kerja',
                  ),
                  ProfileDropdown(
                    endpoint: 'unit-kerja',
                    label: 'unit kerja',
                    icon: Icons.apartment_rounded,
                    controller: _unitCtrl,
                    optional: _jenisPelapor == 'External',
                    enabled: !_isLoadingProfile && !_isSaving,
                    onChanged: (_) => _hasUserEdited = true,
                  ),
                  const SizedBox(height: 14),
                  _label('Ruangan / Lokasi'),
                  ProfileDropdown(
                    endpoint: 'ruangan',
                    label: 'ruangan',
                    icon: Icons.meeting_room_outlined,
                    controller: _ruanganCtrl,
                    optional: false,
                    enabled: !_isLoadingProfile && !_isSaving,
                    onChanged: (_) => _hasUserEdited = true,
                  ),
                  const SizedBox(height: 14),
                  _label('No. Telepon / WhatsApp'),
                  GlassTextFormField(
                    controller: _teleponCtrl,
                    onChanged: (_) => _hasUserEdited = true,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(13),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 081234567890 (10–13 angka)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) {
                      final trimmed = v?.trim() ?? '';
                      if (trimmed.isEmpty) return 'No. telepon wajib diisi';
                      if (trimmed.length < 10) return 'Minimal 10 angka';
                      if (trimmed.length > 13) return 'Maksimal 13 angka';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _label('No. Extension (Opsional)'),
                  GlassTextFormField(
                    controller: _extCtrl,
                    onChanged: (_) => _hasUserEdited = true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 1204',
                      prefixIcon: Icon(Icons.dialpad_rounded),
                    ),
                    validator: (v) {
                      final text = v?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final parsed = int.tryParse(text);
                      if (parsed == null || parsed < 0) {
                        return 'No. extension harus berupa angka >= 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.save_rounded,
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _saveProfile,
                    label: 'Simpan Profil',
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
