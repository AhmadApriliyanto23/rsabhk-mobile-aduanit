import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';

/// Modul Monitoring Integrasi Serenic (Prerequisites, New/Completed Encounter,
/// serta daftar & aksi Post/Update Encounter satuan sesuai Web RSAB).
class AdminMonitoringSerenicSection extends StatefulWidget {
  const AdminMonitoringSerenicSection({
    super.key,
    required this.unsentEncounters,
    this.serenicLogs = const [],
    required this.onSendAction,
    this.onPostEncounter,
    this.onUpdateEncounter,
    this.onUpdateEncounterWithNote,
    this.onSearch,
  });

  final List<Map<String, dynamic>> unsentEncounters;
  final List<Map<String, dynamic>> serenicLogs;
  final void Function(String action, String label) onSendAction;
  final void Function(String noregistrasi)? onPostEncounter;
  final void Function(String noregistrasi)? onUpdateEncounter;
  final void Function(String encounter, String? noteRujukan)?
      onUpdateEncounterWithNote;
  final void Function(String query)? onSearch;

  @override
  State<AdminMonitoringSerenicSection> createState() =>
      _AdminMonitoringSerenicSectionState();
}

class _AdminMonitoringSerenicSectionState
    extends State<AdminMonitoringSerenicSection> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _triggerSearch() {
    widget.onSearch?.call(_searchCtrl.text.trim());
  }

  Future<void> _promptUpdateEncounter(String encounter) async {
    final handler = widget.onUpdateEncounterWithNote;
    if (handler == null) {
      widget.onUpdateEncounter?.call(encounter);
      return;
    }
    final noteCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Encounter Serenic'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Encounter / Reg: $encounter'),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Rujukan (Opsional)',
                hintText: 'Masukkan note_rujukan jika ada...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (confirmed == true) {
      handler(encounter, note.isEmpty ? null : note);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final unsentEncounters = widget.unsentEncounters;
    final onSendAction = widget.onSendAction;
    final onPostEncounter = widget.onPostEncounter;
    final onUpdateEncounter = widget.onUpdateEncounter;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiquidStaggeredEntrance(
          index: 1,
          child: GlassSurface(
            variant: GlassSurfaceVariant.tinted,
            tier: GlassSurfaceTier.premium,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(18),
            child: const Row(
              children: [
                Icon(Icons.sync_alt_rounded, color: Colors.white, size: 28),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monitoring Integrasi Serenic',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Pantau antrean Encounter (Prerequisites, New Encounter, Completed Encounter).',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DashboardV2Tokens.tintedSubtitle,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        LiquidStaggeredEntrance(
          index: 2,
          child: GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.standard,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aksi Sinkronisasi Encounter',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.send_rounded,
                      label: 'Kirim Prerequisites',
                      onPressed: () => onSendAction(
                        'prerequisites',
                        'Serenic Prerequisites',
                      ),
                    ),
                    GlassButton(
                      variant: GlassButtonVariant.glass,
                      icon: Icons.add_task_rounded,
                      label: 'New Encounter',
                      onPressed: () => onSendAction(
                        'new-ecounter',
                        'Serenic New Encounter',
                      ),
                    ),
                    GlassButton(
                      variant: GlassButtonVariant.glass,
                      icon: Icons.task_alt_rounded,
                      label: 'Completed Encounter',
                      onPressed: () => onSendAction(
                        'completed-ecounter',
                        'Serenic Completed Encounter',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (widget.onSearch != null) ...[
                  Row(
                    children: [
                      Expanded(
                        child: GlassTextFormField(
                          controller: _searchCtrl,
                          onFieldSubmitted: (_) => _triggerSearch(),
                          decoration: InputDecoration(
                            hintText: 'Cari No. Registrasi, No. REC, atau No. SEP...',
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: accent,
                            ),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Hapus pencarian',
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                    onPressed: () {
                                      setState(() => _searchCtrl.clear());
                                      _triggerSearch();
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassButton(
                        variant: GlassButtonVariant.primary,
                        icon: Icons.search_rounded,
                        label: 'Cari',
                        onPressed: _triggerSearch,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (unsentEncounters.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.05)
                          : accent.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withValues(alpha: 0.16)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 20,
                          color: accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Belum ada antrean unsent encounter hari ini.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: DashboardV2Tokens.subtitleText(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16, color: accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${unsentEncounters.length} antrean unsent encounter siap dikirim.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                if (unsentEncounters.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final enc in unsentEncounters.take(15))
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.white.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Reg: ${enc['noregistrasi'] ?? '-'}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: DashboardV2Tokens.primaryText(
                                      context,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'SEP: ${enc['nosep'] ?? '-'} • ${enc['tglregistrasi'] ?? '-'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                          if (onPostEncounter != null)
                            IconButton(
                              tooltip: 'Post Encounter',
                              onPressed: () {
                                final reg =
                                    enc['noregistrasi']?.toString().trim() ??
                                        '';
                                if (reg.isNotEmpty) onPostEncounter(reg);
                              },
                              icon: Icon(
                                Icons.cloud_upload_outlined,
                                size: 20,
                                color: accent,
                              ),
                            ),
                          if (onUpdateEncounter != null ||
                              widget.onUpdateEncounterWithNote != null)
                            IconButton(
                              tooltip: 'Update Encounter',
                              onPressed: () {
                                final encId = (enc['encounter'] ??
                                            enc['encounter_id'] ??
                                            enc['noregistrasi'])
                                        ?.toString()
                                        .trim() ??
                                    '';
                                if (encId.isNotEmpty) {
                                  _promptUpdateEncounter(encId);
                                }
                              },
                              icon: const Icon(
                                Icons.sync_rounded,
                                size: 20,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (widget.serenicLogs.isNotEmpty) ...[
          const SizedBox(height: 14),
          LiquidStaggeredEntrance(
            index: 3,
            child: GlassSurface(
              variant: GlassSurfaceVariant.frosted,
              tier: GlassSurfaceTier.standard,
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan Log Harian Serenic (${widget.serenicLogs.length})',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final log in widget.serenicLogs.take(10))
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.white.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (log['service'] ??
                                          log['tanggal'] ??
                                          log['date'] ??
                                          'Log Serenic')
                                      .toString(),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DashboardV2Tokens.primaryText(
                                      context,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Tanggal: ${log['date'] ?? log['tanggal'] ?? '-'} • Total: ${log['total'] ?? log['count'] ?? '-'}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (log['status'] != null)
                            Text(
                              log['status'].toString(),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
