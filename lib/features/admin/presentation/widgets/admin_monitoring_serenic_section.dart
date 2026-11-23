import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';

/// Modul Monitoring Integrasi Serenic (Prerequisites, New/Completed Encounter).
class AdminMonitoringSerenicSection extends StatelessWidget {
  const AdminMonitoringSerenicSection({
    super.key,
    required this.unsentEncounters,
    required this.onSendAction,
  });

  final List<Map<String, dynamic>> unsentEncounters;
  final void Function(String action, String label) onSendAction;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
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
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 16, color: accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        unsentEncounters.isEmpty
                            ? 'Belum ada antrean unsent encounter hari ini.'
                            : '${unsentEncounters.length} antrean unsent encounter siap dikirim.',
                        style: TextStyle(
                          fontSize: 12,
                          color: DashboardV2Tokens.subtitleText(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
