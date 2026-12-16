import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/ui/components/ticket_attachment.dart';

import '../../../../core/ui/components/components.dart';
import '../../../../core/ui/tokens/liquid_glass_tokens.dart';
import '../../../../services/api_service.dart';

/// Bottom sheet Katalog Publik Aplikasi SIMRS RSAB (setara Web `/list-aplikasi`)
/// untuk Pelapor & seluruh user terautentikasi, dilengkapi pencarian dan salin URL/Juknis.
Future<void> showPublicAplikasiCatalogSheet(
  BuildContext context, {
  required ApiService api,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PublicAplikasiCatalogSheet(api: api),
  );
}

class _PublicAplikasiCatalogSheet extends StatefulWidget {
  const _PublicAplikasiCatalogSheet({required this.api});

  final ApiService api;

  @override
  State<_PublicAplikasiCatalogSheet> createState() =>
      _PublicAplikasiCatalogSheetState();
}

class _PublicAplikasiCatalogSheetState
    extends State<_PublicAplikasiCatalogSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;
  String? _error;
  String _query = '';
  int _visible = 10;

  Future<void> _openApp(String url) async {
    final uri = Uri.tryParse(url.trim());
    try {
      if (uri != null && ['http', 'https'].contains(uri.scheme) &&
          uri.host.isNotEmpty && uri.userInfo.isEmpty &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } catch (_) {
      // Tetap sediakan aksi salin bila browser tidak tersedia.
    }
    if (mounted) {
      showGlassSnackBar(context, message: 'Tautan tidak bisa dibuka. Periksa URL aplikasi.');
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.api.getPublicAplikasi();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar aplikasi SIMRS: $e';
        _loading = false;
      });
    }
  }

  Future<void> _copyLink(String label, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    showGlassSnackBar(
      context,
      message: '$label disalin ke clipboard.',
      backgroundColor: LiquidGlassTokens.accentGreenAccessible,
      icon: Icons.copy_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = DashboardV2Tokens.primaryIcon(context);
    final surface = isDark ? const Color(0xFF0A1D22) : Colors.white;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _items
        : _items.where((a) {
            final nama = a['nama_aplikasi']?.toString().toLowerCase() ?? '';
            final url = a['url']?.toString().toLowerCase() ?? '';
            final ket = a['keterangan']?.toString().toLowerCase() ?? '';
            return nama.contains(q) || url.contains(q) || ket.contains(q);
          }).toList();

    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Material(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Icon(Icons.apps_rounded, color: accent, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daftar Aplikasi SIMRS',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: DashboardV2Tokens.primaryText(context),
                          ),
                        ),
                        Text(
                          'Portal tautan & buku panduan (Juknis) RSAB Harapan Kita',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: DashboardV2Tokens.subtitleText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() { _query = v; _visible = 10; }),
                decoration: InputDecoration(
                  hintText: 'Cari nama aplikasi atau alamat URL...',
                  prefixIcon: Icon(Icons.search_rounded, color: accent, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: _load,
                                  icon: const Icon(Icons.refresh_rounded, size: 18),
                                  label: const Text('Muat Ulang'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : filtered.isEmpty
                          ? Center(
                              child: Text(
                                'Belum ada aplikasi SIMRS ditemukan.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: DashboardV2Tokens.subtitleText(context),
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length > _visible ? _visible + 1 : filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, idx) {
                                if (idx == _visible) {
                                  return TextButton(
                                    onPressed: () => setState(() => _visible += 10),
                                    child: const Text('Muat lebih banyak aplikasi'),
                                  );
                                }
                                final app = filtered[idx];
                                final image = app['gambar_url']?.toString().trim() ?? '';
                                final nama = app['nama_aplikasi']?.toString() ??
                                    'Aplikasi SIMRS';
                                final url = app['url']?.toString() ?? '';
                                final ket = app['keterangan']?.toString() ?? '';
                                final juknisUrl =
                                    app['file_juknis_url']?.toString() ?? '';

                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : const Color(0xFFF4FBFA),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: LiquidGlassTokens.kemenkesTurquoise
                                          .withValues(alpha: 0.22),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nama,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: DashboardV2Tokens.primaryText(
                                            context,
                                          ),
                                        ),
                                      ),
                                      if (url.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          url,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: accent,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                      if (ket.trim().isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          ket,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: DashboardV2Tokens.subtitleText(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          if (url.isNotEmpty)
                                            FilledButton.icon(
                                              onPressed: () => _openApp(url),
                                              icon: const Icon(Icons.open_in_new, size: 16),
                                              label: const Text('Buka Aplikasi'),
                                            ),
                                          if (url.isNotEmpty)
                                            OutlinedButton.icon(
                                              onPressed: () =>
                                                  _copyLink('URL $nama', url),
                                              icon: const Icon(
                                                Icons.link_rounded,
                                                size: 16,
                                              ),
                                              label: const Text('Salin URL'),
                                              style: OutlinedButton.styleFrom(
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            ),
                                          if (juknisUrl.isNotEmpty)
                                            FilledButton.tonalIcon(
                                              onPressed: () => _copyLink(
                                                'Tautan Juknis $nama',
                                                juknisUrl,
                                              ),
                                              icon: const Icon(
                                                Icons.menu_book_rounded,
                                                size: 16,
                                              ),
                                              label: const Text('Salin Juknis'),
                                              style: FilledButton.styleFrom(
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (image.isNotEmpty)
                                        TicketAttachment(
                                          key: ValueKey('image-$image'),
                                          file: {'url': image, 'name': app['gambar'] ?? 'Gambar $nama'},
                                        ),
                                      if (juknisUrl.isNotEmpty)
                                        TicketAttachment(
                                          key: ValueKey('juknis-$juknisUrl'),
                                          file: {'url': juknisUrl, 'name': app['file_juknis'] ?? 'Juknis $nama.pdf'},
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
