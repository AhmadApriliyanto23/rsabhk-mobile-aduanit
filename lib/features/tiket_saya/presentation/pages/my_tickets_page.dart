import 'dart:async';

import 'package:flutter/material.dart';
import 'package:req_rsab/features/status/presentation/pages/unit_request_detail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/ensure_provider_scope.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/config/feature_flags.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/core/ui/shell/glass_app_bar.dart';
import 'package:req_rsab/core/ui/shell/glass_scaffold.dart';
import 'package:req_rsab/core/ui/tokens/liquid_glass_tokens.dart';
import 'package:req_rsab/core/utils/display_name_formatter.dart';
import 'package:req_rsab/features/teknisi/presentation/widgets/teknisi_ticket_detail_sheet.dart';
import 'package:req_rsab/services/api_service.dart';

/// Helpdesk v3 — halaman "Tiket Saya".
/// Menampilkan tiket milik pengguna yang login beserta banner rating
/// (Selesai TL) dan aksi "Belum tuntas" untuk membuka ulang tiket.
class MyTicketsPage extends StatelessWidget {
  const MyTicketsPage({super.key, this.embedded = false});

  /// Jika true, dirender langsung di dalam tab HomePage User agar bottom bar tetap tampil.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return EnsureProviderScope(child: _MyTicketsView(embedded: embedded));
  }
}

class _MyTicketsView extends ConsumerStatefulWidget {
  const _MyTicketsView({required this.embedded});

  final bool embedded;

  @override
  ConsumerState<_MyTicketsView> createState() => _MyTicketsViewState();
}

