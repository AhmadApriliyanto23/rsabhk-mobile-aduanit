import 'package:flutter/material.dart';

import '../../../../core/ui/components/components.dart';

/// Modul Monitoring Smart (SmartV1, DATOL, Java(P), Java(S) & Database SMART).
class AdminMonitoringSmartSection extends StatelessWidget {
  const AdminMonitoringSmartSection({
    super.key,
    required this.isDark,
    required this.isLoading,
    required this.nowLabel,
    required this.remoteData,
    required this.onCancelQuery,
    this.onCancelPid,
  });

  final bool isDark;
  final bool isLoading;
  final String nowLabel;
  final Map<String, dynamic>? remoteData;
  final void Function(String mode, String label) onCancelQuery;
  final void Function(int pid)? onCancelPid;

  @override
  Widget build(BuildContext context) {
    final healthMap = Map<String, dynamic>.from(
      remoteData?['health'] as Map? ?? const {},
    );
    final appsMap = Map<String, dynamic>.from(
      (remoteData?['apps'] ?? healthMap['apps'] ?? healthMap) as Map? ??
          const {},
    );
    final dbMap = Map<String, dynamic>.from(
      (remoteData?['database'] ?? healthMap['database']) as Map? ?? const {},
    );
    final queriesList = (remoteData?['queries'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    ({
      String title,
      String? tag,
      bool isOk,
      String statusCode,
      String latency,
      String checkedAt,
    }) parseApp(
      String key,
      String title, {
      String? tag,
    }) {
      final raw = appsMap[key];
      if (raw is Map) {
        final isOk = raw['is_ok'] == true;
        final code = raw['status_code']?.toString() ?? '-';
        final lat = raw['latency_ms'] != null ? '${raw['latency_ms']} ms' : '-';
        final checked = raw['checked_at']?.toString() ?? nowLabel;
        return (
          title: title,
          tag: tag,
          isOk: isOk,
          statusCode: code,
          latency: lat,
          checkedAt: checked,
        );
      }
      // Jangan menampilkan kondisi "SEHAT" palsu saat data API tidak tersedia.
      return (
        title: title,
        tag: tag,
        isOk: false,
        statusCode: '-',
        latency: '-',
        checkedAt: nowLabel,
      );
    }

    final services = [
      parseApp('smartV1', 'Monitoring SmartV1', tag: 'Apache'),
      parseApp('daftarOnline', 'Monitoring DATOL'),
      parseApp('monitoringJavaP', 'Monitoring Java(P)'),
      parseApp('monitoringJavaS', 'Monitoring Java(S)'),
    ];

    final dbOk = dbMap.isEmpty ? true : (dbMap['ok'] == true);
    final dbLastUpdated = dbMap['last_updated']?.toString() ?? nowLabel;
    final dbActiveTotal = dbMap['active_total']?.toString() ?? '0';
    final dbOver2Min = dbMap['active_over_2min']?.toString() ?? '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: LinearProgressIndicator(minHeight: 3),
          ),
        LiquidStaggeredEntrance(
          index: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 340;
              final cardWidth = twoCols
                  ? (constraints.maxWidth - 10) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: services.map((svc) {
                  final badgeBg = svc.isOk
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEE2E2);
                  final badgeFg = svc.isOk
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C);

                  return SizedBox(
                    width: cardWidth,
                    child: GlassSurface(
                      variant: GlassSurfaceVariant.frosted,
                      tier: GlassSurfaceTier.simulated,
                      borderRadius: BorderRadius.circular(22),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            svc.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                          if (svc.tag != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0284C7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                svc.tag!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(
                                  svc.isOk
                                      ? Icons.check_circle_rounded
                                      : Icons.error_rounded,
                                  size: 17,
                                  color: badgeFg,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      svc.isOk ? 'SEHAT' : 'GANGGUAN',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: badgeFg,
                                      ),
                                    ),
                                    Text(
                                      'Last check: ${svc.checkedAt}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: DashboardV2Tokens.subtitleText(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            height: 1,
                            color: (isDark
                                    ? Colors.white
                                    : DashboardV2Tokens.textPrimary)
                                .withValues(alpha: 0.08),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Status Code',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                svc.statusCode,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: DashboardV2Tokens.primaryText(context),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Latency',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DashboardV2Tokens.subtitleText(
                                      context,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                svc.latency,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: DashboardV2Tokens.primaryText(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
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
                Row(
                  children: [
                    Icon(
                      Icons.storage_rounded,
                      size: 20,
                      color: DashboardV2Tokens.primaryIcon(context),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Monitoring Database SMART',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: DashboardV2Tokens.primaryText(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _DbMetricTile(
                  isDark: isDark,
                  title: 'Cek Status',
                  subtitle: 'Terakhir update: $dbLastUpdated',
                  value: dbOk ? 'Normal' : 'Offline',
                ),
                const SizedBox(height: 8),
                _DbMetricTile(
                  isDark: isDark,
                  title: 'Total Koneksi Active',
                  subtitle: 'Koneksi aktif PostgreSQL SMART',
                  value: dbActiveTotal,
                ),
                const SizedBox(height: 8),
                _DbMetricTile(
                  isDark: isDark,
                  title: 'Query berjalan diatas 2 menit',
                  subtitle: 'Long-running query terdeteksi',
                  value: dbOver2Min,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GlassButton(
                      variant: GlassButtonVariant.primary,
                      label: 'Cancel All Query > 1 Menit',
                      onPressed: () => onCancelQuery(
                        'over_1min',
                        'Cancel All Query > 1 Menit',
                      ),
                    ),
                    GlassButton(
                      variant: GlassButtonVariant.glass,
                      label: 'Cancel All Query > 2 Menit',
                      onPressed: () => onCancelQuery(
                        'over_2min',
                        'Cancel All Query > 2 Menit',
                      ),
                    ),
                    GlassButton(
                      variant: GlassButtonVariant.destructive,
                      label: 'Cancel All',
                      onPressed: () =>
                          onCancelQuery('all', 'Cancel All Query'),
                    ),
                  ],
                ),
                if (queriesList.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Daftar Query Aktif (${queriesList.length})',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: DashboardV2Tokens.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final q in queriesList.take(12)) ...[
                    Builder(
                      builder: (context) {
                        final pid = int.tryParse('${q['pid']}');
                        final dur =
                            (q['duration'] ?? q['elapsed'] ?? q['state'] ?? '-')
                                .toString();
                        final sql =
                            (q['query'] ?? q['sql'] ?? '-').toString().trim();
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.white.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: (isDark
                                      ? Colors.white
                                      : DashboardV2Tokens.iconPrimary)
                                  .withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PID ${pid ?? '-'} • $dur',
                                      style: TextStyle(
                                        fontSize: 12.5,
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
                                      sql,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: DashboardV2Tokens.subtitleText(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (pid != null &&
                                  pid > 0 &&
                                  onCancelPid != null)
                                IconButton(
                                  tooltip: 'Cancel PID $pid',
                                  onPressed: () => onCancelPid!(pid),
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 20,
                                    color: Color(0xFFB91C1C),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DbMetricTile extends StatelessWidget {
  const _DbMetricTile({
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final bool isDark;
  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (isDark ? Colors.white : DashboardV2Tokens.iconPrimary)
              .withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.primaryText(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: DashboardV2Tokens.primaryIcon(context),
            ),
          ),
        ],
      ),
    );
  }
}
