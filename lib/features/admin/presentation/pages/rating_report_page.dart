import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/network/api_error_formatter.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/core/utils/display_name_formatter.dart';

/// Helpdesk v3 — Laporan Rating Admin IT.
class RatingReportPage extends StatelessWidget {
  const RatingReportPage({super.key, this.embedded = false});

  /// Jika true, dirender langsung di dalam tab AdminDashboardPage agar bottom bar tetap tampil.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(child: _RatingReportView(embedded: embedded));
  }
}

class _RatingReportView extends ConsumerStatefulWidget {
  const _RatingReportView({required this.embedded});

  final bool embedded;

  @override
  ConsumerState<_RatingReportView> createState() => _RatingReportViewState();
}

class _RatingReportViewState extends ConsumerState<_RatingReportView>
    with WidgetsBindingObserver {
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _report = const {};
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_load);
    _startAutoRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAutoRefresh();
      _load(silent: true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _autoRefreshTimer?.cancel();
      _autoRefreshTimer = null;
    }
  }

  void _startAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && !_isLoading) {
        _load(silent: true);
      }
    });
  }

  Future<void> _selectMonth(DateTime month) async {
    final normalized = DateTime(month.year, month.month);
    if (normalized.year == _selectedMonth.year &&
        normalized.month == _selectedMonth.month) {
      return;
    }
    LiquidHaptics.selection();
    setState(() => _selectedMonth = normalized);
    await _load();
  }

  Future<void> _openMonthCalendar() async {
    final picked = await showCalendarMonthPicker(
      context,
      initialMonth: _selectedMonth,
      title: 'Pilih Periode Laporan',
    );
    if (picked != null && mounted) {
      await _selectMonth(picked);
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!mounted) return;
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final report = await ref
          .read(apiServiceProvider)
          .getRatingReport(bulan: formatApiMonth(_selectedMonth));
      if (!mounted) return;
      setState(() {
        _report = report;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = formatUserFriendlyError(
            e,
            fallback: 'Gagal memuat laporan rating. Silakan coba lagi.',
          );
          _isLoading = false;
        });
      }
    }
  }

  String _num(dynamic value) =>
      value == null ? '-' : (value is num ? value.toString() : value.toString());

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  Future<void> _openAssignRatingDetail(int assignId) async {
    LiquidHaptics.tap();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final detail = await ref
          .read(apiServiceProvider)
          .getAdminAssignKomplainDetail(assignId);
      final komplain = _asMap(detail['komplain']);
      final teknisi = _asMap(detail['teknisi']);
      final ulasanText =
          (detail['ulasan_isi'] ?? detail['ulasan'] ?? '-').toString().trim();

      String pickDate(dynamic value) {
        final s = value?.toString().trim() ?? '';
        return (s.isEmpty || s.toLowerCase() == 'null') ? '' : s;
      }

      DateTime? parseDate(String raw) {
        if (raw.isEmpty) return null;
        return DateTime.tryParse(raw.replaceFirst(' ', 'T'));
      }

      final prosesAtRaw = pickDate(
        detail['proses_at'] ?? komplain['proses_at'] ?? detail['created_at'],
      );
      var selesaiAtRaw = pickDate(
        detail['selesai_at'] ?? komplain['selesai_at'],
      );

      // Jika `assign_komplains.selesai_at` null di server, ambil waktu selesai
      // dari detail / histori komplain (`status_id == 4` / `Selesai`).
      if (selesaiAtRaw.isEmpty) {
        final komplainId = int.tryParse('${komplain['id'] ?? ''}');
        if (komplainId != null && komplainId > 0) {
          try {
            final full = await ref
                .read(apiServiceProvider)
                .admin
                .complaintDetail(komplainId);
            selesaiAtRaw = pickDate(full.detail['selesai_at']);
            if (selesaiAtRaw.isEmpty) {
              for (final h in full.history) {
                final sid = int.tryParse('${h['status_id'] ?? ''}');
                final st =
                    (h['status'] ?? h['status_name'] ?? h['nama_status'] ?? '')
                        .toString()
                        .toLowerCase();
                if (sid == 4 ||
                    (st.contains('selesai') && !st.contains('user'))) {
                  selesaiAtRaw = pickDate(h['created_at'] ?? h['tanggal']);
                  if (selesaiAtRaw.isNotEmpty) break;
                }
              }
            }
            if (selesaiAtRaw.isEmpty) {
              selesaiAtRaw = pickDate(full.detail['updated_at']);
            }
          } catch (_) {}
        }
      }
      if (selesaiAtRaw.isEmpty) {
        selesaiAtRaw = pickDate(komplain['updated_at'] ?? detail['ulasan_at']);
      }

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      String formatDuration() {
        final serverMinutes = num.tryParse('${detail['durasi_menit'] ?? ''}');
        if (serverMinutes != null && serverMinutes >= 0) {
          final mins = serverMinutes.round();
          if (mins >= 60) {
            final h = mins ~/ 60;
            final m = mins % 60;
            return m == 0 ? '$h jam' : '$h jam $m menit';
          }
          return '$mins menit';
        }
        final start = parseDate(prosesAtRaw);
        final end = parseDate(selesaiAtRaw);
        if (start != null && end != null && !end.isBefore(start)) {
          final diff = end.difference(start);
          if (diff.inMinutes < 1) {
            return diff.inSeconds > 0 ? '${diff.inSeconds} detik' : '< 1 menit';
          }
          if (diff.inMinutes >= 60) {
            final h = diff.inHours;
            final m = diff.inMinutes % 60;
            return m == 0 ? '$h jam' : '$h jam $m menit';
          }
          return '${diff.inMinutes} menit';
        }
        return '-';
      }

      await showGlassDialog<void>(
        context: context,
        title: Text('Detail Rating #${komplain['ticket_no'] ?? '-'}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow('Teknisi', '${teknisi['nama'] ?? '-'}'),
            _DetailRow('Unit Kerja', '${komplain['unit_kerja'] ?? '-'}'),
            _DetailRow('Pelapor (PIC)', '${komplain['pic'] ?? '-'}'),
            _DetailRow('Kategori', '${komplain['kategori'] ?? '-'}'),
            _DetailRow('Rating', '${detail['rating'] ?? '-'} / 5'),
            _DetailRow(
              'Kategori Ulasan',
              '${detail['ulasan_kategori'] ?? '-'}',
            ),
            _DetailRow(
              'Ulasan',
              ulasanText.isEmpty ? '-' : ulasanText,
            ),
            _DetailRow('Durasi', formatDuration()),
            _DetailRow('Diproses', prosesAtRaw.isEmpty ? '-' : prosesAtRaw),
            _DetailRow('Selesai', selesaiAtRaw.isEmpty ? '-' : selesaiAtRaw),
            _DetailRow('Dinilai Pada', '${detail['ulasan_at'] ?? '-'}'),
          ],
        ),
        actions: [
          GlassButton(
            variant: GlassButtonVariant.primary,
            label: 'Tutup',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      showGlassSnackBar(
        context,
        message: formatUserFriendlyError(
          e,
          fallback: 'Gagal memuat detail penugasan & rating.',
        ),
        backgroundColor: LiquidGlassTokens.accentRed,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final session = ref.watch(authSessionProvider);
    final currentUserId = session.userId;
    final currentUserNameLower =
        cleanDisplayName(session.displayName).trim().toLowerCase();

    bool isSelfTech({int? userId, String? name}) {
      if (currentUserId > 0 && userId != null && userId == currentUserId) {
        return true;
      }
      if (currentUserNameLower.isNotEmpty && name != null) {
        return cleanDisplayName(name).trim().toLowerCase() ==
            currentUserNameLower;
      }
      return false;
    }

    bool isSelfReview(Map<String, dynamic> row) {
      final techIds = (row['teknisi_ids'] as List? ?? const [])
          .map((e) => int.tryParse('$e'))
          .whereType<int>()
          .toList();
      if (currentUserId > 0 && techIds.contains(currentUserId)) return true;
      final techNames = (row['teknisi'] as List? ?? const [])
          .map((e) => cleanDisplayName(e.toString()).trim().toLowerCase())
          .where((n) => n.isNotEmpty);
      if (currentUserNameLower.isNotEmpty &&
          techNames.contains(currentUserNameLower)) {
        return true;
      }
      return false;
    }

    final distribution = _asMap(_report['distribution']);
    final totalRated = (_report['total_rated'] as num?)?.toDouble() ?? 0;
    final perTeknisi = (_report['per_teknisi'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    perTeknisi.sort((a, b) {
      final aSelf = isSelfTech(
        userId: int.tryParse('${a['user_id'] ?? ''}'),
        name: a['name']?.toString(),
      );
      final bSelf = isSelfTech(
        userId: int.tryParse('${b['user_id'] ?? ''}'),
        name: b['name']?.toString(),
      );
      if (aSelf != bSelf) return aSelf ? -1 : 1;
      final aAvg = num.tryParse('${a['average_rating'] ?? ''}') ?? 0;
      final bAvg = num.tryParse('${b['average_rating'] ?? ''}') ?? 0;
      final avgCmp = bAvg.compareTo(aAvg);
      if (avgCmp != 0) return avgCmp;
      final aCnt = int.tryParse('${a['count'] ?? ''}') ?? 0;
      final bCnt = int.tryParse('${b['count'] ?? ''}') ?? 0;
      final cntCmp = bCnt.compareTo(aCnt);
      if (cntCmp != 0) return cntCmp;
      return (a['name']?.toString() ?? '')
          .toLowerCase()
          .compareTo((b['name']?.toString() ?? '').toLowerCase());
    });

    final hasSelfInList = perTeknisi.any(
      (r) => isSelfTech(
        userId: int.tryParse('${r['user_id'] ?? ''}'),
        name: r['name']?.toString(),
      ),
    );
    if (session.isTechnician &&
        currentUserNameLower.isNotEmpty &&
        !hasSelfInList) {
      perTeknisi.insert(0, <String, dynamic>{
        'user_id': currentUserId > 0 ? currentUserId : null,
        'name': cleanDisplayName(session.displayName),
        'count': 0,
        'average_rating': null,
      });
    }

    final categories = _asMap(_report['categories']);
    final recent = (_report['recent'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    recent.sort((a, b) {
      final da = DateTime.tryParse(
        (a['ulasan_at']?.toString() ?? '').replaceFirst(' ', 'T'),
      );
      final db = DateTime.tryParse(
        (b['ulasan_at']?.toString() ?? '').replaceFirst(' ', 'T'),
      );
      if (da != null && db != null) return db.compareTo(da);
      if (da != null) return -1;
      if (db != null) return 1;
      return 0;
    });

    final accent = DashboardV2Tokens.primaryIcon(context);
    final children = <Widget>[
      GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.simulated,
        borderRadius: BorderRadius.circular(18),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Bulan sebelumnya',
              onPressed: () => _selectMonth(
                DateTime(_selectedMonth.year, _selectedMonth.month - 1),
              ),
              icon: Icon(
                Icons.chevron_left_rounded,
                color: DashboardV2Tokens.primaryText(context),
              ),
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Pilih periode bulan dari kalender',
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openMonthCalendar,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.18)
                            : accent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 18,
                          color: accent,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            formatIndonesianMonthYear(_selectedMonth),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: DashboardV2Tokens.primaryText(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Bulan berikutnya',
              onPressed: () => _selectMonth(
                DateTime(_selectedMonth.year, _selectedMonth.month + 1),
              ),
              icon: Icon(
                Icons.chevron_right_rounded,
                color: DashboardV2Tokens.primaryText(context),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (_isLoading)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(
              color: DashboardV2Tokens.primaryIcon(context),
            ),
          ),
        )
      else if (_error != null)
        GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Column(
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 34,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              const SizedBox(height: 12),
              GlassButton(
                variant: GlassButtonVariant.glass,
                icon: Icons.refresh_rounded,
                onPressed: _load,
                label: 'Coba Lagi',
              ),
            ],
          ),
        )
      else ...[
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Rata-rata',
                value: _num(_report['average_rating']),
                icon: Icons.star_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Total ulasan',
                value: _num(_report['total_rated']),
                icon: Icons.rate_review_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Distribusi Rating',
          children: [
            for (var star = 5; star >= 1; star--)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 58,
                      child: Text(
                        '$star bintang',
                        style: TextStyle(
                          fontSize: 12,
                          color: DashboardV2Tokens.subtitleText(context),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: totalRated > 0
                              ? ((distribution[star.toString()] as num?)
                                          ?.toDouble() ??
                                      0) /
                                  totalRated
                              : 0,
                          minHeight: 7,
                          backgroundColor: DashboardV2Tokens.primaryIcon(context)
                              .withValues(alpha: 0.12),
                          color: DashboardV2Tokens.primaryIcon(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${distribution[star.toString()] ?? 0}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Penilaian per Teknisi',
          children: perTeknisi.isEmpty
              ? [
                  Text(
                    'Belum ada ulasan pada bulan ini.',
                    style: TextStyle(
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ]
              : perTeknisi.map((row) {
                  final isSelf = isSelfTech(
                    userId: int.tryParse('${row['user_id'] ?? ''}'),
                    name: row['name']?.toString(),
                  );
                  final count = int.tryParse('${row['count'] ?? 0}') ?? 0;
                  final avgRaw = row['average_rating'];
                  final scoreText = (avgRaw == null || count == 0)
                      ? 'Belum ada ulasan (0)'
                      : '${_num(avgRaw)} / 5 ($count)';
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: EdgeInsets.symmetric(
                      horizontal: isSelf ? 10 : 4,
                      vertical: isSelf ? 8 : 4,
                    ),
                    decoration: isSelf
                        ? BoxDecoration(
                            color: accent.withValues(
                              alpha: isDark ? 0.18 : 0.10,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accent.withValues(
                                alpha: isDark ? 0.45 : 0.35,
                              ),
                            ),
                          )
                        : null,
                    child: Row(
                      children: [
                        Icon(
                          isSelf
                              ? Icons.person_rounded
                              : Icons.person_outline_rounded,
                          size: 18,
                          color: isSelf
                              ? accent
                              : DashboardV2Tokens.subtitleText(context),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  row['name']?.toString() ?? '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelf
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isSelf) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'Anda',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          scoreText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                isSelf ? FontWeight.w700 : FontWeight.w500,
                            color: isSelf
                                ? accent
                                : DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Kategori Ulasan',
          children: categories.isEmpty
              ? [
                  Text(
                    'Belum ada kategori tercatat.',
                    style: TextStyle(
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ]
              : categories.entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(entry.key.toString())),
                          Text(
                            '${entry.value}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Ulasan Terbaru (Semua Akun)',
          children: recent.isEmpty
              ? [
                  Text(
                    'Belum ada ulasan.',
                    style: TextStyle(
                      color: DashboardV2Tokens.subtitleText(context),
                    ),
                  ),
                ]
              : recent.map((row) {
                  final techList = (row['teknisi'] as List? ?? [])
                      .map((e) => e.toString().trim())
                      .where((name) => name.isNotEmpty)
                      .toList();
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  final assignId = int.tryParse('${row['assign_id']}');
                  final isMine = isSelfReview(row);
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: assignId != null && assignId > 0
                        ? () => _openAssignRatingDetail(assignId)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '#${row['ticket_no']} • ${row['rating']}/5 • '
                                  '${row['ulasan_kategori'] ?? '-'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (isMine)
                                Container(
                                  margin: const EdgeInsets.only(right: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(
                                      alpha: isDark ? 0.28 : 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Anda',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              if (assignId != null && assignId > 0)
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: DashboardV2Tokens.subtitleText(context),
                                ),
                            ],
                          ),
                          if (techList.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 6,
                              runSpacing: 5,
                              children: techList
                                  .map(
                                    (name) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: DashboardV2Tokens.primaryIcon(
                                          context,
                                        ).withValues(alpha: isDark ? 0.18 : 0.10),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        name,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: DashboardV2Tokens.primaryIcon(
                                            context,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          if ((row['ulasan']?.toString() ?? '').isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              row['ulasan'].toString(),
                              style: TextStyle(
                                fontSize: 12,
                                color: DashboardV2Tokens.subtitleText(context),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
        ),
      ],
    ];

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }

    return GlassScaffold(
      appBar: const GlassAppBar(
        title: Text('Laporan Rating'),
        subtitle: Text('Penilaian pelapor terhadap layanan IT'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: DashboardV2Tokens.primaryIcon(context), size: 22),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: DashboardV2Tokens.subtitleText(context),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: DashboardV2Tokens.primaryText(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
