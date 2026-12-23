import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static String _jenisPrefKeyFor(int userId, String username) {
    final idPart = userId > 0
        ? '$userId'
        : (username.trim().isNotEmpty
            ? username.trim().toLowerCase()
            : 'default');
    return 'profile_jenis_pelapor_$idPart';
  }

  Future<String?> _readSavedJenisPelapor(
    AuthSession session, {
    int? profileId,
    String? profileUsername,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final effectiveId =
          (profileId != null && profileId > 0) ? profileId : session.userId;
      final effectiveUsername = (profileUsername?.trim().isNotEmpty ?? false)
          ? profileUsername!.trim()
          : session.username;
      final candidates = <String>{
        if (effectiveId > 0) _jenisPrefKeyFor(effectiveId, ''),
        if (effectiveUsername.isNotEmpty)
          _jenisPrefKeyFor(0, effectiveUsername),
        _jenisPrefKeyFor(session.userId, session.username),
      };
      for (final key in candidates) {
        final val = prefs.getString(key);
        if (val == 'External' || val == 'Internal') return val;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _persistJenisPelapor(
    AuthSession session,
    String jenis, {
    int? profileId,
    String? profileUsername,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final effectiveId =
          (profileId != null && profileId > 0) ? profileId : session.userId;
      final effectiveUsername = (profileUsername?.trim().isNotEmpty ?? false)
          ? profileUsername!.trim()
          : session.username;
      if (effectiveId > 0) {
        await prefs.setString(_jenisPrefKeyFor(effectiveId, ''), jenis);
      }
      if (effectiveUsername.isNotEmpty) {
        await prefs.setString(_jenisPrefKeyFor(0, effectiveUsername), jenis);
      }
      await prefs.setString(
        _jenisPrefKeyFor(session.userId, session.username),
        jenis,
      );
    } catch (_) {}
  }

  Future<void> _hydrateProfileFromServer() async {
    if (!mounted) return;

    try {
      final sessionBefore = ref.read(authSessionProvider);
      final remote = await ref.read(apiServiceProvider).getProfile();
      if (!mounted) return;
      final savedJenis = await _readSavedJenisPelapor(
        sessionBefore,
        profileId: remote.id,
        profileUsername: remote.username,
      );
      if (!mounted) return;
      // Server 8002 belum menyimpan field `jenis_pelapor`, sehingga prioritasnya:
      // 1) nilai yang sudah dipersist lokal untuk akun ini,
      // 2) nilai dari sesi/profil yang sedang aktif,
      // 3) default `Internal`.
      final resolvedJenis = savedJenis ??
          (sessionBefore.profile?.jenisPelapor == 'External'
              ? 'External'
              : (remote.jenisPelapor == 'External'
                  ? 'External'
                  : _jenisPelapor));
      final merged = UserProfile(
        id: remote.id,
        name: remote.name,
        username: remote.username,
        email: remote.email,
        jenisPelapor: resolvedJenis == 'External' ? 'External' : 'Internal',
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
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      final session = ref.read(authSessionProvider);
      final updated = await ref.read(apiServiceProvider).updateProfile(
            name: _nameCtrl.text.trim(),
            jenisPelapor: _jenisPelapor,
            unitKerja: _unitCtrl.text.trim(),
            ruangan: _ruanganCtrl.text.trim(),
            noTelepon: _teleponCtrl.text.trim(),
            extension: _extCtrl.text.trim(),
          );
      if (!mounted) return;
      final persistedProfile = UserProfile(
        id: updated.id,
        name: updated.name,
        username: updated.username,
        email: updated.email,
        jenisPelapor: _jenisPelapor == 'External' ? 'External' : 'Internal',
        unitKerja: updated.unitKerja,
        ruangan: updated.ruangan,
        noTelepon: updated.noTelepon,
        extension: updated.extension,
        isOnDuty: updated.isOnDuty,
        profileCompleted: updated.profileCompleted || updated.hasCompleteIdentity,
      );
      await _persistJenisPelapor(
        session,
        persistedProfile.jenisPelapor,
        profileId: persistedProfile.id,
        profileUsername: persistedProfile.username,
      );
      if (!mounted) return;
      ref.read(authSessionProvider.notifier).updateProfile(persistedProfile);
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
        Navigator.pop(context, persistedProfile);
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
                        onSelected: (_) => setState(() {
                          _hasUserEdited = true;
                          _jenisPelapor = type;
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  _label('Nama Lengkap Pelapor'),
                  GlassTextFormField(
                    controller: _nameCtrl,
                    onChanged: (_) => _hasUserEdited = true,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(255),
                    ],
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
