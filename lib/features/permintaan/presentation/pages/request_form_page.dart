import 'dart:math';

import '../../../status/presentation/pages/unit_request_detail.dart';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/profile/presentation/pages/profile_page.dart';
import 'package:req_rsab/services/api_service.dart';

class RequestFormPage extends ConsumerStatefulWidget {
  const RequestFormPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<RequestFormPage> createState() => _RequestFormPageState();
}

class _RequestFormPageState extends ConsumerState<RequestFormPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController namaController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController teleponController = TextEditingController();
  final TextEditingController keteranganController = TextEditingController();
  final TextEditingController unitLainnyaController = TextEditingController();
  final TextEditingController unitDisplayController = TextEditingController();
  final TextEditingController captchaController = TextEditingController();

  String? selectedUnit;
  String? selectedPermintaan;
  String? teleponError;
  late String currentCaptcha;

  List<PlatformFile> selectedFiles = [];
  bool _isLoading = false;
  bool _didInitProfile = false;
  bool _profileAutofilled = false;
  bool _showIdentityFields = true;
  ProviderSubscription<AuthSession>? _sessionSub;
  double _captchaTurns = 0;
  List<String>? _apiUnits;
  List<String>? _apiPermintaan;
  List<String> _pegawaiByUnitOptions = const [];

  List<String> get _availableUnits {
    final source = (_apiUnits ?? const <String>[])
        .map((u) => u.trim())
        .where((u) => u.isNotEmpty)
        .toList();
    if (!source.any((u) => u.toLowerCase() == 'lainnya')) {
      source.add('Lainnya');
    }
    return source;
  }

  final List<String> daftarPermintaan = [
    'Pembuatan Aplikasi Baru',
    'Pengembangan Aplikasi',
    'Permintaan Data',
  ];

  List<String> get _availablePermintaan {
    final apiOptions = _apiPermintaan
        ?.where((option) => option.trim().isNotEmpty)
        .toList();
    return apiOptions == null || apiOptions.isEmpty
        ? daftarPermintaan
        : apiOptions;
  }

  @override
  void initState() {
    super.initState();
    generateCaptcha();
    _loadOptions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitProfile) {
      _didInitProfile = true;
      _bindSessionProfile();
    }
  }

  void _bindSessionProfile() {
    try {
      final hasScope =
          context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
              context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
                  null;
      if (!hasScope) return;
      final container = ProviderScope.containerOf(context, listen: false);
      _applyProfileFromSession(container.read(authSessionProvider));
      _sessionSub ??= container.listen<AuthSession>(
        authSessionProvider,
        (previous, next) {
          if (!mounted) return;
          if (previous?.profile != next.profile ||
              previous?.displayName != next.displayName ||
              previous?.email != next.email) {
            setState(() => _applyProfileFromSession(next, true));
          }
        },
      );
    } catch (_) {}
  }

  void _applyUnitFromProfile(String unitKerja) {
    final cleanUnit = unitKerja.trim();
    if (cleanUnit.isEmpty) return;
    final units = _availableUnits;
    final exact = units.firstWhere(
      (u) => u.toLowerCase() == cleanUnit.toLowerCase(),
      orElse: () => '',
    );
    if (int.tryParse(cleanUnit) != null) {
      selectedUnit = cleanUnit;
      unitDisplayController.text = cleanUnit;
      unitLainnyaController.clear();
    } else if (exact.isNotEmpty) {
      selectedUnit = exact;
      unitDisplayController.text = exact;
      unitLainnyaController.clear();
    } else {
      selectedUnit = 'Lainnya';
      unitDisplayController.text = 'Lainnya';
      unitLainnyaController.text = cleanUnit;
    }
  }

  void _applyProfileFromSession([
    AuthSession? explicitSession,
    bool overwrite = false,
  ]) {
    try {
      AuthSession? resolved = explicitSession;
      if (resolved == null) {
        final hasScope =
            context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
                context.findAncestorWidgetOfExactType<
                        UncontrolledProviderScope>() !=
                    null;
        if (!hasScope) return;
        resolved = ref.read(authSessionProvider);
      }
      final session = resolved;
      if (session == null) return;
      final profile = session.profile;
      final resolvedName = (profile?.name.isNotEmpty ?? false)
          ? profile!.name
          : session.displayName.trim();
      final resolvedEmail = (profile?.email.isNotEmpty ?? false)
          ? profile!.email
          : session.email.trim();
      final resolvedPhone = profile?.noTelepon.trim() ?? '';
      final resolvedUnit = (profile?.unitKerja.isNotEmpty ?? false)
          ? profile!.unitKerja
          : (profile?.ruangan ?? '');

      if ((overwrite || namaController.text.isEmpty) &&
          resolvedName.isNotEmpty) {
        namaController.text = resolvedName;
      }
      if ((overwrite || emailController.text.isEmpty) &&
          resolvedEmail.isNotEmpty) {
        emailController.text = resolvedEmail;
      }
      if ((overwrite || teleponController.text.isEmpty) &&
          resolvedPhone.isNotEmpty) {
        teleponController.text = resolvedPhone;
      }
      if ((overwrite || selectedUnit == null) && resolvedUnit.isNotEmpty) {
        _applyUnitFromProfile(resolvedUnit);
      }

      final canCollapse = profile != null &&
          profile.isCompleteForAutofill &&
          resolvedName.isNotEmpty &&
          resolvedEmail.isNotEmpty &&
          resolvedPhone.length >= 10 &&
          resolvedUnit.isNotEmpty;
      _profileAutofilled = canCollapse;
      _showIdentityFields = !canCollapse;
    } catch (_) {}
  }

  Future<void> _loadOptions() async {
    try {
      final options = await ref.read(apiServiceProvider).getOptions();
      if (!mounted) return;
      setState(() {
        _apiUnits = options.units.isNotEmpty ? options.units : null;
        _apiPermintaan = options.tipes.isNotEmpty ? options.tipes : null;
        if (selectedUnit == 'Lainnya' &&
            unitLainnyaController.text.trim().isNotEmpty) {
          _applyUnitFromProfile(unitLainnyaController.text.trim());
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Pilihan form tidak dapat dimuat: ${e.message}',
        icon: Icons.error_outline_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal memuat pilihan form: $e',
        icon: Icons.cloud_off_rounded,
      );
    }
  }

  void generateCaptcha({bool animate = false}) {
    final random = Random();
    final code = (1000 + random.nextInt(9000)).toString();
    setState(() {
      currentCaptcha = code;
      if (animate) _captchaTurns += 1;
    });
  }

  Future<void> pilihFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg', 'pdf'],
      );

      if (result != null) {
        setState(() {
          selectedFiles.addAll(result.files);
        });
      }
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal memilih file: $e',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  void hapusFile(int index) {
    LiquidHaptics.selection();
    setState(() {
      selectedFiles.removeAt(index);
    });
  }

  Future<void> submitForm() async {
    if (!_showIdentityFields) {
      final hasUnit = selectedUnit != null &&
          (selectedUnit != 'Lainnya' ||
              unitLainnyaController.text.trim().isNotEmpty);
      if (!hasUnit ||
          namaController.text.trim().isEmpty ||
          emailController.text.trim().isEmpty ||
          teleponController.text.trim().length < 10) {
        setState(() {
          _profileAutofilled = false;
          _showIdentityFields = true;
        });
        showGlassSnackBar(
          context,
          message:
              'Data diri akun belum lengkap (Unit, Email, & No. Telepon wajib terisi). Silakan lengkapi terlebih dahulu.',
          icon: Icons.info_outline_rounded,
        );
        return;
      }
    }

    if (!_formKey.currentState!.validate()) return;

    if (selectedPermintaan == null) {
      showGlassSnackBar(
        context,
        message: 'Silakan pilih jenis permintaan',
        icon: Icons.info_outline_rounded,
      );
      return;
    }

    if (selectedUnit == null) {
      showGlassSnackBar(
        context,
        message: 'Silakan pilih unit kerja',
        icon: Icons.info_outline_rounded,
      );
      return;
    }

    if (selectedUnit == 'Lainnya' &&
        unitLainnyaController.text.trim().isEmpty) {
      showGlassSnackBar(
        context,
        message: 'Silakan isi nama unit kerja',
        icon: Icons.info_outline_rounded,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final TicketResult result;

      final api = ref.read(apiServiceProvider);
      final profile = ref.read(authSessionProvider).profile;
      final roomOnly = _profileAutofilled && !_showIdentityFields &&
          profile != null && profile.unitKerja.isEmpty && profile.ruangan.isNotEmpty;
      final unit = roomOnly ? 'Lainnya' : selectedUnit!;
      final other = roomOnly
          ? await api.tickets.roomName(profile.ruangan)
          : unitLainnyaController.text.trim();
      if (!mounted) return;
      if (selectedFiles.isNotEmpty) {
        result = await api.submitPermintaanWithFiles(
          unitKerja: unit,
          unitKerjaLainnya: other.isEmpty ? null : other,
          permintaan: selectedPermintaan!,
          pic: namaController.text.trim(),
          email: emailController.text.trim(),
          noTelpon: teleponController.text.trim(),
          keterangan: keteranganController.text.trim(),
          files: selectedFiles,
        );
      } else {
        result = await api.submitPermintaan(
          unitKerja: unit,
          unitKerjaLainnya: other.isEmpty ? null : other,
          permintaan: selectedPermintaan!,
          pic: namaController.text.trim(),
          email: emailController.text.trim(),
          noTelpon: teleponController.text.trim(),
          keterangan: keteranganController.text.trim(),
        );
      }

      if (!mounted) return;

      LiquidHaptics.confirm();
      showGlassDialog(
        context: context,
        title: const Text('Berhasil'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Permintaan IT Anda telah berhasil dikirimkan.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: LiquidGlassTokens.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: LiquidGlassTokens.primaryBlue.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No. Tiket: ${result.ticketNo}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: LiquidGlassTokens.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Simpan nomor tiket untuk cek status permintaan.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
                  Wrap(children: [
                    TextButton.icon(
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Salin nomor'),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: result.ticketNo));
                        if (mounted) showGlassSnackBar(context, message: 'Nomor tiket disalin.');
                      },
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                      label: const Text('Lihat status'),
                      onPressed: () => showUnitRequest(context, api, {'ticket_no': result.ticketNo}),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        )),
        actions: [
          GlassButton(
            onPressed: () {
              final navigator = Navigator.of(context);
              navigator.pop(true);
              // Kembali ke halaman sebelumnya hanya bila memang ada.
              if (navigator.canPop()) navigator.pop();
            },
            label: 'OK',
          ),
        ],
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      String pesanError = e.message;
      if (e.statusCode == 422 && e.fieldErrors.isNotEmpty) {
        pesanError = e.fieldErrors.entries
            .map((entry) => '${entry.key}: ${entry.value.join(', ')}')
            .join('\n');
      }

      showGlassSnackBar(
        context,
        message: pesanError,
        icon: Icons.error_outline_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal terhubung ke server: $e',
        icon: Icons.cloud_off_rounded,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _sessionSub?.close();
    namaController.dispose();
    emailController.dispose();
    teleponController.dispose();
    keteranganController.dispose();
    unitLainnyaController.dispose();
    unitDisplayController.dispose();
    captchaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formBody = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Tinted Glass Card v2 (aktif glass 2/3)
          LiquidStaggeredEntrance(
            index: 0,
            child: GlassCard(
              variant: GlassSurfaceVariant.tinted,
              quality: widget.embedded
                  ? GlassQuality.fallback
                  : GlassQuality.standard,
              padding: const EdgeInsets.all(20),
              borderRadius: BorderRadius.circular(28),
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
                            children: [
                              Text(
                                'Form Permintaan Layanan IT',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Silakan lengkapi data berikut untuk mengajukan permintaan layanan IT.',
                                style: TextStyle(
                                  color: DashboardV2Tokens.tintedSubtitle,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Form Section Card (tier simulated - v2 frosted)
                LiquidStaggeredEntrance(
                  index: 1,
                  child: GlassCard(
                    quality: GlassQuality.fallback,
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_profileAutofilled && !_showIdentityFields) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7).withValues(
                                alpha: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? 0.15
                                    : 0.85,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: LiquidGlassTokens.accentGreenAccessible
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: LiquidGlassTokens.accentGreenAccessible,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        [
                                          namaController.text.trim(),
                                          selectedUnit == 'Lainnya'
                                              ? unitLainnyaController.text.trim()
                                              : (selectedUnit ?? '').trim(),
                                        ].where((s) => s.isNotEmpty).join(' • '),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: DashboardV2Tokens.primaryText(
                                            context,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        [
                                          emailController.text.trim(),
                                          teleponController.text.trim(),
                                        ].where((s) => s.isNotEmpty).join(' • '),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          color: DashboardV2Tokens.subtitleText(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final updated =
                                        await Navigator.push<UserProfile>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ProfilePage(),
                                      ),
                                    );
                                    if (updated != null && mounted) {
                                      setState(
                                        () => _applyProfileFromSession(
                                          null,
                                          true,
                                        ),
                                      );
                                    } else if (mounted) {
                                      setState(() => _showIdentityFields = true);
                                    }
                                  },
                                  child: const Text('Ubah'),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (_showIdentityFields) ...[
                          // UNIT KERJA
                          buildLabel('Unit Kerja'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: unitDisplayController,
                            readOnly: true,
                            onTap: () async {
                              final picked = await showPilihUnitBottomSheet();
                              if (picked != null) {
                                LiquidHaptics.selection();
                                setState(() {
                                  selectedUnit = picked;
                                  unitDisplayController.text = picked;
                                  if (picked != 'Lainnya') {
                                    unitLainnyaController.clear();
                                  }
                                });
                                if (picked != 'Lainnya') {
                                  ref
                                      .read(apiServiceProvider)
                                      .getPegawaiByUnit(picked)
                                      .then((rows) {
                                    if (!mounted) return;
                                    setState(
                                      () => _pegawaiByUnitOptions = rows,
                                    );
                                  }).catchError((_) {});
                                } else {
                                  setState(
                                    () => _pegawaiByUnitOptions = const [],
                                  );
                                }
                              }
                            },
                            decoration: inputDecoration(
                              'Pilih Unit Kerja',
                              Icons.business_rounded,
                            ).copyWith(
                              suffixIcon: Icon(
                                Icons.arrow_drop_down_rounded,
                                color: DashboardV2Tokens.primaryIcon(context),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Unit kerja wajib dipilih';
                              }
                              return null;
                            },
                          ),
                        ),

                        LiquidAnimatedExpand(
                          show: selectedUnit == 'Lainnya',
                          child: Column(
                            key: const ValueKey('unit-lainnya-field'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 14),
                              buildLabel('Nama Unit Kerja'),
                              LiquidFocusGlow(
                                child: TextFormField(
                                  controller: unitLainnyaController,
                                  decoration: inputDecoration(
                                    'Masukkan nama unit kerja',
                                    Icons.edit_rounded,
                                  ),
                                  validator: (value) {
                                    if (selectedUnit == 'Lainnya' &&
                                        (value == null ||
                                            value.trim().isEmpty)) {
                                      return 'Nama unit kerja wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),
                        ],

                        // JENIS PERMINTAAN (DropdownButtonFormField required by widget tests)
                        buildLabel('Jenis Permintaan'),
                        LiquidFocusGlow(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedPermintaan,
                            isExpanded: true,
                            decoration: inputDecoration(
                              'Pilih Jenis Permintaan',
                              Icons.assignment_outlined,
                            ),
                            items: _availablePermintaan
                                .map(
                                  (permintaan) => DropdownMenuItem<String>(
                                    value: permintaan,
                                    child: Text(
                                      permintaan,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: DashboardV2Tokens.primaryText(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              LiquidHaptics.selection();
                              setState(() {
                                selectedPermintaan = value;
                              });
                            },
                          ),
                        ),

                        if (_showIdentityFields) ...[
                          const SizedBox(height: 18),

                          // NAMA PENGUSUL
                          buildLabel('Nama Pengusul'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: namaController,
                            decoration: inputDecoration(
                              'Masukkan nama lengkap',
                              Icons.person_rounded,
                            ).copyWith(
                              suffixIcon: _pegawaiByUnitOptions.isNotEmpty
                                  ? PopupMenuButton<String>(
                                      tooltip: 'Pilih Pegawai (SMART)',
                                      icon: const Icon(
                                        Icons.arrow_drop_down_rounded,
                                      ),
                                      onSelected: (name) {
                                        setState(
                                          () => namaController.text = name,
                                        );
                                      },
                                      itemBuilder: (_) => _pegawaiByUnitOptions
                                          .take(40)
                                          .map(
                                            (name) => PopupMenuItem<String>(
                                              value: name,
                                              child: Text(
                                                name,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    )
                                  : null,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Nama pengusul wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),

                        const SizedBox(height: 18),

                        // EMAIL
                        buildLabel('Email'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: inputDecoration(
                              'Masukkan email aktif',
                              Icons.email_rounded,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Email wajib diisi';
                              }
                              if (!RegExp(r'^[\w.-]+@[\w.-]+\.\w+$')
                                  .hasMatch(value.trim())) {
                                return 'Format email tidak valid';
                              }
                              return null;
                            },
                          ),
                        ),

                        const SizedBox(height: 18),

                        // NOMOR TELEPON
                        buildLabel('No. Telepon'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: teleponController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(13),
                            ],
                            decoration: inputDecoration(
                              'Masukkan nomor telepon (maks. 13 angka)',
                              Icons.phone_rounded,
                            ).copyWith(errorText: teleponError),
                            onChanged: (value) {
                              setState(() {
                                teleponError = null;
                              });
                            },
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Nomor telepon wajib diisi';
                              }
                              if (value.length < 10) {
                                return 'Nomor telepon minimal 10 angka';
                              }
                              if (value.length > 13) {
                                return 'Nomor telepon maksimal 13 angka';
                              }
                              return null;
                            },
                          ),
                        ),
                        ],

                        const SizedBox(height: 18),

                        // KETERANGAN
                        buildLabel('Keterangan'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: keteranganController,
                            maxLines: 4,
                            maxLength: 500,
                            decoration: inputDecoration(
                              'Jelaskan detail permintaan Anda',
                              Icons.description_rounded,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Keterangan wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Card Lampiran File (tier simulated - v2 frosted)
                LiquidStaggeredEntrance(
                  index: 2,
                  child: GlassCard(
                    quality: GlassQuality.fallback,
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildLabel('Lampiran Pendukung'),
                        Text(
                          'Format file: PNG, JPG, JPEG, PDF. Maksimal 5 MB per file.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                        const SizedBox(height: 14),
                        GlassButton(
                          variant: GlassButtonVariant.glass,
                          onPressed: pilihFile,
                          icon: Icons.upload_file_rounded,
                          label: 'Pilih File',
                        ),
                        if (selectedFiles.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          ...List.generate(selectedFiles.length, (index) {
                            final file = selectedFiles[index];
                            final isDark =
                                Theme.of(context).brightness == Brightness.dark;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.white)
                                    .withValues(alpha: isDark ? 0.08 : 0.72),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: (isDark ? Colors.white : Colors.white)
                                      .withValues(alpha: isDark ? 0.16 : 0.90),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.insert_drive_file_rounded,
                                    color: DashboardV2Tokens.primaryIcon(
                                      context,
                                    ),
                                    size: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          file.name,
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
                                        const SizedBox(height: 2),
                                        Text(
                                          'File lampiran',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color:
                                                DashboardV2Tokens.chevronColor(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus lampiran',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: LiquidGlassTokens.accentRed,
                                      size: 20,
                                    ),
                                    onPressed: () => hapusFile(index),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Card Captcha & Actions (aktif glass 3/3)
                LiquidStaggeredEntrance(
                  index: 3,
                  child: GlassCard(
                    quality: GlassQuality.standard,
                    padding: const EdgeInsets.all(20),
                    borderRadius: BorderRadius.circular(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildLabel('Captcha'),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isDark =
                                Theme.of(context).brightness == Brightness.dark;
                            final largeText =
                                MediaQuery.textScalerOf(context).scale(14) > 18;
                            final captchaDisplay = Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.only(left: 14, right: 4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF131A29)
                                        .withValues(alpha: 0.78)
                                    : Colors.white.withValues(alpha: 0.84),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: DashboardV2Tokens.primaryIcon(context)
                                      .withValues(alpha: 0.28),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        currentCaptcha.split('').join(' '),
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          fontStyle: FontStyle.italic,
                                          letterSpacing: 2,
                                          color: DashboardV2Tokens.primaryText(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Semantics(
                                    button: true,
                                    label: 'Muat ulang captcha',
                                    child: Tooltip(
                                      message: 'Muat ulang captcha',
                                      child: LiquidTapScale(
                                        pressedScale: 0.90,
                                        child: InkWell(
                                          onTap: () {
                                            LiquidHaptics.selection();
                                            generateCaptcha(animate: true);
                                          },
                                          borderRadius:
                                              BorderRadius.circular(24),
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minWidth: 48,
                                              minHeight: 48,
                                            ),
                                            child: Center(
                                              child: AnimatedRotation(
                                                turns: _captchaTurns,
                                                duration: LiquidMotion.duration(
                                                  context,
                                                  LiquidGlassTokens
                                                      .durationSpring,
                                                ),
                                                curve: LiquidGlassTokens
                                                    .springCurve,
                                                child: Icon(
                                                  Icons.refresh_rounded,
                                                  size: 18,
                                                  color: DashboardV2Tokens
                                                      .primaryIcon(context),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );

                            final captchaField = LiquidFocusGlow(
                              child: TextFormField(
                                controller: captchaController,
                                keyboardType: TextInputType.number,
                                decoration: inputDecoration(
                                  'Masukkan captcha',
                                  Icons.security_rounded,
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Captcha wajib diisi';
                                  }
                                  if (value.trim() != currentCaptcha) {
                                    return 'Captcha tidak sesuai';
                                  }
                                  return null;
                                },
                              ),
                            );

                            if (constraints.maxWidth < 300 || largeText) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: captchaDisplay,
                                  ),
                                  const SizedBox(height: 12),
                                  captchaField,
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                captchaDisplay,
                                const SizedBox(width: 10),
                                Expanded(child: captchaField),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // Submit Button
                        GlassButton(
                          onPressed: _isLoading ? null : submitForm,
                          isLoading: _isLoading,
                          icon: Icons.send_rounded,
                          label: 'Kirim Permintaan',
                        ),

                        if (!widget.embedded) ...[
                          const SizedBox(height: 12),

                          // Kembali Button
                          GlassButton(
                            variant: GlassButtonVariant.glass,
                            onPressed: () => Navigator.pop(context),
                            label: 'Kembali',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          );

    if (widget.embedded) {
      return formBody;
    }

    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Request Permintaan Baru'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: formBody,
        ),
      ),
    );
  }

  Widget buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: DashboardV2Tokens.subtitleText(context),
          letterSpacing: -0.1,
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(16));
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: DashboardV2Tokens.chevronColor(context),
        fontSize: 14,
      ),
      prefixIcon: Icon(
        icon,
        size: 20,
        color: DashboardV2Tokens.primaryIcon(context),
      ),
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.86),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.22)
              : DashboardV2Tokens.textPrimary.withValues(alpha: 0.14),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: DashboardV2Tokens.primaryIcon(context),
          width: 1.6,
        ),
      ),
    );
  }

  Future<String?> showPilihUnitBottomSheet() {
    return showGlassBottomSheet<String>(
      context: context,
      builder: (context) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final accent = DashboardV2Tokens.primaryIcon(context);
            final filteredList = _availableUnits.where((unit) {
              return unit.toLowerCase().contains(query.toLowerCase());
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pilih Unit Kerja',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        icon: Icon(
                          Icons.close_rounded,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: LiquidFocusGlow(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Cari nama unit kerja...',
                        hintStyle: TextStyle(
                          color: DashboardV2Tokens.chevronColor(context),
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: accent,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF131A29).withValues(alpha: 0.78)
                            : Colors.white.withValues(alpha: 0.86),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.22)
                                : DashboardV2Tokens.textPrimary
                                    .withValues(alpha: 0.14),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.22)
                                : DashboardV2Tokens.textPrimary
                                    .withValues(alpha: 0.14),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: accent, width: 1.6),
                        ),
                      ),
                      onChanged: (val) {
                        setModalState(() {
                          query = val;
                        });
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: filteredList.isEmpty
                      ? Center(
                          child: Text(
                            'Unit kerja tidak ditemukan',
                            style: TextStyle(
                              color: DashboardV2Tokens.subtitleText(context),
                              fontSize: 13,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          itemCount: filteredList.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            color: (isDark
                                    ? Colors.white
                                    : DashboardV2Tokens.textPrimary)
                                .withValues(alpha: 0.08),
                          ),
                          itemBuilder: (context, index) {
                            final unit = filteredList[index];
                            final isSelected = selectedUnit == unit;

                            return RepaintBoundary(
                              child: ListTile(
                                minTileHeight: 52,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                tileColor: isSelected
                                    ? accent.withValues(alpha: 0.12)
                                    : null,
                                title: Text(
                                  unit,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? accent
                                        : DashboardV2Tokens.primaryText(
                                            context,
                                          ),
                                  ),
                                ),
                                trailing: isSelected
                                    ? Icon(
                                        Icons.check_circle_rounded,
                                        color: accent,
                                        size: 20,
                                      )
                                    : null,
                                onTap: () => Navigator.pop(context, unit),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
