import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/config/feature_flags.dart';
import 'package:req_rsab/core/ui/components/components.dart';
import 'package:req_rsab/features/notifications/presentation/widgets/notification_ticket_detail_sheet.dart';

class _InboxSheetResult {
  const _InboxSheetResult({
    required this.unreadCount,
    this.tappedNotification,
  });

  final int unreadCount;
  final Map<String, dynamic>? tappedNotification;
}

/// Tombol lonceng notifikasi dengan badge unread & polling ringan (30 detik)
/// untuk header semua role (Unit/Pelapor, Teknisi IT, Admin IT).
class NotificationBellButton extends ConsumerStatefulWidget {
  const NotificationBellButton({
    super.key,
    this.onNotificationTap,
    this.onNewNotification,
    this.showTicketDetailOnTap = true,
    this.primaryActionLabelBuilder,
    this.onOpenTicketPage,
  });

  /// Callback opsional ketika user mengetuk salah satu notifikasi (misal navigasi tab / filter).
  final void Function(Map<String, dynamic> notification)? onNotificationTap;

  /// Callback opsional ketika polling mendeteksi notifikasi baru masuk (untuk refresh dashboard live).
  final VoidCallback? onNewNotification;

  /// Bila true (default), mengetuk notifikasi yang memiliki `ticket_no` langsung
  /// menampilkan bottom sheet detail & riwayat tiket tersebut.
  final bool showTicketDetailOnTap;

  /// Label tombol pintasan opsional di dalam sheet detail tiket (misal "Buka Tiket Saya").
  final String? Function(Map<String, dynamic> notification)?
      primaryActionLabelBuilder;

  /// Aksi tombol pintasan di dalam sheet detail tiket.
  final void Function(Map<String, dynamic> notification)? onOpenTicketPage;

  @override
  ConsumerState<NotificationBellButton> createState() =>
      _NotificationBellButtonState();
}

