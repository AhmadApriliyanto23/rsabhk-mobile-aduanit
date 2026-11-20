import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/ui/components/components.dart';
import '../core/ui/glass/liquid_glass_surface.dart';
import '../core/ui/shell/glass_app_bar.dart';
import '../core/ui/shell/glass_scaffold.dart';
import '../core/ui/tokens/liquid_glass_tokens.dart';
import '../services/api_service.dart';

class KomplainFormPage extends StatefulWidget {
  const KomplainFormPage({super.key});

  @override
  State<KomplainFormPage> createState() => _KomplainFormPageState();
}

class _KomplainFormPageState extends State<KomplainFormPage> {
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

  final List<Map<String, dynamic>> daftarKategori = [
    {
      'name': 'Hardware',
      'icon': Icons.desktop_windows_rounded,
      'color': const Color(0xFF0284C7),
    },
    {
      'name': 'Jaringan',
      'icon': Icons.wifi_tethering_rounded,
      'color': const Color(0xFF0D9488),
    },
    {
      'name': 'Software',
      'icon': Icons.laptop_chromebook_rounded,
      'color': const Color(0xFF6366F1),
    },
    {
      'name': 'Sistem Aplikasi',
      'icon': Icons.apps_rounded,
      'color': const Color(0xFFD97706),
    },
  ];

