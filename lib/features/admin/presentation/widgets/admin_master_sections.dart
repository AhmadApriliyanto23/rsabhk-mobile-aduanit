import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';

/// Modul Master User (Teknisi IT, Manajemen Akun & Unit Kerja RSAB).
class AdminMasterUserSection extends StatelessWidget {
  const AdminMasterUserSection({
    super.key,
    required this.teknisiList,
    required this.units,
    this.remoteUsers = const [],
    this.onResetPassword,
  });

  final List<String> teknisiList;
  final List<String> units;
  final List<Map<String, dynamic>> remoteUsers;
  final void Function(int id, String name, String email)? onResetPassword;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiquidStaggeredEntrance(
          index: 1,
          child: GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.standard,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.engineering_outlined, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        remoteUsers.isNotEmpty
                            ? 'Manajemen Akun & Teknisi (${remoteUsers.length})'
                            : 'Master Teknisi IT (${teknisiList.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (remoteUsers.isNotEmpty)
                  ...remoteUsers.map((u) {
                    final uid = (u['id'] as num?)?.toInt() ?? 0;
                    final name = u['name']?.toString() ?? '-';
                    final email = u['email']?.toString() ?? '-';
                    final isAdmin = ((u['role_id'] as num?)?.toInt() ?? 0) > 0;
                    final isTeknisi = u['is_teknisi'] == true ||
                        (u['is_teknisi'] as num?)?.toInt() == 1;
                    final roleLabel = isAdmin
                        ? 'Admin IT'
                        : isTeknisi
                            ? 'Teknisi IT'
                            : 'Pelapor';
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (isDark
                                  ? Colors.white
                                  : DashboardV2Tokens.textPrimary)
                              .withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isAdmin
                                ? Icons.admin_panel_settings_outlined
                                : isTeknisi
                                    ? Icons.engineering_outlined
                                    : Icons.person_outline_rounded,
                            size: 18,
                            color: accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: DashboardV2Tokens.primaryText(context),
                                  ),
                                ),
                                Text(
                                  '$roleLabel • $email',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color:
                                        DashboardV2Tokens.subtitleText(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (uid > 0 && onResetPassword != null)
                            TextButton.icon(
                              onPressed: () =>
                                  onResetPassword!(uid, name, email),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: const Color(0xFF6A32AA),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                              icon: const Icon(
                                Icons.lock_reset_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Reset PW',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  })
                else
                  ...teknisiList.map(
                    (tech) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 16,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tech,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                          ),
                        ],
                      ),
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
            tier: GlassSurfaceTier.simulated,
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.apartment_rounded, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Master Unit Kerja (${units.length})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: DashboardV2Tokens.primaryText(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: units
                      .map((u) => GlassChip(label: u, selected: false))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Modul Master Aplikasi SIMRS RSAB Harapan Kita.
class AdminMasterAplikasiSection extends StatelessWidget {
  const AdminMasterAplikasiSection({
    super.key,
    required this.isDark,
    required this.remoteAplikasi,
  });

  final bool isDark;
  final List<Map<String, dynamic>> remoteAplikasi;

  @override
  Widget build(BuildContext context) {
    final accent = DashboardV2Tokens.primaryIcon(context);
    final apps = remoteAplikasi.isNotEmpty
        ? remoteAplikasi
            .map(
              (a) => (
                nama: a['nama_aplikasi']?.toString() ?? 'Aplikasi SIMRS',
                kategori: a['url']?.toString() ?? '-',
                status: 'Aktif',
              ),
            )
            .toList()
        : const [
            (
              nama: 'SIMRS SmartV1',
              kategori: 'Core Hospital System',
              status: 'Aktif',
            ),
            (
              nama: 'Portal Permintaan & Komplain IT',
              kategori: 'Helpdesk & Ticketing',
              status: 'Aktif',
            ),
            (
              nama: 'DATOL RSAB Harapan Kita',
              kategori: 'Data Online & Integrasi',
              status: 'Aktif',
            ),
            (
              nama: 'Serenic SatuSehat Bridge',
              kategori: 'Interoperabilitas Kemenkes',
              status: 'Aktif',
            ),
          ];

    return LiquidStaggeredEntrance(
      index: 1,
      child: GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.standard,
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.apps_rounded, color: accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daftar Aplikasi SIMRS (${apps.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...apps.map(
              (app) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (isDark
                              ? Colors.white
                              : DashboardV2Tokens.textPrimary)
                          .withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.web_asset_rounded, color: accent, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.nama,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: DashboardV2Tokens.primaryText(context),
                              ),
                            ),
                            Text(
                              app.kategori,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          app.status,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
