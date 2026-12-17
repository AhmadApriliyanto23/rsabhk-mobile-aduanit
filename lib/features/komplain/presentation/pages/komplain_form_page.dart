import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/features/profile/presentation/pages/profile_page.dart';
import 'package:req_rsab/features/qr/presentation/widgets/qr_scanner_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

class KomplainFormPage extends ConsumerStatefulWidget {
  const KomplainFormPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<KomplainFormPage> createState() => _KomplainFormPageState();
}

class _KomplainFormPageState extends ConsumerState<KomplainFormPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController noTeleponController = TextEditingController();
  final TextEditingController extensionController = TextEditingController();
  final TextEditingController unitKerjaController = TextEditingController();
  final TextEditingController ruanganController = TextEditingController();
  final TextEditingController namaPelaporController = TextEditingController();
  final TextEditingController judulKerusakanController =
      TextEditingController();
  final TextEditingController keteranganController = TextEditingController();
  final TextEditingController captchaController = TextEditingController();

  String selectedJenisPelapor = 'Internal';
  String? selectedKategori;
  bool _isLoading = false;
  double _captchaTurns = 0;
  late String currentCaptcha;
  bool _profileAutofilled = false;
  bool _showIdentityFields = true;
  bool _didInitProfile = false;
  ProviderSubscription<AuthSession>? _sessionSub;
  RoomScanResult? _scannedRoom;

  final List<Map<String, dynamic>> daftarKategori = [
    {
      'name': 'Hardware',
      'icon': Icons.desktop_windows_rounded,
      'color': const Color(0xFF0F766E), // Kemenkes Deep Teal (kontras tinggi)
    },
    {
      'name': 'Jaringan',
      'icon': Icons.wifi_tethering_rounded,
      'color': const Color(0xFF0284C7), // Clinical Sky Blue
    },
    {
      'name': 'Software',
      'icon': Icons.laptop_chromebook_rounded,
      'color': const Color(0xFF0E7490), // Clinical Cyan-Teal
    },
    {
      'name': 'Sistem Aplikasi',
      'icon': Icons.apps_rounded,
      'color': const Color(0xFF22D48A), // Web Hijau Mint/Emerald
    },
  ];

  List<String> _smartUnitOptions = const [];
  List<String> _ruanganByUnitOptions = const [];
  List<String> _pegawaiByUnitOptions = const [];
  bool _loadingUnitDependent = false;

  @override
  void initState() {
    super.initState();
    generateCaptcha();
  }

  Future<void> _loadSmartUnits() async {
    try {
      final hasScope =
          context.findAncestorWidgetOfExactType<ProviderScope>() != null ||
              context.findAncestorWidgetOfExactType<
                      UncontrolledProviderScope>() !=
                  null;
      if (!hasScope) return;
      final api = ref.read(apiServiceProvider);
      final units = await api.getMasterUnitKerja();
      if (!mounted) return;
      final names = units
          .map(
            (e) => (e['name'] ?? e['nama'] ?? e['unit_kerja'] ?? '')
                .toString()
                .trim(),
          )
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      setState(() => _smartUnitOptions = names);
      final currentUnit = unitKerjaController.text.trim();
      if (currentUnit.isNotEmpty) {
        _loadUnitDependentOptions(currentUnit);
      }
    } catch (_) {}
  }

  Future<void> _loadUnitDependentOptions(String unit) async {
    final trimmed = unit.trim();
    if (trimmed.isEmpty) return;
    setState(() => _loadingUnitDependent = true);
    try {
      final api = ref.read(apiServiceProvider);
      final results = await Future.wait<List<String>>([
        api.getRuanganByUnit(trimmed).catchError((_) => <String>[]),
        api.getPegawaiByUnit(trimmed).catchError((_) => <String>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _ruanganByUnitOptions = results[0];
        _pegawaiByUnitOptions = results[1];
        _loadingUnitDependent = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingUnitDependent = false);
    }
  }

  Future<String?> _pickOptionSheet(String title, List<String> options) async {
    if (options.isEmpty) return null;
    final searchCtrl = TextEditingController();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? options
              : options.where((o) => o.toLowerCase().contains(q)).toList();
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SizedBox(
                height: 420,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: searchCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Cari...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (_) => setModalState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) => ListTile(
                          dense: true,
                          title: Text(filtered[idx]),
                          onTap: () => Navigator.pop(ctx, filtered[idx]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    searchCtrl.dispose();
    return picked;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitProfile) {
      _didInitProfile = true;
      _bindSessionProfile();
      _loadSmartUnits();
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
              previous?.displayName != next.displayName) {
            setState(() => _applyProfileFromSession(next));
          }
        },
      );
    } catch (_) {}
  }

  void _applyProfileFromSession([AuthSession? explicitSession]) {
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
      if (profile == null) {
        if (namaPelaporController.text.isEmpty &&
            session.displayName.trim().isNotEmpty) {
          namaPelaporController.text = session.displayName.trim();
        }
        return;
      }

      if (profile.isCompleteForAutofill) {
        selectedJenisPelapor = profile.jenisPelapor;
        unitKerjaController.text = profile.unitKerja.isNotEmpty
            ? profile.unitKerja
            : profile.ruangan;
        ruanganController.text = profile.ruangan.isNotEmpty
            ? profile.ruangan
            : profile.unitKerja;
        namaPelaporController.text = profile.name;
        noTeleponController.text = profile.noTelepon;
        extensionController.text = profile.extension;
        _profileAutofilled = true;
        _showIdentityFields = false;
      } else {
        // Profil belum lengkap -> pra-isi bagian yang sudah ada, tetapi tetap tampilkan form
        selectedJenisPelapor = profile.jenisPelapor;
        if (profile.name.isNotEmpty) {
          namaPelaporController.text = profile.name;
        }
        if (profile.unitKerja.isNotEmpty) {
          unitKerjaController.text = profile.unitKerja;
        }
        if (profile.ruangan.isNotEmpty) {
          ruanganController.text = profile.ruangan;
        }
        if (profile.noTelepon.isNotEmpty) {
          noTeleponController.text = profile.noTelepon;
        }
        if (profile.extension.isNotEmpty) {
          extensionController.text = profile.extension;
        }
        _profileAutofilled = false;
        _showIdentityFields = true;
      }
    } catch (_) {}
  }

  Future<void> _openQrScanner() async {
    final picked = await showGlassBottomSheet<RoomScanResult>(
      context: context,
      builder: (_) => const QrOfficerScannerSheet(),
    );
    if (picked != null && mounted) {
      setState(() {
        _scannedRoom = picked;
        // QR hanya membawa lokasi. Jika profil sudah otomatis terisi, jangan
        // timpa data profil yang sedang disembunyikan dari form.
        if (!_profileAutofilled && picked.unitKerja.isNotEmpty) {
          unitKerjaController.text = picked.unitKerja;
        }
        if (!_profileAutofilled && picked.ruangan.isNotEmpty) {
          ruanganController.text = picked.ruangan;
        }
      });
      showGlassSnackBar(
        context,
        message: picked.ruangan.isEmpty
            ? 'Petugas on-duty: ${picked.officerName ?? "menunggu sistem"}'
            : _profileAutofilled
                ? 'QR ${picked.ruangan} terbaca • Lokasi tetap mengikuti profil. '
                    'Petugas: ${picked.officerName ?? "menunggu sistem"}'
                : 'QR ${picked.ruangan} terbaca • Petugas: '
                    '${picked.officerName ?? "menunggu sistem"}',
        backgroundColor: LiquidGlassTokens.accentGreenAccessible,
        icon: Icons.qr_code_scanner_rounded,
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

  @override
  void dispose() {
    _sessionSub?.close();
    noTeleponController.dispose();
    extensionController.dispose();
    unitKerjaController.dispose();
    ruanganController.dispose();
    namaPelaporController.dispose();
    judulKerusakanController.dispose();
    keteranganController.dispose();
    captchaController.dispose();
    super.dispose();
  }

  Future<void> submitForm() async {
    if (selectedKategori == null) {
      showGlassSnackBar(
        context,
        message: 'Silakan pilih kategori komplain terlebih dahulu',
        icon: Icons.info_outline_rounded,
      );
      return;
    }

    if (!_showIdentityFields) {
      final hasLocation = selectedJenisPelapor == 'Internal'
          ? unitKerjaController.text.trim().isNotEmpty
          : ruanganController.text.trim().isNotEmpty;
      if (namaPelaporController.text.trim().isEmpty ||
          noTeleponController.text.trim().isEmpty ||
          !hasLocation) {
        setState(() {
          _profileAutofilled = false;
          _showIdentityFields = true;
        });
        showGlassSnackBar(
          context,
          message:
              'Data diri akun belum lengkap (Unit & No. Telepon wajib terisi). Silakan lengkapi terlebih dahulu.',
          icon: Icons.info_outline_rounded,
        );
        return;
      }
    }

    if (!_formKey.currentState!.validate()) return;

    if (captchaController.text.trim() != currentCaptcha) {
      showGlassSnackBar(
        context,
        message: 'Kode captcha tidak sesuai, silakan coba lagi',
        icon: Icons.error_outline_rounded,
      );
      generateCaptcha();
      captchaController.clear();
      return;
    }

    setState(() => _isLoading = true);

    try {
      final TicketResult result;
      final profile = _profileAutofilled && !_showIdentityFields
          ? ref.read(authSessionProvider).profile
          : null;
      final room = _scannedRoom?.ruangan ??
          profile?.ruangan ?? ruanganController.text.trim();

      if (selectedJenisPelapor == 'Internal') {
        result = await ref.read(apiServiceProvider).submitKomplainInternal(
          unitKerjaInternal: profile?.unitKerja ?? unitKerjaController.text.trim(),
          picInternal: namaPelaporController.text.trim(),
          permintaan: selectedKategori!,
          noTelepon: noTeleponController.text.trim(),
          extension: extensionController.text.trim(),
          ruangan: room,
          qrPayload: _scannedRoom?.qrPayload,
          kerusakan: judulKerusakanController.text.trim(),
          keterangan: keteranganController.text.trim(),
        );
      } else {
        result = await ref.read(apiServiceProvider).submitKomplainEksternal(
          lokasiExternal: profile?.ruangan ?? ruanganController.text.trim(),
          unitExternal: profile?.unitKerja,
          picEksternal: namaPelaporController.text.trim(),
          permintaan: selectedKategori!,
          noTelepon: noTeleponController.text.trim(),
          extension: extensionController.text.trim(),
          ruangan: _scannedRoom?.ruangan,
          qrPayload: _scannedRoom?.qrPayload,
          kerusakan: judulKerusakanController.text.trim(),
          keterangan: keteranganController.text.trim(),
        );
      }

      if (!mounted) return;

      LiquidHaptics.confirm();
      showGlassDialog(
        context: context,
        title: const Text('Berhasil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Komplain IT Anda telah berhasil dikirimkan.',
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
                    'Simpan nomor tiket untuk cek status komplain.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
      generateCaptcha();
      captchaController.clear();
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Header Tinted Glass Card v2 (aktif glass 2/2)
        LiquidStaggeredEntrance(
          index: 0,
          child: GlassCard(
            variant: GlassSurfaceVariant.tinted,
            quality: widget.embedded
                ? GlassQuality.fallback
                : GlassQuality.standard,
            borderRadius: BorderRadius.circular(28),
            padding: const EdgeInsets.all(20),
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
                          Icons.build_outlined,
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
                              'Form Komplain IT',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Laporkan kendala hardware, software, atau jaringan',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: DashboardV2Tokens.tintedSubtitle,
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

              // Card Utama Form Komplain IT (tier simulated v2)
              LiquidStaggeredEntrance(
                index: 1,
                child: GlassCard(
                  quality: GlassQuality.fallback,
                  borderRadius: BorderRadius.circular(24),
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Scan QR Petugas On-Duty / Stiker Ruangan (Fitur 1)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.qr_code_scanner_rounded, color: accent),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _scannedRoom == null
                                          ? 'Scan QR Petugas (Opsional)'
                                          : 'Petugas On-Site: ${_scannedRoom!.officerName ?? "Menunggu Sistem"}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: DashboardV2Tokens.primaryText(context),
                                      ),
                                    ),
                                    Text(
                                      _scannedRoom == null
                                          ? 'Lewati untuk masuk antrean IT, atau scan QR jika teknisi di lokasi'
                                          : 'Tiket otomatis ditugaskan ke petugas ini saat dikirim',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: DashboardV2Tokens.subtitleText(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    onPressed: _openQrScanner,
                                    child: Text(
                                      _scannedRoom == null ? 'Scan QR' : 'Ganti',
                                    ),
                                  ),
                                  if (_scannedRoom != null)
                                    IconButton(
                                      tooltip: 'Lepas QR Petugas',
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      onPressed: () {
                                        LiquidHaptics.selection();
                                        setState(() {
                                          _scannedRoom = null;
                                        });
                                        showGlassSnackBar(
                                          context,
                                          message:
                                              'QR dilepas. Tiket akan masuk ke antrean IT saat dikirim.',
                                          icon: Icons.link_off_rounded,
                                        );
                                      },
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: DashboardV2Tokens.subtitleText(
                                          context,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Ringkasan Profil Otomatis (Fitur 6) jika sudah pernah diisi
                        if (_profileAutofilled && !_showIdentityFields) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7)
                                  .withValues(alpha: isDark ? 0.15 : 0.85),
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
                                          namaPelaporController.text.trim(),
                                          unitKerjaController.text.trim(),
                                        ].where((s) => s.isNotEmpty).join(' • '),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: DashboardV2Tokens.primaryText(context),
                                        ),
                                      ),
                                      Text(
                                        [
                                          ruanganController.text.trim(),
                                          noTeleponController.text.trim(),
                                        ].where((s) => s.isNotEmpty).join(' • '),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          color: DashboardV2Tokens.subtitleText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final updated = await Navigator.push<UserProfile>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const ProfilePage(),
                                      ),
                                    );
                                    if (updated != null && mounted) {
                                      setState(_applyProfileFromSession);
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
                        // 1. Jenis Pelapor
                        buildLabel('Jenis Pelapor'),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            buildRadioOption('Internal'),
                            buildRadioOption('External'),
                          ],
                        ),

                        const SizedBox(height: 14),

                        LiquidAnimatedExpand(
                          show: selectedJenisPelapor == 'Internal',
                          child: Column(
                            key: const ValueKey('internal-unit-field'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              buildLabel('Unit Kerja'),
                              LiquidFocusGlow(
                                child: TextFormField(
                                  controller: unitKerjaController,
                                  decoration: inputDecoration(
                                    'Masukkan unit kerja',
                                  ).copyWith(
                                    suffixIcon: _smartUnitOptions.isNotEmpty
                                        ? IconButton(
                                            tooltip: 'Pilih Unit Kerja (SMART)',
                                            icon: const Icon(
                                              Icons.arrow_drop_down_rounded,
                                            ),
                                            onPressed: () async {
                                              final picked =
                                                  await _pickOptionSheet(
                                                'Pilih Unit Kerja',
                                                _smartUnitOptions,
                                              );
                                              if (picked != null && mounted) {
                                                setState(() {
                                                  unitKerjaController.text =
                                                      picked;
                                                });
                                                _loadUnitDependentOptions(
                                                  picked,
                                                );
                                              }
                                            },
                                          )
                                        : null,
                                  ),
                                  onEditingComplete: () {
                                    _loadUnitDependentOptions(
                                      unitKerjaController.text,
                                    );
                                    FocusScope.of(context).nextFocus();
                                  },
                                  validator: (value) {
                                    if (selectedJenisPelapor == 'Internal' &&
                                        (value == null ||
                                            value.trim().isEmpty)) {
                                      return 'Unit kerja wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),

                        buildLabel('Ruangan'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: ruanganController,
                            decoration: inputDecoration(
                              'Masukkan nama ruangan',
                            ).copyWith(
                              suffixIcon: _loadingUnitDependent
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : (_ruanganByUnitOptions.isNotEmpty
                                      ? IconButton(
                                          tooltip: 'Pilih Ruangan (SMART)',
                                          icon: const Icon(
                                            Icons.arrow_drop_down_rounded,
                                          ),
                                          onPressed: () async {
                                            final picked =
                                                await _pickOptionSheet(
                                              'Pilih Ruangan',
                                              _ruanganByUnitOptions,
                                            );
                                            if (picked != null && mounted) {
                                              setState(() {
                                                ruanganController.text = picked;
                                              });
                                            }
                                          },
                                        )
                                      : null),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Ruangan wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        buildLabel('Nama Pelapor'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: namaPelaporController,
                            decoration: inputDecoration(
                              'Masukkan nama pelapor',
                            ).copyWith(
                              suffixIcon: _pegawaiByUnitOptions.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Pilih Pegawai (SMART)',
                                      icon: const Icon(
                                        Icons.arrow_drop_down_rounded,
                                      ),
                                      onPressed: () async {
                                        final picked = await _pickOptionSheet(
                                          'Pilih Pegawai',
                                          _pegawaiByUnitOptions,
                                        );
                                        if (picked != null && mounted) {
                                          setState(() {
                                            namaPelaporController.text = picked;
                                          });
                                        }
                                      },
                                    )
                                  : null,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Nama pelapor wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),

                        const SizedBox(height: 20),
                        ],

                        // 2. Kategori Komplain
                        buildLabel('Kategori Komplain'),
                        GridView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            mainAxisExtent: 64,
                          ),
                          itemCount: daftarKategori.length,
                          itemBuilder: (context, index) {
                            final item = daftarKategori[index];
                            final isSelected = selectedKategori == item['name'];

                            return LiquidTapScale(
                              child: InkWell(
                                onTap: () {
                                  LiquidHaptics.selection();
                                  setState(() {
                                    selectedKategori = item['name'];
                                  });
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: AnimatedContainer(
                                  duration: LiquidMotion.duration(
                                    context,
                                    LiquidGlassTokens.durationFast,
                                  ),
                                  curve: LiquidGlassTokens.springCurve,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? accent.withValues(
                                            alpha: isDark ? 0.22 : 0.12,
                                          )
                                        : null,
                                    gradient: isSelected
                                        ? null
                                        : LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: isDark
                                                ? [
                                                    Colors.white.withValues(
                                                      alpha: 0.12,
                                                    ),
                                                    Colors.white.withValues(
                                                      alpha: 0.05,
                                                    ),
                                                  ]
                                                : [
                                                    Colors.white.withValues(
                                                      alpha: 0.90,
                                                    ),
                                                    Colors.white.withValues(
                                                      alpha: 0.56,
                                                    ),
                                                  ],
                                          ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? accent
                                          : (isDark
                                              ? Colors.white
                                                  .withValues(alpha: 0.20)
                                              : Colors.white),
                                      width: isSelected ? 1.5 : 1.0,
                                    ),
                                    boxShadow: [
                                      if (isSelected)
                                        BoxShadow(
                                          color: accent.withValues(alpha: 0.16),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        )
                                      else
                                        const BoxShadow(
                                          color: Color.fromRGBO(
                                            30,
                                            70,
                                            150,
                                            0.07,
                                          ),
                                          blurRadius: 8,
                                          offset: Offset(0, 3),
                                        ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Radio<String>(
                                        value: item['name'],
                                        groupValue: selectedKategori,
                                        activeColor: accent,
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        onChanged: (val) {
                                          LiquidHaptics.selection();
                                          setState(() {
                                            selectedKategori = val;
                                          });
                                        },
                                      ),
                                      Icon(
                                        item['icon'],
                                        size: 18,
                                        color:
                                            isSelected ? accent : item['color'],
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          item['name'],
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: isSelected
                                                ? accent
                                                : DashboardV2Tokens.primaryText(
                                                    context,
                                                  ),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        // 3 & 4. No Telepon & Extension (otomatis tersembunyi bila profil sudah lengkap)
                        if (_showIdentityFields) ...[
                        buildLabel('No Telepon'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            key: const ValueKey('complaint-phone'),
                            controller: noTeleponController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(13),
                            ],
                            decoration: inputDecoration('Masukkan nomor telepon aktif'),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Nomor telepon wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: isDark
                                  ? const Color(0xFFFDA4AF)
                                  : const Color(0xFFBE123C),
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Nomor telepon akan digunakan sebagai verifikasi pembatalan komplain dengan memasukkan 4 digit terakhir.',
                                style: TextStyle(
                                  color: isDark
                                      ? const Color(0xFFFDA4AF)
                                      : const Color(0xFFBE123C),
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // 4. Extension
                        buildLabel('Extension'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: extensionController,
                            keyboardType: TextInputType.number,
                            decoration:
                                inputDecoration('Masukkan extension (opsional)'),
                            validator: (value) {
                              // Backend membolehkan extension kosong; jangan
                              // menggagalkan submit karena field tersembunyi.
                              return null;
                            },
                          ),
                        ),

                        const SizedBox(height: 20),
                        ],

                        // 5. Judul Kerusakan
                        buildLabel('Judul Kerusakan'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: judulKerusakanController,
                            decoration: inputDecoration(
                              'Masukkan ringkasan kendala (contoh: Printer macet)',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Judul kerusakan wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Contoh: Komputer tidak menyala, printer macet, atau koneksi internet terputus.',
                          style: TextStyle(
                            color: DashboardV2Tokens.chevronColor(context),
                            fontSize: 11.5,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 6. Keterangan
                        buildLabel('Keterangan'),
                        LiquidFocusGlow(
                          child: TextFormField(
                            controller: keteranganController,
                            minLines: 3,
                            maxLines: 5,
                            decoration: inputDecoration(
                              'Jelaskan detail kendala dan lokasi perangkat',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Keterangan wajib diisi';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sertakan gejala kerusakan atau pesan error yang tampil agar teknisi lebih cepat menangani.',
                          style: TextStyle(
                            color: DashboardV2Tokens.chevronColor(context),
                            fontSize: 11.5,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 7. Captcha
                        LayoutBuilder(
                          builder: (context, constraints) {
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
                                  color: accent.withValues(alpha: 0.28),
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
                                                  color: accent,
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
                                decoration: inputDecoration('Masukkan captcha'),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Wajib diisi';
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

                        // 8. Tombol Submit & Kembali
                        Row(
                          children: [
                            Expanded(
                              child: GlassButton(
                                onPressed: _isLoading ? null : submitForm,
                                isLoading: _isLoading,
                                icon: Icons.send_rounded,
                                label: 'Submit',
                              ),
                            ),
                            if (!widget.embedded) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: GlassButton(
                                  variant: GlassButtonVariant.glass,
                                  onPressed: _isLoading
                                      ? null
                                      : () {
                                          if (Navigator.canPop(context)) {
                                            Navigator.pop(context);
                                          }
                                        },
                                  label: 'Kembali',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );

    if (widget.embedded) {
      return content;
    }

    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Buat Komplain Baru'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: content,
        ),
      ),
    );
  }

  // Widget Radio Jenis Pelapor bergaya pill kaca v2
  Widget buildRadioOption(String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = selectedJenisPelapor == value;
    final accent = DashboardV2Tokens.primaryIcon(context);

    return LiquidTapScale(
      child: InkWell(
        onTap: () {
          LiquidHaptics.selection();
          setState(() {
            selectedJenisPelapor = value;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: LiquidMotion.duration(
            context,
            LiquidGlassTokens.durationFast,
          ),
          curve: LiquidGlassTokens.springCurve,
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.only(left: 4, right: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(alpha: isDark ? 0.20 : 0.11)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white.withValues(alpha: 0.78)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? accent
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.20)
                      : Colors.white),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Radio<String>(
                value: value,
                groupValue: selectedJenisPelapor,
                activeColor: accent,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (val) {
                  if (val != null) {
                    LiquidHaptics.selection();
                    setState(() {
                      selectedJenisPelapor = val;
                    });
                  }
                },
              ),
              const SizedBox(width: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? accent
                      : DashboardV2Tokens.primaryText(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget Label Field dengan Tanda Bintang Merah (*)
  Widget buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: DashboardV2Tokens.subtitleText(context),
          ),
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(
                color: LiquidGlassTokens.accentRed,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration inputDecoration(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(16));
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: DashboardV2Tokens.chevronColor(context),
        fontSize: 14,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      isDense: true,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.78)
          : Colors.white.withValues(alpha: 0.86),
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
      errorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: LiquidGlassTokens.accentRed,
          width: 1,
        ),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: LiquidGlassTokens.accentRed,
          width: 1.6,
        ),
      ),
    );
  }
}