  @override
  void initState() {
    super.initState();
    generateCaptcha();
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

      if (selectedJenisPelapor == 'Internal') {
        result = await ApiService.instance.submitKomplainInternal(
          unitKerjaInternal: unitKerjaController.text.trim(),
          picInternal: namaPelaporController.text.trim(),
          permintaan: selectedKategori!,
          noTelepon: noTeleponController.text.trim(),
          kerusakan: judulKerusakanController.text.trim(),
          keterangan: keteranganController.text.trim(),
        );
      } else {
        result = await ApiService.instance.submitKomplainEksternal(
          lokasiExternal: ruanganController.text.trim(),
          picEksternal: namaPelaporController.text.trim(),
          permintaan: selectedKategori!,
          noTelepon: noTeleponController.text.trim(),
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
              Navigator.pop(context);
              Navigator.pop(context);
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
    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Buat Komplain Baru'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card Utama Form Komplain IT (permukaan solid untuk form padat)
              LiquidStaggeredEntrance(
                index: 0,
                child: GlassCard(
                  quality: GlassQuality.fallback,
                  borderRadius: LiquidGlassTokens.borderRadiusXl,
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Judul Form
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: LiquidGlassTokens.primaryBlue
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.support_agent_rounded,
                                color: LiquidGlassTokens.primaryAccent(context),
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Form Komplain IT',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Laporkan kendala hardware, software, atau jaringan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: LiquidGlassTokens.textSecondary(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),

                        // 1. Jenis Pelapor
                        buildLabel('Jenis Pelapor'),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            buildRadioOption('Internal'),
                            buildRadioOption('External'),
                          ],
                        ),

                        const SizedBox(height: 12),

                        LiquidAnimatedExpand(
                          show: selectedJenisPelapor == 'Internal',
                          child: Column(
                            key: const ValueKey('internal-unit-field'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              buildLabel('Unit Kerja'),
                              TextFormField(
                                controller: unitKerjaController,
                                decoration:
                                    inputDecoration('Masukkan unit kerja'),
                                validator: (value) {
                                  if (selectedJenisPelapor == 'Internal' &&
                                      (value == null || value.trim().isEmpty)) {
                                    return 'Unit kerja wajib diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),

                        buildLabel('Ruangan'),
                        TextFormField(
                          controller: ruanganController,
                          decoration: inputDecoration('Masukkan nama ruangan'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Ruangan wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        buildLabel('Nama Pelapor'),
                        TextFormField(
                          controller: namaPelaporController,
                          decoration: inputDecoration('Masukkan nama pelapor'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama pelapor wajib diisi';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 20),

                        // 2. Kategori Komplain
                        buildLabel('Kategori Komplain'),
                        GridView.builder(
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
                            final accent =
                                LiquidGlassTokens.primaryAccent(context);

                            return InkWell(
                              onTap: () {
                                LiquidHaptics.selection();
                                setState(() {
                                  selectedKategori = item['name'];
                                });
                              },
                              borderRadius: BorderRadius.circular(14),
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
                                      ? LiquidGlassTokens.primaryBlue
                                          .withValues(alpha: 0.12)
                                      : Theme.of(context)
                                          .colorScheme
                                          .surface
                                          .withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? accent
                                        : Theme.of(context)
                                            .dividerColor
                                            .withValues(alpha: 0.16),
                                    width: isSelected ? 1.5 : 1,
                                  ),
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
                                      color: isSelected ? accent : item['color'],
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        item['name'],
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? accent
                                              : LiquidGlassTokens.textPrimary(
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
                            );
                          },
                        ),

                        const SizedBox(height: 20),

                        // 3. No Telepon
                        buildLabel('No Telepon'),
                        TextFormField(
                          key: const ValueKey('complaint-phone'),
                          controller: noTeleponController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(13),
                          ],
                          decoration: inputDecoration('Masukkan no HP'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nomor telepon wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                color: Color(0xFFBE123C), size: 14),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Nomor telepon akan digunakan sebagai verifikasi pembatalan komplain dengan memasukkan 4 digit terakhir.',
                                style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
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
                        TextFormField(
                          controller: extensionController,
                          keyboardType: TextInputType.number,
                          decoration: inputDecoration('masukan extension'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Extension wajib diisi';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 20),

                        // 5. Judul kerusakan
                        buildLabel('Judul kerusakan'),
                        TextFormField(
                          controller: judulKerusakanController,
                          decoration: inputDecoration('masukan judul kerusakan'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Judul kerusakan wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Contoh: Komputer, Printer, Jaringan internet, Monitor, dan lain-lain.',
                          style: TextStyle(
                            color: LiquidGlassTokens.textMuted(context),
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 6. Keterangan
                        buildLabel('Keterangan'),
                        TextFormField(
                          controller: keteranganController,
                          minLines: 3,
                          maxLines: 5,
                          decoration: inputDecoration('Masukkan Keterangan'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Keterangan wajib diisi';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Contoh: Komputer tidak dapat menyala, Printer tidak bisa mencetak, Jaringan internet lambat, Monitor berkedip, dan lain-lain.',
                          style: TextStyle(
                            color: LiquidGlassTokens.textMuted(context),
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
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
                                color: LiquidGlassTokens.primaryBlue
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: LiquidGlassTokens.primaryBlue
                                      .withValues(alpha: 0.25),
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
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          fontStyle: FontStyle.italic,
                                          letterSpacing: 2,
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
                                      child: InkWell(
                                        onTap: () {
                                          LiquidHaptics.selection();
                                          generateCaptcha(animate: true);
                                        },
                                        borderRadius: BorderRadius.circular(24),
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
                                                LiquidGlassTokens.durationSpring,
                                              ),
                                              curve:
                                                  LiquidGlassTokens.springCurve,
                                              child: Icon(
                                                Icons.refresh_rounded,
                                                size: 18,
                                                color: LiquidGlassTokens
                                                    .primaryAccent(context),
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

                            final captchaField = TextFormField(
                              controller: captchaController,
                              keyboardType: TextInputType.number,
                              decoration: inputDecoration('Masukkan captcha'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Wajib diisi';
                                }
                                return null;
                              },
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
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget Radio Jenis Pelapor
  Widget buildRadioOption(String value) {
    return InkWell(
      onTap: () {
        LiquidHaptics.selection();
        setState(() {
          selectedJenisPelapor = value;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Radio<String>(
                value: value,
                groupValue: selectedJenisPelapor,
                activeColor: LiquidGlassTokens.primaryAccent(context),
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
              const SizedBox(width: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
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
            color: LiquidGlassTokens.textPrimary(context),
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
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: LiquidGlassTokens.textMuted(context),
        fontSize: 14,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      isDense: true,
      filled: true,
      fillColor: isDark
          ? const Color(0xFF131A29).withValues(alpha: 0.72)
          : Colors.white.withValues(alpha: 0.90),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: (isDark ? Colors.white : const Color(0xFF64748B))
              .withValues(alpha: isDark ? 0.22 : 0.30),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: (isDark ? Colors.white : const Color(0xFF64748B))
              .withValues(alpha: isDark ? 0.22 : 0.30),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: BorderSide(
          color: LiquidGlassTokens.primaryAccent(context),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: const BorderSide(
          color: LiquidGlassTokens.accentRed,
          width: 1,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiquidGlassTokens.radiusMd),
        borderSide: const BorderSide(
          color: LiquidGlassTokens.accentRed,
          width: 1.5,
        ),
      ),
    );
  }
}
