import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/glass/liquid_glass_surface.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';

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
  final _unitCtrl = TextEditingController();
  final _ruanganCtrl = TextEditingController();
  final _teleponCtrl = TextEditingController();
  final _extCtrl = TextEditingController();

  String _jenisPelapor = 'Internal';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(authSessionProvider);
    final profile = session.profile;
    _nameCtrl.text = (profile?.name.isNotEmpty ?? false)
        ? profile!.name
        : session.displayName;
    _jenisPelapor = profile?.jenisPelapor ?? 'Internal';
    _unitCtrl.text = profile?.unitKerja ?? '';
    _ruanganCtrl.text = profile?.ruangan ?? '';
    _teleponCtrl.text = profile?.noTelepon ?? '';
    _extCtrl.text = profile?.extension ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _unitCtrl.dispose();
    _ruanganCtrl.dispose();
    _teleponCtrl.dispose();
    _extCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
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
        message: 'Gagal menyimpan profil: $e',
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    'Data ini akan otomatis terisi setiap kali Anda membuat komplain IT.',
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
                  _label('Nama Lengkap Pelapor'),
                  GlassTextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Ns. Rina Kusuma',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama pelapor wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label('Unit Kerja'),
                  GlassTextFormField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Instalasi Farmasi / IGD',
                      prefixIcon: Icon(Icons.apartment_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Unit kerja wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label('Ruangan / Lokasi'),
                  GlassTextFormField(
                    controller: _ruanganCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Ruang Teratai Lt. 3',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Ruangan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label('No. Telepon / WhatsApp'),
                  GlassTextFormField(
                    controller: _teleponCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 081234567890',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (v) {
                      final trimmed = v?.trim() ?? '';
                      if (trimmed.isEmpty) return 'No. telepon wajib diisi';
                      if (trimmed.length < 8) return 'Minimal 8 digit';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _label('No. Extension (Opsional)'),
                  GlassTextFormField(
                    controller: _extCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: 1204',
                      prefixIcon: Icon(Icons.dialpad_rounded),
                    ),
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
