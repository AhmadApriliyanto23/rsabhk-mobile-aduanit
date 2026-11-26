import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../models/admin_models.dart';

/// Kartu tiket Permintaan / Komplain untuk daftar antrean Admin IT.
class AdminTicketCard extends StatelessWidget {
  const AdminTicketCard({
    super.key,
    required this.ticket,
    required this.statusBgColor,
    required this.statusTextColor,
    required this.priorityBgColor,
    required this.priorityTextColor,
    required this.onTindakLanjut,
    required this.onDetailHistori,
    this.onMarkComplete,
    this.onPendingNote,
  });

  final AdminTicket ticket;
  final Color statusBgColor;
  final Color statusTextColor;
  final Color priorityBgColor;
  final Color priorityTextColor;
  final VoidCallback onTindakLanjut;
  final VoidCallback onDetailHistori;
  final VoidCallback? onMarkComplete;
  final VoidCallback? onPendingNote;

  String _formatRemaining(int totalSeconds) {
    if (totalSeconds <= 0) return '0m';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}j ${minutes}m';
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isPermintaan = ticket.jenis == 'Permintaan';

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: (isPermintaan
                          ? DashboardV2Tokens.iconPrimary
                          : const Color(0xFF0D9488))
                      .withValues(alpha: isDark ? 0.25 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.jenis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPermintaan
                        ? accent
                        : (isDark
                            ? const Color(0xFF5EEAD4)
                            : const Color(0xFF0F766E)),
                  ),
                ),
              ),
              Text(
                '#${ticket.ticketNo}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: priorityBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.prioritas,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: priorityTextColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            ticket.judul,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DashboardV2Tokens.primaryText(context),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ticket.keterangan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: DashboardV2Tokens.subtitleText(context),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _MetaChip(icon: Icons.person_outline_rounded, text: ticket.pelapor),
              _MetaChip(icon: Icons.apartment_rounded, text: ticket.unitKerja),
              _MetaChip(icon: Icons.schedule_rounded, text: ticket.tanggal),
              _MetaChip(
                icon: Icons.engineering_outlined,
                text: 'Teknisi: ${ticket.teknisi ?? 'Belum Ditugaskan'}',
                highlighted: ticket.teknisi != null,
              ),
              if (ticket.isExpired)
                const _MetaChip(
                  icon: Icons.timer_off_outlined,
                  text: 'Sesi 24 Jam Habis (Hangus)',
                  highlighted: true,
                )
              else if (!ticket.isClosedOrExpired && ticket.remainingSeconds > 0)
                _MetaChip(
                  icon: Icons.hourglass_bottom_rounded,
                  text: 'Sisa ${_formatRemaining(ticket.remainingSeconds)}',
                  highlighted: ticket.remainingSeconds < 7200,
                ),
            ],
          ),
          if (ticket.pendingNote != null &&
              ticket.pendingNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7)
                    .withValues(alpha: isDark ? 0.16 : 0.80),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Kendala (${ticket.pendingNoteBy ?? 'Teknisi'}): ${ticket.pendingNote}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFFDE68A)
                      : const Color(0xFF92400E),
                ),
              ),
            ),
          ],
          if (ticket.completedBy != null &&
              ticket.completedBy!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Diselesaikan oleh: ${ticket.completedBy} ${ticket.selesaiAt != null ? "• ${ticket.selesaiAt}" : ""}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFF15803D),
              ),
            ),
          ],
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final largeText =
                  MediaQuery.textScalerOf(context).scale(14) > 17.5;
              final actionButtons = [
                if (onMarkComplete != null && !ticket.isClosedOrExpired)
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Selesai',
                    onPressed: onMarkComplete,
                  ),
                if (onPendingNote != null && !ticket.isClosedOrExpired)
                  GlassButton(
                    variant: GlassButtonVariant.glass,
                    icon: Icons.pause_circle_outline_rounded,
                    label: 'Belum Selesai',
                    onPressed: onPendingNote,
                  ),
              ];
              if (constraints.maxWidth < 300 || largeText) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (actionButtons.isNotEmpty) ...[
                      ...actionButtons.map(
                        (b) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: b,
                        ),
                      ),
                    ],
                    GlassButton(
                      variant: GlassButtonVariant.primary,
                      icon: Icons.edit_note_rounded,
                      label: ticket.isExpired ? 'Hangus (24j)' : 'Tindak Lanjut',
                      onPressed: ticket.isExpired ? null : onTindakLanjut,
                    ),
                    const SizedBox(height: 8),
                    GlassButton(
                      variant: GlassButtonVariant.glass,
                      icon: Icons.history_rounded,
                      label: 'Detail & Histori',
                      onPressed: onDetailHistori,
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (actionButtons.isNotEmpty) ...[
                    Row(
                      children: [
                        for (var i = 0; i < actionButtons.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(child: actionButtons[i]),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: GlassButton(
                          variant: GlassButtonVariant.primary,
                          icon: Icons.edit_note_rounded,
                          label: ticket.isExpired
                              ? 'Hangus (24j)'
                              : 'Tindak Lanjut',
                          onPressed: ticket.isExpired ? null : onTindakLanjut,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GlassButton(
                          variant: GlassButtonVariant.glass,
                          icon: Icons.history_rounded,
                          label: 'Detail & Histori',
                          onPressed: onDetailHistori,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.text,
    this.highlighted = false,
  });

  final IconData icon;
  final String text;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final color = highlighted
        ? DashboardV2Tokens.primaryIcon(context)
        : DashboardV2Tokens.subtitleText(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
