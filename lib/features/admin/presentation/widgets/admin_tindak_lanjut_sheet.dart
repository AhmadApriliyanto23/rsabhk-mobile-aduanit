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
  });

  final AdminTicket ticket;
  final List<String> statusOptions;
  final List<String> daftarTeknisi;
  final List<String> prioritasOptions;

  @override
  State<AdminTindakLanjutSheet> createState() => _AdminTindakLanjutSheetState();
}

class _AdminTindakLanjutSheetState extends State<AdminTindakLanjutSheet> {
  late final List<String> _statusItems;
  late final List<String> _teknisiItems;
  late final List<String> _prioritasItems;

  late String _draftStatus;
  String? _draftTeknisi;
  late String _draftPrioritas;
  final TextEditingController _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _statusItems = widget.statusOptions.toSet().toList();
    _draftStatus = _statusItems.contains(widget.ticket.status)
        ? widget.ticket.status
        : (_statusItems.contains('Proses')
            ? 'Proses'
            : (_statusItems.isNotEmpty ? _statusItems.first : 'Proses'));
    if (!_statusItems.contains(_draftStatus)) {
      _statusItems.insert(0, _draftStatus);
    }

    _teknisiItems = widget.daftarTeknisi.toSet().toList();
    _draftTeknisi = widget.ticket.teknisi != null &&
            widget.ticket.teknisi!.trim().isNotEmpty
        ? widget.ticket.teknisi
        : (_teknisiItems.isNotEmpty ? _teknisiItems.first : null);
    if (_draftTeknisi != null && !_teknisiItems.contains(_draftTeknisi)) {
      _teknisiItems.insert(0, _draftTeknisi!);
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

  InputDecoration _dropdownDecoration(
    BuildContext context, {
    required IconData icon,
    required String hint,
  }) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    return InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      prefixIcon: Icon(icon, size: 20, color: accent),
    );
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dropdownBg = isDark
        ? LiquidGlassTokens.surfaceSolidDark
        : LiquidGlassTokens.surfaceSolidLight;

    return LiquidFocusGlow(
      child: DropdownButtonFormField<String>(
        key: fieldKey,
        initialValue: value,
        isExpanded: true,
        dropdownColor: dropdownBg,
        borderRadius: BorderRadius.circular(14),
        icon: Icon(
          Icons.keyboard_arrow_down_rounded,
          color: DashboardV2Tokens.chevronColor(context),
        ),
        decoration: _dropdownDecoration(context, icon: icon, hint: hint),
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: DashboardV2Tokens.primaryText(context),
        ),
        items: items.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: itemBuilder != null
                ? itemBuilder(item)
                : Text(
                    item,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          );
        }).toList(),
        onChanged: (selected) {
          if (selected == null) return;
          LiquidHaptics.selection();
          onChanged(selected);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);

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
                      'Tindak Lanjut Tiket',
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
          if (_teknisiItems.isNotEmpty && _draftTeknisi != null) ...[
            const SizedBox(height: 12),
            _buildFieldLabel(context, 'Assign Teknisi IT'),
            _buildDropdown(
              context: context,
              fieldKey: const ValueKey('tindak-lanjut-teknisi-dropdown'),
              value: _draftTeknisi!,
              items: _teknisiItems,
              icon: Icons.engineering_outlined,
              hint: 'Pilih teknisi IT',
              onChanged: (val) => setState(() => _draftTeknisi = val),
            ),
          ],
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
          const SizedBox(height: 12),
          _buildFieldLabel(context, 'Catatan Pengerjaan / Solusi'),
          GlassTextFormField(
            controller: _catatanController,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Tulis catatan pemeriksaan atau solusi pengerjaan...',
              prefixIcon: Icon(
                Icons.note_alt_outlined,
                size: 20,
                color: accent,
              ),
            ),
          ),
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
                  onPressed: () => Navigator.pop(
                    context,
                    TindakLanjutResult(
                      status: _draftStatus,
                      teknisi: _draftTeknisi,
                      prioritas: _draftPrioritas,
                      catatan: _catatanController.text.trim(),
                    ),
                  ),
                  label: 'Simpan Tindak Lanjut',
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
