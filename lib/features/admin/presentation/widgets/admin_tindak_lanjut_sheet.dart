import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../../../../core/ui/tokens/liquid_glass_tokens.dart';
import '../models/admin_models.dart';

/// Bottom sheet Tindak Lanjut Tiket dengan lifecycle TextEditingController
/// yang aman saat animasi penutupan modal.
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
  late String _draftStatus;
  String? _draftTeknisi;
  late String _draftPrioritas;
  final TextEditingController _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _draftStatus = widget.statusOptions.contains(widget.ticket.status)
        ? widget.ticket.status
        : 'Proses';
    _draftTeknisi = widget.ticket.teknisi ?? widget.daftarTeknisi.first;
    _draftPrioritas = widget.ticket.prioritas;
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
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
          Text(
            'Ubah Status Tiket',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.statusOptions.map((st) {
              return GlassChip(
                label: st,
                selected: _draftStatus == st,
                onSelected: (_) => setState(() => _draftStatus = st),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Assign Teknisi IT',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.daftarTeknisi.map((tech) {
              return GlassChip(
                label: tech,
                icon: Icons.engineering_outlined,
                selected: _draftTeknisi == tech,
                onSelected: (_) => setState(() => _draftTeknisi = tech),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Prioritas Tiket',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: widget.prioritasOptions.map((prio) {
              return GlassChip(
                label: prio,
                selected: _draftPrioritas == prio,
                selectedColor: prio == 'Urgent'
                    ? LiquidGlassTokens.accentRed
                    : null,
                onSelected: (_) => setState(() => _draftPrioritas = prio),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text(
            'Catatan Pengerjaan / Solusi',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
            ),
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 20),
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
