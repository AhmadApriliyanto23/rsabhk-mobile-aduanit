import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../../../../core/ui/tokens/liquid_glass_tokens.dart';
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
    this.onStartProcess,
    this.onMarkComplete,
    this.onPendingNote,
    this.onJoinTicket,
    this.isMyTicket = false,
  });

  final AdminTicket ticket;
  final Color statusBgColor;
  final Color statusTextColor;
  final Color priorityBgColor;
  final Color priorityTextColor;
  final VoidCallback onTindakLanjut;
  final VoidCallback onDetailHistori;
  final VoidCallback? onStartProcess;
  final VoidCallback? onMarkComplete;
  final VoidCallback? onPendingNote;
  final VoidCallback? onJoinTicket;
  final bool isMyTicket;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isPermintaan = ticket.jenis == 'Permintaan';

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(20),
      borderColor: LiquidGlassTokens.kemenkesTurquoise.withValues(
        alpha: isDark ? 0.24 : 0.20,
      ),
      padding: const EdgeInsets.all(16),
      onTap: onDetailHistori,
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
                          ? LiquidGlassTokens.kemenkesTeal
                          : LiquidGlassTokens.kemenkesTurquoise)
                      .withValues(alpha: isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ticket.jenis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPermintaan
                        ? accent
                        : (isDark
                            ? LiquidGlassTokens.kemenkesTurquoiseMedium
                            : LiquidGlassTokens.kemenkesTeal),
                  ),
                ),
              ),
              Text(
                '#${ticket.ticketNo}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              if (!isPermintaan) TicketPriorityBadge(priority: ticket.prioritas),
              TicketStatusBadge(status: ticket.effectiveStatus),
              if (ticket.kategori.trim().isNotEmpty &&
                  ticket.jenis == 'Komplain')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : const Color(0xFF0F172A))
                        .withValues(alpha: isDark ? 0.08 : 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    ticket.kategori,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ),
              if (isMyTicket && !ticket.isClosedOrExpired)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: LiquidGlassTokens.kemenkesTeal
                        .withValues(alpha: isDark ? 0.28 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: LiquidGlassTokens.kemenkesTurquoise
                          .withValues(alpha: isDark ? 0.45 : 0.30),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 11.5,
                        color: isDark
                            ? LiquidGlassTokens.kemenkesTurquoiseMedium
                            : LiquidGlassTokens.kemenkesTeal,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Tugas Anda',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? LiquidGlassTokens.kemenkesTurquoiseMedium
                              : LiquidGlassTokens.kemenkesTeal,
                        ),
                      ),
                    ],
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
              height: 1.28,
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
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : LiquidGlassTokens.kemenkesTurquoise.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : LiquidGlassTokens.kemenkesTurquoise.withValues(alpha: 0.12),
              ),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _MetaChip(icon: Icons.person_outline_rounded, text: ticket.pelapor),
                _MetaChip(icon: Icons.apartment_rounded, text: ticket.unitKerja),
                _MetaChip(icon: Icons.schedule_rounded, text: ticket.tanggal),
                if (!isPermintaan) _MetaChip(
                  icon: Icons.engineering_outlined,
                  text: 'Teknisi: ${ticket.teknisi ?? 'Belum Ditugaskan'}',
                  highlighted: ticket.teknisi != null,
                ),
                if (ticket.isExpired ||
                    (!ticket.isClosedOrExpired && ticket.remainingSeconds > 0))
                  TicketCountdownBadge(
                    remainingSeconds: ticket.remainingSeconds,
                    isExpired: ticket.isExpired,
                    isPaused: ticket.status.toLowerCase() == 'pending',
                  ),
              ],
            ),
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
                border: const Border(
                  left: BorderSide(color: Color(0xFFD97706), width: 3),
                ),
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
          if (ticket.statusId == 4 && ticket.canFinishMyAssignment) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7)
                    .withValues(alpha: isDark ? 0.16 : 0.85),
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  left: BorderSide(color: Color(0xFFD97706), width: 3),
                ),
              ),
              child: Text(
                'Tiket sudah diselesaikan teknisi lain. Perbarui status Anda ke Selesai agar rating Anda masuk (hasil kerja tetap tercatat).',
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
                if (onJoinTicket != null && !ticket.isClosedOrExpired)
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.group_add_outlined,
                    label: 'Gabung',
                    onPressed: onJoinTicket,
                  ),
                if (onStartProcess != null && !ticket.isExpired)
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.play_circle_outline_rounded,
                    label: 'Mulai Proses',
                    onPressed: onStartProcess,
                  ),
                if (onMarkComplete != null && !ticket.isClosedOrExpired)
                  GlassButton(
                    variant: GlassButtonVariant.primary,
                    icon: Icons.check_circle_outline_rounded,
                    label: (ticket.statusId == 4 &&
                            ticket.canFinishMyAssignment)
                        ? 'Selesai (Bagian Saya)'
                        : 'Selesai',
                    onPressed: onMarkComplete,
                  ),
                if (onPendingNote != null && !ticket.isClosedOrExpired)
                  GlassButton(
                    variant: GlassButtonVariant.glass,
                    icon: Icons.pause_circle_outline_rounded,
                    label: 'Pending',
                    onPressed: onPendingNote,
                  ),
              ];
              final followUpLabel = ticket.isExpired
                  ? 'Hangus (24j)'
                  : (ticket.jenis == 'Komplain' &&
                          ticket.status.toLowerCase() == 'dibuat')
                      ? 'Penugasan'
                      : isPermintaan ? 'Ubah Status' : 'Tindak Lanjut';
              // AntiSlop: satu CTA primary dominan per kartu agar hierarki jelas.
              final hasPrimaryWorkflowCta =
                  (onJoinTicket != null && !ticket.isClosedOrExpired) ||
                      (onStartProcess != null && !ticket.isExpired) ||
                      (onMarkComplete != null && !ticket.isClosedOrExpired);
              final followUpVariant = hasPrimaryWorkflowCta
                  ? GlassButtonVariant.glass
                  : GlassButtonVariant.primary;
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
                      variant: followUpVariant,
                      icon: Icons.edit_note_rounded,
                      label: followUpLabel,
                      onPressed: ticket.canFollowUp ? onTindakLanjut : null,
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
                          variant: followUpVariant,
                          icon: Icons.edit_note_rounded,
                          label: followUpLabel,
                          onPressed: ticket.canFollowUp ? onTindakLanjut : null,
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
              fontFeatures: const [FontFeature.tabularFigures()],
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
