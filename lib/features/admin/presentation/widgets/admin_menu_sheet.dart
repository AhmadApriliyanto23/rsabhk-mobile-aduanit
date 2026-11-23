import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';
import '../models/admin_models.dart';

/// Bottom sheet dropdown accordion Menu Admin (Dashboard & Master)
/// yang selaras dengan sidebar versi web RSAB Harapan Kita.
Future<AdminSection?> showAdminMenuSheet({
  required BuildContext context,
  required String adminName,
  required AdminSection activeSection,
}) {
  bool expandDashboard = activeSection != AdminSection.masterUser &&
      activeSection != AdminSection.masterAplikasi;
  bool expandMaster = !expandDashboard;

  return showGlassBottomSheet<AdminSection>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final accent = DashboardV2Tokens.primaryIcon(ctx);
          final primaryText = DashboardV2Tokens.primaryText(ctx);
          final subtitleText = DashboardV2Tokens.subtitleText(ctx);

          Widget menuTile({
            required String title,
            required AdminSection section,
          }) {
            final selected = activeSection == section;
            return ListTile(
              dense: true,
              minTileHeight: 48,
              contentPadding: const EdgeInsets.only(left: 28, right: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: selected ? accent.withValues(alpha: 0.12) : null,
              leading: Icon(
                Icons.circle,
                size: 7,
                color: selected ? accent : subtitleText,
              ),
              title: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? accent : primaryText,
                ),
              ),
              trailing: selected
                  ? Icon(Icons.check_rounded, size: 18, color: accent)
                  : null,
              onTap: () => Navigator.pop(ctx, section),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
                            'Menu Admin',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: primaryText,
                            ),
                          ),
                          Text(
                            adminName,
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
                      icon: Icon(Icons.close_rounded, color: primaryText),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ListTile(
                  minTileHeight: 48,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(Icons.speed_rounded, color: accent),
                  title: Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  trailing: Icon(
                    expandDashboard
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: subtitleText,
                  ),
                  onTap: () => setSheetState(
                    () => expandDashboard = !expandDashboard,
                  ),
                ),
                if (expandDashboard) ...[
                  menuTile(
                    title: 'Dashboard Komplain',
                    section: AdminSection.dashboardKomplain,
                  ),
                  menuTile(
                    title: 'List Permintaan',
                    section: AdminSection.listPermintaan,
                  ),
                  menuTile(
                    title: 'Monitoring Smart',
                    section: AdminSection.monitoringSmart,
                  ),
                  menuTile(
                    title: 'Monitoring Serenic',
                    section: AdminSection.monitoringSerenic,
                  ),
                  menuTile(
                    title: 'Laporan Komplain',
                    section: AdminSection.laporanKomplain,
                  ),
                ],
                const SizedBox(height: 4),
                ListTile(
                  minTileHeight: 48,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(Icons.menu_book_rounded, color: accent),
                  title: Text(
                    'Master',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  trailing: Icon(
                    expandMaster
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: subtitleText,
                  ),
                  onTap: () =>
                      setSheetState(() => expandMaster = !expandMaster),
                ),
                if (expandMaster) ...[
                  menuTile(
                    title: 'User',
                    section: AdminSection.masterUser,
                  ),
                  menuTile(
                    title: 'Aplikasi SIMRS',
                    section: AdminSection.masterAplikasi,
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
