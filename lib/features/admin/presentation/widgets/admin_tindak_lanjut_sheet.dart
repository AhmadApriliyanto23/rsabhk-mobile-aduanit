import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../../../../core/ui/tokens/liquid_glass_tokens.dart';
import '../models/admin_models.dart';

/// Bottom sheet Tindak Lanjut Tiket dengan pilihan berbasis dropdown minimalis
/// dan lifecycle TextEditingController yang aman saat animasi penutupan modal.
class AdminTindakLanjutSheet extends StatefulWidget {
  const AdminTindakLanjutSheet({
    super.key,
    required this.ticket,
    required this.statusOptions,
    required this.daftarTeknisi,
    required this.prioritasOptions,
    this.isAdminOnly = false,
  });

  final AdminTicket ticket;
  final List<String> statusOptions;
  final List<String> daftarTeknisi;
  final List<String> prioritasOptions;
  final bool isAdminOnly;

  @override
  State<AdminTindakLanjutSheet> createState() => _AdminTindakLanjutSheetState();
}

class _AdminTindakLanjutSheetState extends State<AdminTindakLanjutSheet> {
  late final List<String> _statusItems;
  late final List<String> _teknisiItems;
  late final List<String> _prioritasItems;

  late String _draftStatus;
  String? _draftTeknisi;
  final List<String> _selectedTeknisi = [];
  bool _multiTechMode = false;
  late String _draftPrioritas;
  DateTime? _draftEstimasiDate;
  final List<PlatformFile> _resultFiles = [];
  String? _validationError;
  final TextEditingController _catatanController = TextEditingController();

  bool get _isKomplain =>
      widget.ticket.jenis.trim().toLowerCase() != 'permintaan';