class _MyTicketsViewState extends ConsumerState<_MyTicketsView>
    with WidgetsBindingObserver {
  static const List<String> ratingCategories = [
    'Sangat Buruk',
    'Buruk',
    'Cukup',
    'Baik',
    'Baik Sekali',
  ];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  MyTicketsResult? _result;
  List<Map<String, dynamic>> _tickets = [];
  int _currentPage = 1;
  int _lastPage = 1;
  String? _busyKey;
  String _activeFilter = 'all';
  String _kind = 'Semua tiket';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_load);
    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _load(silent: true),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load(silent: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoRefreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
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
      final session = ref.read(authSessionProvider);
      final result = await ref.read(apiServiceProvider).getMyTickets(
            page: 1,
            userId: session.userId,
            accountName: (session.profile?.name.isNotEmpty ?? false)
                ? session.profile!.name
                : session.displayName,
            accountPhone: session.profile?.noTelepon,
            accountEmail: (session.profile?.email.isNotEmpty ?? false)
                ? session.profile!.email
                : session.email,
            accountUsername: session.username,
          );
      if (!mounted) return;
      final meta = result.meta;
      setState(() {
        _result = result;
        _tickets = List<Map<String, dynamic>>.from(result.tickets);
        _currentPage = (meta['current_page'] as num?)?.toInt() ?? 1;
        _lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = 'Gagal memuat tiket: $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _currentPage >= _lastPage) return;
    setState(() => _isLoadingMore = true);
    try {
      final nextPage = _currentPage + 1;
      final session = ref.read(authSessionProvider);
      final result = await ref.read(apiServiceProvider).getMyTickets(
            page: nextPage,
            userId: session.userId,
            accountName: (session.profile?.name.isNotEmpty ?? false)
                ? session.profile!.name
                : session.displayName,
            accountPhone: session.profile?.noTelepon,
            accountEmail: (session.profile?.email.isNotEmpty ?? false)
                ? session.profile!.email
                : session.email,
            accountUsername: session.username,
          );
      if (!mounted) return;
      final existingKeys = _tickets
          .map((t) =>
              t['key']?.toString() ?? '${t['jenis']}-${t['ticket_no']}')
          .toSet();
      final incoming = result.tickets.where((t) {
        final k = t['key']?.toString() ?? '${t['jenis']}-${t['ticket_no']}';
        return existingKeys.add(k);
      }).toList();
      final meta = result.meta;
      setState(() {
        _tickets = [..._tickets, ...incoming];
        _currentPage = (meta['current_page'] as num?)?.toInt() ?? nextPage;
        _lastPage = (meta['last_page'] as num?)?.toInt() ?? _lastPage;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      showGlassSnackBar(
        context,
        message: 'Gagal memuat halaman berikutnya: $e',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  void _toggleFilter(String filter) {
    LiquidHaptics.selection();
    setState(() {
      _kind = filter == 'in_progress' ? 'Semua tiket' : 'Komplain';
      _activeFilter = _activeFilter == filter ? 'all' : filter;
    });
  }

  bool _matchesStatusFilter(Map<String, dynamic> t, String filterKey) {
    final statusId = int.tryParse('${t['status_id'] ?? t['status_form']}') ?? 0;
    final isPermintaan =
        (t['jenis']?.toString().toLowerCase() ?? '') == 'permintaan';
    final isRated = (num.tryParse('${t['rating']}') ?? 0) > 0 ||
        (t['ulasan_at']?.toString().trim().isNotEmpty ?? false);
    return switch (filterKey) {
      'needs_rating' => t['can_review'] == true,
      'rated' => isRated,
      'in_progress' => isPermintaan
          ? (statusId == 1 || statusId == 2)
          : (statusId == 1 || statusId == 2 || statusId == 3 || statusId == 8),
      'done' => isPermintaan
          ? (statusId == 3 ||
              statusId == 4 ||
              statusId == 5 ||
              statusId == 6 ||
              statusId == 7 ||
              _isCancelledTicket(t))
          : ((statusId == 4 && isRated) ||
              statusId == 5 ||
              statusId == 6 ||
              statusId == 7 ||
              _isCancelledTicket(t)),
      _ => true,
    };
  }

  int _countForStatusFilter(String filterKey) {
    final query = _searchQuery.trim().toLowerCase();
    return _tickets.where((t) {
      if (_kind != 'Semua tiket' &&
          t['jenis']?.toString().trim().toLowerCase() != _kind.toLowerCase()) {
        return false;
      }
      if (!_matchesStatusFilter(t, filterKey)) return false;
      if (query.isEmpty) return true;
      final haystack = [
        t['ticket_no'],
        t['kerusakan'],
        t['permintaan'],
        t['unit_kerja'],
        t['status'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return haystack.contains(query);
    }).length;
  }

  List<Map<String, dynamic>> _filteredTickets() {
    final query = _searchQuery.trim().toLowerCase();
    return _tickets.where((t) {
      if (_kind != 'Semua tiket' &&
          t['jenis']?.toString().trim().toLowerCase() != _kind.toLowerCase()) {
        return false;
      }
      if (!_matchesStatusFilter(t, _activeFilter)) return false;
      if (query.isEmpty) return true;
      final haystack = [
        t['ticket_no'],
        t['kerusakan'],
        t['permintaan'],
        t['unit_kerja'],
        t['status'],
      ].map((v) => v?.toString().toLowerCase() ?? '').join(' ');
      return haystack.contains(query);
    }).toList();
  }

  List<String> _technicianNames(Map<String, dynamic> ticket) {
    final raw = ticket['rating_teknisi'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => cleanDisplayName(e['name']?.toString() ?? ''))
        .where((name) => name.isNotEmpty)
        .toList();
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '-';
    final text = raw.toString();
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return text;
    final local = parsed.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  String _starLabel(int stars) => switch (stars) {
        1 => 'Sangat Kurang',
        2 => 'Kurang Memuaskan',
        3 => 'Cukup Baik',
        4 => 'Baik & Membantu',
        5 => 'Sangat Memuaskan',
        _ => 'Ketuk bintang untuk memberi nilai (1–5)',
      };

  Future<void> _showUserCompleteDialog(Map<String, dynamic> ticket) async {
    final ticketNo = ticket['ticket_no']?.toString() ?? '';
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool submitting = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (innerCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Selesaikan Komplain #$ticketNo',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Masukkan 4 digit terakhir nomor telepon pelapor untuk memverifikasi penyelesaian mandiri.',
                        style: TextStyle(fontSize: 12.5, height: 1.35),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        decoration: const InputDecoration(
                          labelText: '4 Digit Terakhir No. HP *',
                          hintText: 'Contoh: 7890',
                        ),
                        validator: (v) {
                          final trimmed = (v ?? '').trim();
                          if (trimmed.length != 4 ||
                              int.tryParse(trimmed) == null) {
                            return 'Masukkan tepat 4 angka terakhir No. HP';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: noteCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Keterangan Selesai *',
                          hintText: 'Contoh: Sudah normal kembali setelah restart',
                        ),
                        validator: (v) => (v == null || v.trim().length < 3)
                            ? 'Keterangan minimal 3 karakter'
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      submitting ? null : () => Navigator.pop(dialogCtx, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          setDialogState(() => submitting = true);
                          FocusManager.instance.primaryFocus?.unfocus();
                          try {
                            await ref
                                .read(apiServiceProvider)
                                .userCompleteKomplain(
                                  ticketNo: ticketNo,
                                  komplainId: ticket['komplain_id'] ?? ticket['id'],
                                  validasiNohp: phoneCtrl.text.trim(),
                                  keteranganSelesai: noteCtrl.text.trim(),
                                );
                            if (dialogCtx.mounted) {
                              Navigator.pop(dialogCtx, true);
                            }
                          } catch (e) {
                            if (dialogCtx.mounted) {
                              setDialogState(() => submitting = false);
                            }
                            if (mounted) {
                              showGlassSnackBar(
                                context,
                                message: 'Gagal menyelesaikan komplain: $e',
                                icon: Icons.error_outline_rounded,
                              );
                            }
                          }
                        },
                  child: Text(submitting ? 'Menyimpan...' : 'Simpan Selesai'),
                ),
              ],
            );
          },
        );
      },
    );

    Future<void>.delayed(const Duration(milliseconds: 350), () {
      phoneCtrl.dispose();
      noteCtrl.dispose();
    });

    if (saved == true && mounted) {
      showGlassSnackBar(
        context,
        message: 'Komplain #$ticketNo berhasil diselesaikan.',
        icon: Icons.check_circle_rounded,
      );
      await _load();
    }
  }

  Future<void> _showRatingDialog(Map<String, dynamic> ticket) async {
    final ticketNo = ticket['ticket_no']?.toString() ?? '';
    final technicians = _technicianNames(ticket);
    int selectedStars = 0;
    final selectedCategories = <String>{};
    final commentController = TextEditingController();
    bool isSubmitting = false;
    String? inlineError;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final media = MediaQuery.of(sheetCtx);
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final surface = isDark ? const Color(0xFF0F1E2E) : Colors.white;
        final textPrimary = isDark ? Colors.white : const Color(0xFF041434);
        final textMuted =
            isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
        final cardBg =
            isDark ? const Color(0xFF172B3F) : const Color(0xFFF8FAFC);
        final border =
            isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
        const accentTeal = Color(0xFF00796B);

        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 540,
                maxHeight: media.size.height * 0.88,
              ),
              child: Material(
                color: surface,
                elevation: 16,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                clipBehavior: Clip.antiAlias,
                child: StatefulBuilder(
                  builder: (ctx, setModalState) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: border,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        // Sticky Header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.star_rounded,
                                  color: Color(0xFFD97706),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Beri Penilaian Layanan',
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Tiket #$ticketNo',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: accentTeal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tutup',
                                onPressed: isSubmitting
                                    ? null
                                    : () => Navigator.pop(ctx, false),
                                icon:
                                    Icon(Icons.close_rounded, color: textMuted),
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: border),
                        // Scrollable Body
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Teknisi yang dinilai
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: border),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.engineering_rounded,
                                        size: 20,
                                        color: accentTeal,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              technicians.length > 1
                                                  ? 'Teknisi yang Dinilai (${technicians.length} orang)'
                                                  : 'Teknisi yang Dinilai',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            if (technicians.isEmpty)
                                              Text(
                                                'Tim Helpdesk IT RSAB',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: textPrimary,
                                                ),
                                              )
                                            else
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: technicians
                                                    .map(
                                                      (name) => Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 9,
                                                          vertical: 4,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: accentTeal
                                                              .withValues(
                                                            alpha: isDark
                                                                ? 0.22
                                                                : 0.11,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(10),
                                                        ),
                                                        child: Text(
                                                          name,
                                                          style: TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: textPrimary,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Bintang 1-5
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: border),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: List.generate(5, (index) {
                                          final star = index + 1;
                                          final active = star <= selectedStars;
                                          return IconButton(
                                            tooltip: '$star bintang',
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            onPressed: isSubmitting
                                                ? null
                                                : () => setModalState(() {
                                                      selectedStars = star;
                                                      inlineError = null;
                                                    }),
                                            icon: Icon(
                                              active
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              color: active
                                                  ? const Color(0xFFF59E0B)
                                                  : textMuted.withValues(
                                                      alpha: 0.45,
                                                    ),
                                              size: 36,
                                            ),
                                          );
                                        }),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _starLabel(selectedStars),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: selectedStars > 0
                                              ? const Color(0xFFD97706)
                                              : textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Multi-select Kategori
                                Text(
                                  'Kategori Penilaian (Boleh pilih lebih dari satu) *',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: ratingCategories.map((category) {
                                    final isSelected =
                                        selectedCategories.contains(category);
                                    return FilterChip(
                                      label: Text(category),
                                      selected: isSelected,
                                      showCheckmark: true,
                                      checkmarkColor: accentTeal,
                                      selectedColor: const Color(0xFF00B9AD)
                                          .withValues(alpha: 0.16),
                                      backgroundColor: cardBg,
                                      side: BorderSide(
                                        color: isSelected
                                            ? const Color(0xFF00B9AD)
                                            : border,
                                        width: isSelected ? 1.5 : 1,
                                      ),
                                      labelStyle: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? accentTeal
                                            : textPrimary,
                                      ),
                                      onSelected: isSubmitting
                                          ? null
                                          : (selected) {
                                              setModalState(() {
                                                if (selected) {
                                                  selectedCategories
                                                      .add(category);
                                                } else {
                                                  selectedCategories
                                                      .remove(category);
                                                }
                                                inlineError = null;
                                              });
                                            },
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Ulasan / Komentar Tambahan (Opsional)',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: commentController,
                                  minLines: 2,
                                  maxLines: 4,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText:
                                        'Tulis masukan untuk layanan IT kami...',
                                    hintStyle: TextStyle(
                                      fontSize: 13.5,
                                      color: textMuted,
                                    ),
                                    filled: true,
                                    fillColor: cardBg,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: border),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: border),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF00B9AD),
                                        width: 1.8,
                                      ),
                                    ),
                                  ),
                                ),
                                if (inlineError != null) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDC2626)
                                          .withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFDC2626)
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Text(
                                      inlineError!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFDC2626),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        Divider(height: 1, color: border),
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: isSubmitting
                                        ? null
                                        : () => Navigator.pop(ctx, false),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      foregroundColor: textPrimary,
                                      side: BorderSide(color: border),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: const Text(
                                      'Batal',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: FilledButton(
                                    onPressed: isSubmitting
                                        ? null
                                        : () async {
                                            if (selectedStars == 0) {
                                              setModalState(() => inlineError =
                                                  'Pilih jumlah bintang (1–5) terlebih dahulu.');
                                              return;
                                            }
                                            if (selectedCategories.isEmpty) {
                                              setModalState(() => inlineError =
                                                  'Pilih minimal 1 kategori penilaian.');
                                              return;
                                            }
                                            setModalState(() {
                                              isSubmitting = true;
                                              inlineError = null;
                                            });
                                            try {
                                              final cats =
                                                  selectedCategories.toList();
                                              await ref
                                                  .read(apiServiceProvider)
                                                  .submitUlasan(
                                                    ticketNo: ticketNo,
                                                    komplainId: ticket['komplain_id'] ?? ticket['id'],
                                                    rating: selectedStars,
                                                    ulasanKategori:
                                                        cats.join(', '),
                                                    ulasanKategoris: cats,
                                                    ulasan: commentController
                                                        .text
                                                        .trim(),
                                                  );
                                              if (ctx.mounted) {
                                                Navigator.pop(ctx, true);
                                              }
                                            } on ApiException catch (e) {
                                              if (ctx.mounted) {
                                                setModalState(() {
                                                  isSubmitting = false;
                                                  inlineError = e.message;
                                                });
                                              }
                                            } catch (e) {
                                              if (ctx.mounted) {
                                                setModalState(() {
                                                  isSubmitting = false;
                                                  inlineError =
                                                      'Gagal mengirim ulasan: $e';
                                                });
                                              }
                                            }
                                          },
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      backgroundColor: accentTeal,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    child: isSubmitting
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Kirim Penilaian',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );

    FocusManager.instance.primaryFocus?.unfocus();
    Future.delayed(const Duration(milliseconds: 400), commentController.dispose);

    if (saved == true && mounted) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Terima kasih, penilaian Anda berhasil disimpan.',
        icon: Icons.check_circle_rounded,
      );
      await _load();
    }
  }

  Future<void> _showReopenDialog(Map<String, dynamic> ticket) async {
    final ticketNo = ticket['ticket_no']?.toString() ?? '';
    final alasanController = TextEditingController();
    bool isSubmitting = false;

    final saved = await showGlassDialog<bool>(
      context: context,
      title: Text('Belum Tuntas #$ticketNo'),
      content: StatefulBuilder(
        builder: (ctx, setModalState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jelaskan kendala yang masih berlanjut. Tiket akan kembali '
                'ke status Proses untuk ditindaklanjuti teknisi.',
                style: TextStyle(
                  fontSize: 13,
                  color: DashboardV2Tokens.subtitleText(ctx),
                ),
              ),
              const SizedBox(height: 12),
              GlassTextFormField(
                controller: alasanController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Printer masih macet setelah dibersihkan...',
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        Expanded(
          child: GlassButton(
            variant: GlassButtonVariant.glass,
            onPressed: () => Navigator.pop(context, false),
            label: 'Batal',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: StatefulBuilder(
            builder: (ctx, setBtnState) => GlassButton(
              variant: GlassButtonVariant.primary,
              isLoading: isSubmitting,
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final alasan = alasanController.text.trim();
                      if (alasan.length < 5) {
                        showGlassSnackBar(
                          ctx,
                          message: 'Alasan minimal 5 karakter.',
                          icon: Icons.error_outline_rounded,
                        );
                        return;
                      }
                      setBtnState(() => isSubmitting = true);
                      try {
                        await ref.read(apiServiceProvider).reopenKomplain(
                              ticketNo: ticketNo,
                              alasan: alasan,
                            );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setBtnState(() => isSubmitting = false);
                        if (mounted) {
                          showGlassSnackBar(
                            context,
                            message: 'Gagal membuka ulang tiket: $e',
                            icon: Icons.error_outline_rounded,
                          );
                        }
                      }
                    },
              label: 'Buka Ulang',
            ),
          ),
        ),
      ],
    );
    // Tunda dispose agar tidak bentrok dengan animasi tutup dialog (180ms).
    Future.delayed(const Duration(milliseconds: 300), alasanController.dispose);

    if (saved == true && mounted) {
      LiquidHaptics.confirm();
      showGlassSnackBar(
        context,
        message: 'Tiket dibuka ulang. Teknisi akan menindaklanjuti.',
        icon: Icons.check_circle_rounded,
      );
      await _load();
    }
  }

  Future<void> _viewPendingNoteTxt(Map<String, dynamic> ticket) async {
    final no = ticket['ticket_no']?.toString() ?? '';
    try {
      final data = await ref.read(apiServiceProvider).getPendingNoteTxt(no);
      if (!mounted) return;
      final content = data['content']?.toString() ?? '-';
      final filename = data['filename']?.toString() ?? 'catatan-$no.txt';
      await showGlassDialog<void>(
        context: context,
        title: Text(filename),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
            ),
          ),
        ),
        actions: [
          GlassButton(
            variant: GlassButtonVariant.primary,
            onPressed: () => Navigator.pop(context),
            label: 'Tutup',
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal memuat file catatan teks: $e',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  bool _isCancelledTicket(Map<String, dynamic> ticket) {
    final sid = int.tryParse('${ticket['status_id'] ?? ticket['status_form']}');
    if (sid == 5) return true;
    final st = (ticket['display_status'] ?? ticket['status'] ?? '')
        .toString()
        .toLowerCase();
    return st.contains('batal') || st.contains('tolak');
  }

  String _resolveCardStatusLabel(Map<String, dynamic> ticket) {
    if (_isCancelledTicket(ticket)) return 'Dibatalkan';
    final isPermintaan =
        (ticket['jenis']?.toString().toLowerCase() ?? '') == 'permintaan';
    final sid = int.tryParse('${ticket['status_id'] ?? ticket['status_form']}');
    if (!isPermintaan && sid == 4) {
      final isRated = (num.tryParse('${ticket['rating']}') ?? 0) > 0 ||
          (ticket['ulasan_at']?.toString().trim().isNotEmpty ?? false);
      return isRated ? 'Selesai' : 'Menunggu Rating';
    }
    if (!isPermintaan && sid == 7) return 'Selesai oleh User';
    final display = extractStatusLabel(ticket['display_status']);
    if (display.isNotEmpty) return display;
    final raw = extractStatusLabel(ticket['status']);
    if (raw.isNotEmpty) return raw;
    return switch (sid) {
      1 => 'Dibuat',
      2 => 'Proses',
      3 => isPermintaan ? 'Selesai' : 'Pending',
      4 => isPermintaan ? 'Ditolak' : 'Menunggu Rating',
      5 => 'Dibatalkan',
      6 => 'Hangus',
      7 => 'Selesai oleh User',
      8 => 'Ditugaskan',
      _ => '-',
    };
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canReview = ticket['can_review'] == true;
    final canReopen =
        FeatureFlags.enableReopenKomplain && ticket['can_reopen'] == true;
    final key = ticket['key']?.toString() ??
        '${ticket['jenis']}-${ticket['ticket_no']}';
    final busy = _busyKey == key;

    return GlassSurface(
      variant: GlassSurfaceVariant.frosted,
      tier: GlassSurfaceTier.simulated,
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () async {
        if (ticket['jenis']?.toString().trim().toLowerCase() == 'permintaan') {
          await showUnitRequest(context, ref.read(apiServiceProvider), ticket);
          return;
        }
        var detail = Map<String, dynamic>.from(ticket);
        final ticketNo = ticket['ticket_no']?.toString().trim() ?? '';
        if (ticketNo.isNotEmpty) {
          try {
            final full = await ref
                .read(apiServiceProvider)
                .getKomplainStatus(ticketNo);
            detail = {...detail, ...full.detail};
          } catch (_) {
            if ((detail['keterangan']?.toString().trim() ?? '').isEmpty) {
              try {
                final note =
                    await ref.read(apiServiceProvider).getKeteranganKomplain(
                          ticketNo,
                          id: ticket['komplain_id'] ?? ticket['id'],
                        );
                detail = {...detail, 'keterangan': note};
              } on ApiException catch (e) {
                if (!mounted) return;
                showGlassSnackBar(context, message: e.message);
              }
            }
          }
          if (!mounted) return;
        }
        final hasPendingNote =
            ((detail['pending_note'] ?? detail['keterangan_pending'])
                        ?.toString() ??
                    '')
                .trim()
                .isNotEmpty;
        showTeknisiTicketDetailSheet(
          context,
          ticket: detail,
          onViewPendingTxt: (FeatureFlags.enablePendingNoteTxt && hasPendingNote)
              ? () => _viewPendingNoteTxt(ticket)
              : null,
          actionBar: (canReview || canReopen)
              ? Row(
                  children: [
                    if (canReopen)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _showReopenDialog(ticket);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Belum Tuntas'),
                        ),
                      ),
                    if (canReview && canReopen) const SizedBox(width: 10),
                    if (canReview)
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showRatingDialog(ticket);
                          },
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            backgroundColor: const Color(0xFF00796B),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.star_rounded, size: 18),
                          label: const Text(
                            'Beri Rating',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                )
              : null,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ticket['jenis'] == 'Permintaan'
                    ? Icons.description_outlined
                    : Icons.build_outlined,
                size: 18,
                color: DashboardV2Tokens.primaryIcon(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '#${ticket['ticket_no']}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                  ),
                ),
              ),
              TicketStatusBadge(
                status: _resolveCardStatusLabel(ticket),
              ),
            ],
          ),
          if (_isCancelledTicket(ticket)) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626)
                    .withValues(alpha: isDark ? 0.18 : 0.09),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cancel_outlined,
                    size: 15,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      (ticket['keterangan_batal']?.toString().trim().isNotEmpty ==
                              true)
                          ? 'Dibatalkan: ${ticket['keterangan_batal'].toString().trim()}'
                          : 'Tiket ini telah dibatalkan.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            (ticket['kerusakan'] ?? ticket['permintaan'] ?? 'Tiket IT').toString(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Dibuat: ${_formatDate(ticket['created_at'])}  •  Unit: '
            '${ticket['unit_kerja'] ?? '-'}',
            style: TextStyle(
              fontSize: 12,
              color: DashboardV2Tokens.subtitleText(context),
            ),
          ),
          if (ticket['is_expired'] == true ||
              ((ticket['remaining_seconds'] as num?)?.toInt() ?? 0) > 0) ...[
            const SizedBox(height: 8),
            TicketCountdownBadge(
              remainingSeconds:
                  (ticket['remaining_seconds'] as num?)?.toInt() ?? 0,
              isExpired: ticket['is_expired'] == true,
              isPaused: ticket['is_timer_paused'] == true,
            ),
          ],
          if ((ticket['pending_note']?.toString().trim() ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7)
                    .withValues(alpha: isDark ? 0.16 : 0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catatan Kendala (${ticket['pending_note_by'] ?? 'Teknisi'}): ${ticket['pending_note']}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF92400E),
                    ),
                  ),
                  if (FeatureFlags.enablePendingNoteTxt) ...[
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => _viewPendingNoteTxt(ticket),
                        icon: const Icon(Icons.description_outlined, size: 15),
                        label: const Text(
                          'Lihat Catatan (.txt)',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if ((ticket['completed_by']?.toString().trim() ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Diselesaikan oleh: ${ticket['completed_by']}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFF15803D),
              ),
            ),
          ],
          if (ticket['rating'] != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 16),
                const SizedBox(width: 4),
                Text(
                  'Penilaian Anda: ${ticket['rating']}/5',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                ),
              ],
            ),
          ],
          if (canReview ||
              canReopen ||
              ticket['can_user_complete'] == true) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                canReview
                    ? 'Tiket selesai ditangani teknisi. Silakan beri ulasan agar '
                        'tiket otomatis dinyatakan Selesai, atau nyatakan belum tuntas.'
                    : ticket['can_user_complete'] == true
                        ? 'Kendala sudah teratasi sebelum ditangani? Anda dapat '
                            'menyelesaikan komplain sendiri dengan 4 digit terakhir No. HP.'
                        : 'Tiket ditutup otomatis tanpa ulasan. Anda masih dapat '
                            'membuka ulang jika belum tuntas.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (canReview)
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      isLoading: busy,
                      onPressed: busy ? null : () => _showRatingDialog(ticket),
                      label: 'Beri Ulasan',
                    ),
                  ),
                if (ticket['can_user_complete'] == true)
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.primary,
                      isLoading: busy,
                      onPressed:
                          busy ? null : () => _showUserCompleteDialog(ticket),
                      label: 'Selesaikan Sendiri',
                    ),
                  ),
                if (canReview && canReopen) const SizedBox(width: 8),
                if (canReopen)
                  Expanded(
                    child: GlassButton(
                      variant: GlassButtonVariant.glass,
                      isLoading: busy,
                      onPressed: busy ? null : () => _showReopenDialog(ticket),
                      label: 'Belum Tuntas',
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final allTickets = _tickets;
    final filteredTickets = _filteredTickets();
    final komplainCount = allTickets
        .where((t) => (t['jenis']?.toString().toLowerCase() ?? '') == 'komplain')
        .length;
    final permintaanCount = allTickets
        .where(
          (t) => (t['jenis']?.toString().toLowerCase() ?? '') == 'permintaan',
        )
        .length;
    final needsRating =
        allTickets.where((t) => t['can_review'] == true).length;
    final ratedCount = allTickets
        .where(
          (t) =>
              (num.tryParse('${t['rating']}') ?? 0) > 0 ||
              (t['ulasan_at']?.toString().trim().isNotEmpty ?? false),
        )
        .length;
    final inProgress = allTickets.where((t) {
      final sid = int.tryParse('${t['status_id'] ?? t['status_form']}') ?? 0;
      final isPerm =
          (t['jenis']?.toString().toLowerCase() ?? '') == 'permintaan';
      return isPerm
          ? (sid == 1 || sid == 2)
          : (sid == 1 || sid == 2 || sid == 3 || sid == 8);
    }).length;
    final hasActiveFilter =
        _activeFilter != 'all' || _searchQuery.trim().isNotEmpty;

    final filterItems = const <(String, String)>[
      ('all', 'Semua'),
      ('needs_rating', 'Perlu Dinilai'),
      ('in_progress', 'Diproses'),
      ('rated', 'Sudah Dinilai'),
      ('done', 'Selesai'),
    ];
    if (!filterItems.any((item) => item.$1 == _activeFilter)) {
      _activeFilter = 'all';
    }

    final content = <Widget>[
      if (widget.embedded)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tiket Saya',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: DashboardV2Tokens.primaryText(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Pantau status, lihat detail & beri penilaian layanan',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: DashboardV2Tokens.subtitleText(context),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Muat Ulang',
                icon: Icon(
                  Icons.refresh_rounded,
                  color: accent,
                ),
                onPressed: _isLoading ? null : _load,
              ),
            ],
          ),
        ),
      Row(
        children: [
          Expanded(
            child: _SummaryChip(
              icon: Icons.star_outline_rounded,
              iconColor: const Color(0xFFD97706),
              label: 'Perlu dinilai',
              value: '$needsRating',
              isActive: _activeFilter == 'needs_rating',
              onTap: () => _toggleFilter('needs_rating'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryChip(
              icon: Icons.star_rounded,
              iconColor: const Color(0xFF00796B),
              label: 'Sudah dinilai',
              value: '$ratedCount',
              isActive: _activeFilter == 'rated',
              onTap: () => _toggleFilter('rated'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryChip(
              icon: Icons.timelapse_rounded,
              label: 'Diproses',
              value: '$inProgress',
              isActive: _activeFilter == 'in_progress',
              onTap: () => _toggleFilter('in_progress'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          for (final (index, entry) in <(String, String, int)>[
            ('Semua tiket', 'Semua', allTickets.length),
            ('Komplain', 'Komplain', komplainCount),
            ('Permintaan', 'Permintaan', permintaanCount),
          ].indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: Builder(
                builder: (context) {
                  final selected = _kind == entry.$1;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      LiquidHaptics.selection();
                      setState(() {
                        _kind = entry.$1;
                        if (entry.$1 == 'Permintaan' &&
                            ['needs_rating', 'rated'].contains(_activeFilter)) {
                          _activeFilter = 'all';
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: LiquidMotion.duration(
                        context,
                        LiquidGlassTokens.durationFast,
                      ),
                      curve: LiquidGlassTokens.springCurve,
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withValues(alpha: isDark ? 0.24 : 0.14)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.white.withValues(alpha: 0.84)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? accent
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : DashboardV2Tokens.textPrimary
                                      .withValues(alpha: 0.10)),
                          width: selected ? 1.4 : 1.0,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${entry.$2} (${entry.$3})',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                            color: selected
                                ? accent
                                : DashboardV2Tokens.primaryText(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 12),
      // Pencarian cepat tiket
      TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        textInputAction: TextInputAction.search,
        style: TextStyle(
          fontSize: 13.5,
          color: isDark ? Colors.white : DashboardV2Tokens.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Cari nomor tiket, keluhan, atau unit...',
          hintStyle: TextStyle(
            fontSize: 13,
            color: DashboardV2Tokens.subtitleText(context),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 19,
            color: DashboardV2Tokens.subtitleText(context),
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: DashboardV2Tokens.subtitleText(context),
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.85),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : const Color(0xFFD5E3E0),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : const Color(0xFFD5E3E0),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: accent, width: 1.5),
          ),
        ),
      ),
      const SizedBox(height: 10),
      // Filter cepat status
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filterItems.where((item) => _kind != 'Permintaan' ||
              !['needs_rating', 'rated'].contains(item.$1)).map((entry) {
            final key = entry.$1;
            final label = '${entry.$2} (${_countForStatusFilter(key)})';
            final selected = _activeFilter == key;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.86)
                            : DashboardV2Tokens.textPrimary),
                  ),
                ),
                selected: selected,
                showCheckmark: false,
                selectedColor: const Color(0xFF00796B),
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.white.withValues(alpha: 0.82),
                side: BorderSide(
                  color: selected
                      ? const Color(0xFF00796B)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.14)
                          : const Color(0xFFD5E3E0)),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onSelected: (_) {
                  LiquidHaptics.selection();
                  setState(() => _activeFilter = key);
                },
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 14),
      if (_isLoading)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: CircularProgressIndicator(
              color: accent,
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
      else if (allTickets.isEmpty)
        GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.confirmation_number_outlined,
                  size: 24,
                  color: accent,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Belum Ada Tiket Anda',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: DashboardV2Tokens.primaryText(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Belum ada tiket yang dibuat dengan akun ini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
            ],
          ),
        )
      else if (filteredTickets.isEmpty)
        GlassSurface(
          variant: GlassSurfaceVariant.frosted,
          tier: GlassSurfaceTier.simulated,
          borderRadius: BorderRadius.circular(18),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
          child: Column(
            children: [
              Icon(
                Icons.filter_list_off_rounded,
                size: 32,
                color: DashboardV2Tokens.subtitleText(context),
              ),
              const SizedBox(height: 8),
              Text(
                'Tidak ada tiket yang cocok dengan filter saat ini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: DashboardV2Tokens.subtitleText(context),
                ),
              ),
              if (hasActiveFilter) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _activeFilter = 'all';
                      _searchQuery = '';
                    });
                  },
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Reset Filter'),
                ),
              ],
            ],
          ),
        )
      else ...[
        for (int i = 0; i < filteredTickets.length; i++)
          LiquidStaggeredEntrance(
            index: i.clamp(0, 4),
            child: _buildTicketCard(filteredTickets[i]),
          ),
      ],
      if (!_isLoading && _error == null && _currentPage < _lastPage)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Center(
              child: OutlinedButton.icon(
                onPressed: _isLoadingMore ? null : _loadMore,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isLoadingMore
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more_rounded, size: 18),
                label: Text(
                  _isLoadingMore
                      ? 'Memuat...'
                      : 'Muat Lebih Banyak ($_currentPage/$_lastPage)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
    ];

    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: content,
      );
    }

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Tiket Saya'),
        subtitle: const Text('Pantau status & beri penilaian layanan'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.isActive = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeAccent = iconColor ?? DashboardV2Tokens.primaryIcon(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isActive ? activeAccent : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: GlassSurface(
        variant: GlassSurfaceVariant.frosted,
        tier: GlassSurfaceTier.simulated,
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: activeAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color:
                        isDark ? Colors.white : DashboardV2Tokens.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive
                    ? activeAccent
                    : DashboardV2Tokens.subtitleText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
