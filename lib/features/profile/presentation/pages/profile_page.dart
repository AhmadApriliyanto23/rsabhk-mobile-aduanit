import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/app/router/app_router.dart';
import 'package:req_rsab/core/ui/components/components.dart';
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
  final _unitCtrl = TextEditingController();
  final _ruanganCtrl = TextEditingController();
  final _teleponCtrl = TextEditingController();
  final _extCtrl = TextEditingController();

  String _jenisPelapor = 'Internal';
  bool _isSaving = false;
  bool _isLoadingProfile = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(authSessionProvider);
    _applyProfileToControllers(session.profile, fallbackName: session.displayName);
    if (session.token.isNotEmpty) {
      _isLoadingProfile = true;
      Future.microtask(_hydrateProfileFromServer);
    }
  }

  void _applyProfileToControllers(
    UserProfile? profile, {
    String fallbackName = '',
  }) {
    final resolvedName = cleanDisplayName(
      (profile?.name.isNotEmpty ?? false) ? profile!.name : fallbackName,
    );
    _nameCtrl.text = resolvedName;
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
      ref.read(authSessionProvider.notifier).updateProfile(remote);
      setState(() {
        _applyProfileToControllers(
          remote,
          fallbackName: ref.read(authSessionProvider).displayName,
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
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Ns. Rina Kusuma',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama pelapor wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _label(
                    _jenisPelapor == 'External'
                        ? 'Instansi / Unit Asal (Opsional)'
                        : 'Unit Kerja',
                  ),
                  if (widget.isInitialSetup)
                    _ProfileDropdown(
                      endpoint: 'unit-kerja',
                      label: 'unit kerja',
                      icon: Icons.apartment_rounded,
                      controller: _unitCtrl,
                      optional: _jenisPelapor == 'External',
                      enabled: !_isLoadingProfile && !_isSaving,
                    )
                  else
                    GlassTextFormField(
                      controller: _unitCtrl,
                      decoration: InputDecoration(
                        hintText: _jenisPelapor == 'External'
                            ? 'Contoh: Vendor / Instansi Luar'
                            : 'Contoh: Instalasi Farmasi / IGD',
                        prefixIcon: const Icon(Icons.apartment_rounded),
                      ),
                      validator: (v) {
                        if (_jenisPelapor == 'External') return null;
                        return (v == null || v.trim().isEmpty)
                            ? 'Unit kerja wajib diisi'
                            : null;
                      },
                    ),
                  const SizedBox(height: 14),
                  _label('Ruangan / Lokasi'),
                  if (widget.isInitialSetup)
                    _ProfileDropdown(
                      endpoint: 'ruangan',
                      label: 'ruangan',
                      icon: Icons.meeting_room_outlined,
                      controller: _ruanganCtrl,
                      optional: false,
                      enabled: !_isLoadingProfile && !_isSaving,
                    )
                  else
                    GlassTextFormField(
                      controller: _ruanganCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Ruang Teratai Lt. 3',
                        prefixIcon: Icon(Icons.meeting_room_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Ruangan / lokasi wajib diisi'
                          : null,
                    ),
                  const SizedBox(height: 14),
                  _label('No. Telepon / WhatsApp'),
                  GlassTextFormField(
                    controller: _teleponCtrl,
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

final _optionsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>((ref, endpoint) async {
  final response = await ref.watch(apiClientProvider).get(endpoint);
  final options = <String, String>{};
  for (final row in response['data'] as List) {
    if (row['is_active'] == false) continue;
    final id = row['id']?.toString().trim() ?? '';
    final name = row['name']?.toString().trim() ?? '';
    if (id.isNotEmpty && name.isNotEmpty) options[id] = name;
  }
  return options;
});

class _ProfileDropdown extends ConsumerWidget {
  const _ProfileDropdown({
    required this.endpoint,
    required this.label,
    required this.icon,
    required this.controller,
    required this.optional,
    required this.enabled,
  });

  final String endpoint;
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final bool optional;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _optionsProvider(endpoint);
    final result = ref.watch(provider);
    final options = result.asData?.value ?? const <String, String>{};
    final current = controller.text;
    final selected = options.containsKey(current)
        ? current
        : options.entries.where((e) => e.value == current).firstOrNull?.key;
    final retry = !result.isLoading && options.isEmpty;
    return DropdownButtonFormField<String>(
      key: ValueKey((endpoint, options, enabled)),
      initialValue: selected,
      isExpanded: true,
      menuMaxHeight: 350,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        hintText: result.isLoading ? 'Memuat $label...' : 'Pilih $label',
        suffixIcon: retry
            ? IconButton(
                tooltip: 'Muat ulang $label',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(provider),
              )
            : null,
        helperText: retry ? 'Daftar $label tidak tersedia. Coba lagi.' : null,
      ),
      items: [
        if (optional && options.isNotEmpty)
          const DropdownMenuItem(value: '', child: Text('Tanpa unit kerja')),
        for (final entry in options.entries)
          DropdownMenuItem(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: enabled ? (id) => controller.text = id ?? '' : null,
      onSaved: (id) => controller.text = id ?? '',
      validator: (id) => optional || options.containsKey(id)
          ? null
          : 'Silakan pilih $label',
    );
  }
}