class _NotificationBellButtonState
    extends ConsumerState<NotificationBellButton> {
  int _unreadCount = 0;
  int? _lastAlertId;
  bool _initialized = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    if (!FeatureFlags.enableNotifications) return;
    Future.microtask(_pollUnread);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _pollUnread(showToastForNew: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollUnread({bool showToastForNew = false}) async {
    if (!FeatureFlags.enableNotifications || !mounted) return;
    final session = ref.read(authSessionProvider);
    if (!session.isAuthenticated) return;
    try {
      final data =
          await ref.read(apiServiceProvider).getNotificationUnreadCount();
      if (!mounted) return;
      final count = (data['unread_count'] as num?)?.toInt() ?? 0;
      final latest = data['latest'] is Map
          ? Map<String, dynamic>.from(data['latest'] as Map)
          : null;
      final latestId = (latest?['id'] as num?)?.toInt();

      if (showToastForNew &&
          _initialized &&
          latest != null &&
          latestId != null &&
          latestId != _lastAlertId) {
        final title = latest['title']?.toString() ?? 'Notifikasi Baru';
        final body = latest['body']?.toString() ?? '';
        showGlassSnackBar(
          context,
          message: body.isEmpty ? title : '$title — $body',
          icon: Icons.notifications_active_rounded,
        );
        widget.onNewNotification?.call();
      }

      setState(() {
        _unreadCount = count;
        if (latestId != null) _lastAlertId = latestId;
        _initialized = true;
      });
    } catch (_) {
      // Abaikan error jaringan sementara agar tidak mengganggu UI / widget test.
    }
  }

  Future<void> _openSheet() async {
    LiquidHaptics.tap();
    final result = await showModalBottomSheet<_InboxSheetResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NotificationsInboxSheet(),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() => _unreadCount = result.unreadCount);
      final tapped = result.tappedNotification;
      if (tapped != null) {
        widget.onNotificationTap?.call(tapped);
        final ticketNo = extractNotificationTicketNo(tapped);
        if (widget.showTicketDetailOnTap && ticketNo.isNotEmpty && mounted) {
          // Beri 1 frame agar perubahan tab/state selesai bersih sebelum modal baru dibuka.
          await Future<void>.delayed(Duration.zero);
          if (!mounted) return;
          await showNotificationTicketDetailSheet(
            context,
            notification: tapped,
            primaryActionLabel: widget.primaryActionLabelBuilder?.call(tapped),
            onPrimaryAction: widget.onOpenTicketPage == null
                ? null
                : () => widget.onOpenTicketPage!(tapped),
          );
        }
      }
    } else {
      await _pollUnread();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession>(authSessionProvider, (prev, next) {
      final accountChanged = prev?.userId != next.userId ||
          prev?.token != next.token ||
          prev?.isAuthenticated != next.isAuthenticated;
      if (accountChanged) {
        setState(() {
          _unreadCount = 0;
          _lastAlertId = null;
          _initialized = false;
        });
        if (next.isAuthenticated) {
          Future.microtask(_pollUnread);
        }
      }
    });

    if (!FeatureFlags.enableNotifications) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeLabel = _unreadCount > 99 ? '99+' : '$_unreadCount';

    return Tooltip(
      message: 'Notifikasi',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          GlassSurface(
            variant: GlassSurfaceVariant.frosted,
            tier: GlassSurfaceTier.simulated,
            width: 44,
            height: 44,
            borderRadius: BorderRadius.circular(22),
            onTap: _openSheet,
            child: Center(
              child: Icon(
                _unreadCount > 0
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                size: 20,
                color: isDark
                    ? Colors.white
                    : DashboardV2Tokens.textPrimary,
              ),
            ),
          ),
          if (_unreadCount > 0)
            Positioned(
              top: -2,
              right: -2,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: isDark ? const Color(0xFF0F172A) : Colors.white,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeLabel,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationsInboxSheet extends ConsumerStatefulWidget {
  const _NotificationsInboxSheet();

  @override
  ConsumerState<_NotificationsInboxSheet> createState() =>
      _NotificationsInboxSheetState();
}

class _NotificationsInboxSheetState
    extends ConsumerState<_NotificationsInboxSheet> {
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _unreadOnly = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  int _unreadCount = 0;
  int _currentPage = 1;
  int _lastPage = 1;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiServiceProvider).getNotifications(
            page: 1,
            unreadOnly: _unreadOnly,
          );
      if (!mounted) return;
      final meta = res['meta'] as Map<String, dynamic>? ?? const {};
      setState(() {
        _items = List<Map<String, dynamic>>.from(
          res['notifications'] as List? ?? const [],
        );
        _unreadCount = (res['unread_count'] as num?)?.toInt() ?? 0;
        _currentPage = (meta['current_page'] as num?)?.toInt() ?? 1;
        _lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat notifikasi: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _currentPage >= _lastPage) return;
    setState(() => _isLoadingMore = true);
    try {
      final nextPage = _currentPage + 1;
      final res = await ref.read(apiServiceProvider).getNotifications(
            page: nextPage,
            unreadOnly: _unreadOnly,
          );
      if (!mounted) return;
      final meta = res['meta'] as Map<String, dynamic>? ?? const {};
      final incoming = List<Map<String, dynamic>>.from(
        res['notifications'] as List? ?? const [],
      );
      setState(() {
        _items = [..._items, ...incoming];
        _unreadCount = (res['unread_count'] as num?)?.toInt() ?? _unreadCount;
        _currentPage = (meta['current_page'] as num?)?.toInt() ?? nextPage;
        _lastPage = (meta['last_page'] as num?)?.toInt() ?? _lastPage;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    final id = (item['id'] as num?)?.toInt();
    final isRead = item['is_read'] == true;
    if (id != null && !isRead) {
      try {
        final newUnread =
            await ref.read(apiServiceProvider).markNotificationRead(id);
        if (mounted) {
          setState(() {
            item['is_read'] = true;
            _unreadCount = newUnread;
            if (_unreadOnly) {
              _items.removeWhere((e) => (e['id'] as num?)?.toInt() == id);
            }
          });
        }
      } catch (_) {}
    }
    if (mounted) {
      Navigator.of(context).pop(
        _InboxSheetResult(
          unreadCount: _unreadCount,
          tappedNotification: Map<String, dynamic>.from(item),
        ),
      );
    }
  }

  Future<void> _markAllRead() async {
    if (_unreadCount == 0) return;
    try {
      await ref.read(apiServiceProvider).markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _unreadCount = 0;
        if (_unreadOnly) {
          _items = [];
        } else {
          for (final item in _items) {
            item['is_read'] = true;
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      showGlassSnackBar(
        context,
        message: 'Gagal menandai semua dibaca: $e',
        icon: Icons.error_outline_rounded,
      );
    }
  }

  (IconData, Color) _styleForType(String type) => switch (type) {
        'ticket_completed' || 'ticket_completed_by_user' => (
            Icons.check_circle_rounded,
            const Color(0xFF059669),
          ),
        'ticket_awaiting_rating' => (
            Icons.fact_check_rounded,
            const Color(0xFF0F766E),
          ),
        'ticket_rated' => (Icons.star_rounded, const Color(0xFFD97706)),
        'ticket_pending' => (
            Icons.pause_circle_rounded,
            const Color(0xFFEA580C),
          ),
        'ticket_cancelled' => (Icons.cancel_rounded, const Color(0xFFDC2626)),
        'ticket_reopened' => (
            Icons.replay_circle_filled_rounded,
            const Color(0xFFB45309),
          ),
        'ticket_in_progress' || 'ticket_resumed' => (
            Icons.play_circle_filled_rounded,
            const Color(0xFF0369A1),
          ),
        'ticket_assigned' ||
        'ticket_status_changed' ||
        'ticket_claimed' ||
        'ticket_joined' => (
            Icons.engineering_rounded,
            const Color(0xFF0E7490),
          ),
        'permintaan_status_changed' => (
            Icons.description_rounded,
            const Color(0xFF0284C7),
          ),
        _ => (Icons.build_circle_rounded, const Color(0xFF00796B)),
      };

  String _formatTime(dynamic raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return raw.toString();
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureFlags.enableNotifications) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF101E24) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF162830) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final border = isDark ? const Color(0xFF263D47) : const Color(0xFFE2E8F0);
    const accentTeal = Color(0xFF00796B);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(
            _InboxSheetResult(unreadCount: _unreadCount),
          );
        }
      },
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: accentTeal.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.notifications_rounded,
                        color: accentTeal,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pusat Notifikasi',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            _unreadCount > 0
                                ? '$_unreadCount belum dibaca'
                                : 'Semua notifikasi sudah dibaca',
                            style: TextStyle(
                              fontSize: 12,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_unreadCount > 0)
                      TextButton(
                        onPressed: _markAllRead,
                        child: const Text(
                          'Tandai Semua',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accentTeal,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(
                        _InboxSheetResult(unreadCount: _unreadCount),
                      ),
                      icon: Icon(Icons.close_rounded, color: textMuted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: !_unreadOnly,
                      showCheckmark: false,
                      selectedColor: accentTeal,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: !_unreadOnly ? Colors.white : textPrimary,
                      ),
                      onSelected: (_) {
                        if (_unreadOnly) {
                          setState(() => _unreadOnly = false);
                          _load();
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Belum Dibaca ($_unreadCount)'),
                      selected: _unreadOnly,
                      showCheckmark: false,
                      selectedColor: accentTeal,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _unreadOnly ? Colors.white : textPrimary,
                      ),
                      onSelected: (_) {
                        if (!_unreadOnly) {
                          setState(() => _unreadOnly = true);
                          _load();
                        }
                      },
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: border),
              Flexible(
                child: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(color: accentTeal),
                        ),
                      )
                    : _error != null
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: textMuted),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: _load,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          )
                        : _items.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 48,
                                  horizontal: 24,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.notifications_off_outlined,
                                      size: 36,
                                      color: textMuted.withValues(alpha: 0.7),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _unreadOnly
                                          ? 'Tidak ada notifikasi yang belum dibaca.'
                                          : 'Belum ada notifikasi.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: _load,
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    20,
                                  ),
                                  itemCount: _items.length +
                                      (_currentPage < _lastPage ? 1 : 0),
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    if (index == _items.length) {
                                      return Center(
                                        child: TextButton(
                                          onPressed:
                                              _isLoadingMore ? null : _loadMore,
                                          child: Text(
                                            _isLoadingMore
                                                ? 'Memuat...'
                                                : 'Muat Lebih Banyak',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: accentTeal,
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                    final item = _items[index];
                                    final isRead = item['is_read'] == true;
                                    final ticketNo =
                                        extractNotificationTicketNo(item);
                                    final (icon, iconColor) = _styleForType(
                                      item['type']?.toString() ?? '',
                                    );
                                    return InkWell(
                                      onTap: () => _markRead(item),
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isRead
                                              ? cardBg
                                              : accentTeal.withValues(
                                                  alpha: isDark ? 0.16 : 0.08,
                                                ),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                            color: isRead
                                                ? border
                                                : accentTeal.withValues(
                                                    alpha: 0.35,
                                                  ),
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: iconColor.withValues(
                                                  alpha: 0.14,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                icon,
                                                size: 19,
                                                color: iconColor,
                                              ),
                                            ),
                                            const SizedBox(width: 11),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          item['title']
                                                                  ?.toString() ??
                                                              'Notifikasi',
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            fontWeight: isRead
                                                                ? FontWeight
                                                                    .w700
                                                                : FontWeight
                                                                    .w800,
                                                            color: textPrimary,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        _formatTime(
                                                          item['created_at'],
                                                        ),
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          color: textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    item['body']?.toString() ??
                                                        '',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      height: 1.35,
                                                      color: textMuted,
                                                    ),
                                                  ),
                                                  if (ticketNo.isNotEmpty) ...[
                                                    const SizedBox(height: 6),
                                                    Row(
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: accentTeal
                                                                .withValues(
                                                              alpha: isDark
                                                                  ? 0.22
                                                                  : 0.10,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              8,
                                                            ),
                                                          ),
                                                          child: Text(
                                                            'Lihat Detail #$ticketNo',
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: isDark
                                                                  ? const Color(
                                                                      0xFF5EEAD4,
                                                                    )
                                                                  : accentTeal,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Icon(
                                                          Icons
                                                              .chevron_right_rounded,
                                                          size: 16,
                                                          color: textMuted,
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            if (!isRead) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                width: 8,
                                                height: 8,
                                                margin: const EdgeInsets.only(
                                                  top: 5,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: accentTeal,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