  @override
  void initState() {
    super.initState();
    _statusItems = _isKomplain
        ? (widget.isAdminOnly
            ? ['Ditugaskan', 'Batal']
            : ['Ditugaskan', 'Proses', 'Pending', 'Selesai', 'Batal'])
        : ['Proses', 'Selesai', 'Ditolak', 'Batal'];
    final currentLower = widget.ticket.status.trim().toLowerCase();
    // Selaras alur Web RSAB terbaru (`dde271b`):
    // Dari status Dibuat/Open -> default Penugasan (`Ditugaskan`, status_id = 8)
    // agar teknisi memulai perhitungan KPI < 15 menit saat klik "Mulai Proses".
    if ((currentLower == 'dibuat' || currentLower == 'open') &&
        _statusItems.contains('Ditugaskan')) {
      _draftStatus = 'Ditugaskan';
    } else if ((currentLower == 'dibuat' || currentLower == 'open') &&
        _statusItems.contains('Proses')) {
      _draftStatus = 'Proses';
    } else {
      _draftStatus = _statusItems.contains(widget.ticket.status)
          ? widget.ticket.status
          : (_statusItems.contains('Proses')
              ? 'Proses'
              : (_statusItems.isNotEmpty ? _statusItems.first : 'Proses'));
    }
    if (!_statusItems.contains(_draftStatus)) {
      _statusItems.insert(0, _draftStatus);
    }

    _teknisiItems = widget.daftarTeknisi.toSet().toList();
    final rawAssigned = widget.ticket.teknisi?.trim() ?? '';
    if (rawAssigned.isNotEmpty) {
      final parts = rawAssigned
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      for (final p in parts) {
        final matched = _teknisiItems.firstWhere(
          (item) =>
              item.toLowerCase() == p.toLowerCase() ||
              item.split(' — ').first.trim().toLowerCase() == p.toLowerCase(),
          orElse: () => p,
        );
        if (!_teknisiItems.contains(matched)) {
          _teknisiItems.insert(0, matched);
        }
        if (!_selectedTeknisi.contains(matched)) {
          _selectedTeknisi.add(matched);
        }
      }
      _draftTeknisi = _selectedTeknisi.isNotEmpty
          ? _selectedTeknisi.first
          : (_teknisiItems.isNotEmpty ? _teknisiItems.first : null);
      if (_selectedTeknisi.length > 1) {
        _multiTechMode = true;
      }
    } else {
      _draftTeknisi = _teknisiItems.isNotEmpty ? _teknisiItems.first : null;
      if (_draftTeknisi != null) {
        _selectedTeknisi.add(_draftTeknisi!);
      }
    }

    _prioritasItems = widget.prioritasOptions.toSet().toList();
    _draftPrioritas = _prioritasItems.contains(widget.ticket.prioritas)
        ? widget.ticket.prioritas
        : (_prioritasItems.isNotEmpty
            ? _prioritasItems.first
            : widget.ticket.prioritas);
    if (!_prioritasItems.contains(_draftPrioritas)) {
      _prioritasItems.insert(0, _draftPrioritas);
    }
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _openTeknisiSearchPicker() async {
    final picked = await showDialog<List<String>>(
      context: context,
      builder: (_) => _TeknisiSearchPickerDialog(
        allItems: _teknisiItems,
        initialSelected: _selectedTeknisi,
      ),
    );

    if (picked != null && picked.isNotEmpty && mounted) {
      setState(() {
        _multiTechMode = picked.length > 1;
        _selectedTeknisi
          ..clear()
          ..addAll(picked);
        _draftTeknisi = picked.first;
      });
    }
  }

  Widget _buildFieldLabel(BuildContext context, String text) {
    return Padding(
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

  Widget _buildDropdown({
    required BuildContext context,
    required Key fieldKey,
    required String value,
    required List<String> items,
    required IconData icon,
    required String hint,
    required ValueChanged<String?> onChanged,
    Widget Function(String item)? itemBuilder,
  }) {
    return GlassDropdownField<String>(
      fieldKey: fieldKey,
      value: value,
      items: items,
      prefixIcon: icon,
      hintText: hint,
      itemBuilder: itemBuilder != null
          ? (context, item) => itemBuilder(item)
          : null,
      onChanged: (selected) {
        if (selected == null) return;
        onChanged(selected);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isKomplain = widget.ticket.jenis.trim().toLowerCase() != 'permintaan';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isKomplain
                          ? (widget.isAdminOnly
                              ? 'Penugasan Tiket'
                              : 'Tindak Lanjut Tiket')
                          : 'Ubah Status Permintaan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '#${widget.ticket.ticketNo} • ${widget.ticket.unitKerja}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ],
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
          const SizedBox(height: 14),
          _buildFieldLabel(context, 'Ubah Status Tiket'),
          _buildDropdown(
            context: context,
            fieldKey: const ValueKey('tindak-lanjut-status-dropdown'),
            value: _draftStatus,
            items: _statusItems,
            icon: Icons.flag_outlined,
            hint: 'Pilih status tiket',
            onChanged: (val) => setState(() => _draftStatus = val!),
          ),
          if (isKomplain && _teknisiItems.isNotEmpty && _draftTeknisi != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildFieldLabel(context, 'Assign Teknisi IT'),
                Text(
                  '${_selectedTeknisi.length} dipilih • Bisa >1',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    context: context,
                    fieldKey: const ValueKey('tindak-lanjut-teknisi-dropdown'),
                    value: _draftTeknisi!,
                    items: _teknisiItems,
                    icon: Icons.engineering_outlined,
                    hint: 'Pilih teknisi IT',
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _draftTeknisi = val;
                        if (!_selectedTeknisi.contains(val)) {
                          _selectedTeknisi.add(val);
                        }
                        if (_selectedTeknisi.length > 1) {
                          _multiTechMode = true;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Cari & pilih banyak teknisi',
                  onPressed: _openTeknisiSearchPicker,
                  icon: const Icon(Icons.person_search_rounded, size: 20),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
              ],
            ),
            if (_selectedTeknisi.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _selectedTeknisi.map((tech) {
                  final shortName = tech.split(' — ').first.trim();
                  return InputChip(
                    avatar: Icon(
                      Icons.engineering_rounded,
                      size: 15,
                      color: accent,
                    ),
                    label: Text(
                      shortName,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    deleteButtonTooltipMessage: 'Hapus $shortName',
                    onDeleted: _selectedTeknisi.length > 1
                        ? () {
                            setState(() {
                              _selectedTeknisi.remove(tech);
                              if (_draftTeknisi == tech &&
                                  _selectedTeknisi.isNotEmpty) {
                                _draftTeknisi = _selectedTeknisi.first;
                              }
                            });
                          }
                        : null,
                  );
                }).toList(),
              ),
            ],
          ] else if (!isKomplain) ...[
            if (_draftStatus == 'Proses') ...[
              const SizedBox(height: 12),
              _buildFieldLabel(context, 'Estimasi Tanggal Selesai (Opsional)'),
              Semantics(
                button: true,
                label: 'Pilih Estimasi Tanggal Selesai',
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showCalendarDatePicker(
                      context,
                      initialDate: _draftEstimasiDate ??
                          now.add(const Duration(days: 3)),
                      firstDate: DateTime(now.year, now.month, now.day),
                      lastDate: DateTime(now.year + 2, 12, 31),
                      helpText: 'Estimasi Tanggal Selesai',
                    );
                    if (picked != null && mounted) {
                      setState(() => _draftEstimasiDate = picked);
                    }
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.20)
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 18,
                          color: accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _draftEstimasiDate == null
                                ? 'Pilih tanggal estimasi dari kalender'
                                : formatIndonesianDate(_draftEstimasiDate!),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: _draftEstimasiDate == null
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              color: _draftEstimasiDate == null
                                  ? DashboardV2Tokens.subtitleText(context)
                                  : DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                        ),
                        if (_draftEstimasiDate != null)
                          IconButton(
                            tooltip: 'Hapus tanggal estimasi',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: DashboardV2Tokens.subtitleText(context),
                            ),
                            onPressed: () =>
                                setState(() => _draftEstimasiDate = null),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (_draftStatus == 'Selesai') ...[
              const SizedBox(height: 12),
              _buildFieldLabel(
                context,
                'Lampiran File Hasil Permintaan (Opsional)',
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await FilePicker.platform.pickFiles(
                    allowMultiple: true,
                    type: FileType.custom,
                    allowedExtensions: const [
                      'pdf',
                      'jpg',
                      'jpeg',
                      'png',
                      'xls',
                      'xlsx',
                      'ppt',
                      'pptx',
                    ],
                  );
                  if (picked != null && picked.files.isNotEmpty && mounted) {
                    setState(() {
                      for (final f in picked.files) {
                        if (_resultFiles.length < 10 &&
                            !_resultFiles.any((e) => e.name == f.name)) {
                          _resultFiles.add(f);
                        }
                      }
                    });
                  }
                },
                icon: Icon(Icons.attach_file_rounded, size: 18, color: accent),
                label: Text(
                  _resultFiles.isEmpty
                      ? 'Pilih File Hasil (PDF/Excel/Gambar)'
                      : 'Tambah File (${_resultFiles.length}/10)',
                  style: TextStyle(fontWeight: FontWeight.w600, color: accent),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  side: BorderSide(color: accent.withValues(alpha: 0.45)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (_resultFiles.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final f in _resultFiles)
                      Chip(
                        label: Text(
                          f.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        deleteIcon: const Icon(Icons.close_rounded, size: 16),
                        onDeleted: () => setState(() => _resultFiles.remove(f)),
                      ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: accent.withValues(alpha: isDark ? 0.35 : 0.22),
                ),
              ),
              // child: Row(
              //   crossAxisAlignment: CrossAxisAlignment.start,
              //   children: [
              //     Icon(Icons.mark_email_read_outlined, size: 17, color: accent),
              //     const SizedBox(width: 8),
              //     Expanded(
              //       child: Text(
              //         'Sesuai alur Web RSAB: perubahan status Permintaan IT (Proses, Selesai, Batal) akan otomatis mengirimkan notifikasi email ke pemohon.',
              //         style: TextStyle(
              //           fontSize: 12,
              //           fontWeight: FontWeight.w600,
              //           color: DashboardV2Tokens.primaryText(context),
              //           height: 1.35,
              //         ),
              //       ),
              //     ),
              //   ],
              // ),
            ),
          ],
          if (isKomplain) ...[
            const SizedBox(height: 12),
            _buildFieldLabel(context, 'Prioritas Tiket'),
            _buildDropdown(
              context: context,
              fieldKey: const ValueKey('tindak-lanjut-prioritas-dropdown'),
              value: _draftPrioritas,
              items: _prioritasItems,
              icon: Icons.priority_high_rounded,
              hint: 'Pilih prioritas tiket',
              onChanged: (val) => setState(() => _draftPrioritas = val!),
              itemBuilder: (prio) => Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: prio == 'Urgent'
                          ? LiquidGlassTokens.accentRed
                          : prio == 'Tinggi'
                              ? LiquidGlassTokens.accentOrange
                              : LiquidGlassTokens.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      prio,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildFieldLabel(
            context,
            !isKomplain && _draftStatus == 'Batal'
                ? 'Alasan Pembatalan *'
                : 'Catatan Pengerjaan / Solusi',
          ),
          GlassTextFormField(
            controller: _catatanController,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) {
              if (_validationError != null) {
                setState(() => _validationError = null);
              }
            },
            decoration: InputDecoration(
              hintText: !isKomplain && _draftStatus == 'Batal'
                  ? 'Tuliskan alasan pembatalan (akan dikirim ke email pemohon)...'
                  : 'Tulis catatan pemeriksaan atau solusi pengerjaan...',
              prefixIcon: Icon(
                Icons.note_alt_outlined,
                size: 20,
                color: accent,
              ),
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 6),
            Text(
              _validationError!,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: LiquidGlassTokens.accentRed,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  variant: GlassButtonVariant.glass,
                  onPressed: () => Navigator.pop(context),
                  label: 'Batal',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GlassButton(
                  variant: GlassButtonVariant.primary,
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: () {
                    final note = _catatanController.text.trim();
                    if (!isKomplain &&
                        _draftStatus == 'Batal' &&
                        note.length < 3) {
                      setState(() {
                        _validationError =
                            'Alasan pembatalan wajib diisi minimal 3 karakter.';
                      });
                      return;
                    }
                    final est = _draftEstimasiDate;
                    final formattedEst = est == null
                        ? null
                        : '${est.year}-${est.month.toString().padLeft(2, '0')}-${est.day.toString().padLeft(2, '0')}';
                    final chosenTechs = isKomplain
                        ? (_selectedTeknisi.isNotEmpty
                            ? List<String>.unmodifiable(_selectedTeknisi)
                            : (_draftTeknisi != null
                                ? [_draftTeknisi!]
                                : const <String>[]))
                        : const <String>[];
                    final combinedTechLabel = chosenTechs.isEmpty
                        ? null
                        : chosenTechs.length == 1
                            ? chosenTechs.first
                            : chosenTechs
                                .map((t) => t.split(' — ').first.trim())
                                .join(', ');
                    Navigator.pop(
                      context,
                      TindakLanjutResult(
                        status: _draftStatus,
                        teknisi: combinedTechLabel,
                        teknisiList: chosenTechs,
                        prioritas: _draftPrioritas,
                        catatan: note,
                        tanggalEstimasi:
                            !isKomplain && _draftStatus == 'Proses'
                                ? formattedEst
                                : null,
                        resultFiles: !isKomplain && _draftStatus == 'Selesai'
                            ? List<PlatformFile>.unmodifiable(_resultFiles)
                            : const [],
                      ),
                    );
                  },
                  label: isKomplain
                      ? 'Simpan Tindak Lanjut'
                      : 'Simpan & Kirim Email',
                ),
              ),
            ],
          ),
          if (!isDark) const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Dialog StatefulWidget terpisah agar lifecycle [TextEditingController]
/// selalu di-dispose oleh Flutter tepat setelah animasi tutup dialog selesai.
class _TeknisiSearchPickerDialog extends StatefulWidget {
  const _TeknisiSearchPickerDialog({
    required this.allItems,
    required this.initialSelected,
  });

  final List<String> allItems;
  final List<String> initialSelected;

  @override
  State<_TeknisiSearchPickerDialog> createState() =>
      _TeknisiSearchPickerDialogState();
}

class _TeknisiSearchPickerDialogState
    extends State<_TeknisiSearchPickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  late final List<String> _draftSelected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _draftSelected = List<String>.from(widget.initialSelected);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.allItems
        : widget.allItems.where((t) => t.toLowerCase().contains(q)).toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Cari & Pilih Teknisi IT',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${_draftSelected.length} teknisi dipilih',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        height: 360,
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari nama atau email teknisi...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Teknisi tidak ditemukan.',
                        style: TextStyle(
                          fontSize: 13,
                          color: DashboardV2Tokens.subtitleText(context),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) {
                        final item = filtered[idx];
                        final parts = item.split(' — ');
                        final title = parts.first.trim();
                        final subtitle = parts.length > 1
                            ? parts.sublist(1).join(' — ').trim()
                            : null;
                        final checked = _draftSelected.contains(item);
                        return CheckboxListTile(
                          value: checked,
                          activeColor: accent,
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: subtitle != null && subtitle.isNotEmpty
                              ? Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5),
                                )
                              : null,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                if (!_draftSelected.contains(item)) {
                                  _draftSelected.add(item);
                                }
                              } else {
                                _draftSelected.remove(item);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _draftSelected.isEmpty
              ? null
              : () => Navigator.pop(
                    context,
                    List<String>.from(_draftSelected),
                  ),
          child: Text('Terapkan (${_draftSelected.length})'),
        ),
      ],
    );
  }
}
