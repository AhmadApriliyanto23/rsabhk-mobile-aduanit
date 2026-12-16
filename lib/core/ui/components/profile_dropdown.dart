import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:req_rsab/app/di/providers.dart';

final _optionsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>((ref, endpoint) async {
      final response = await ref.watch(apiClientProvider).get(endpoint);
      final options = <String, String>{};
      final raw = response['data'];
      final rows = raw is List
          ? raw
          : (raw is Map ? (raw['data'] ?? raw['items'] ?? const []) : const []);
      for (final row in (rows as List).whereType<Map>()) {
        if (row['is_active'] == false || row['is_active'] == 0) continue;
        final id = (row['id'] ?? row['value'])?.toString().trim() ?? '';
        final name =
            (row['name'] ?? row['nama'] ?? row['nama_ruangan'] ?? row['nama_unit'])
                    ?.toString()
                    .trim() ??
                '';
        if (id.isNotEmpty && name.isNotEmpty) options[id] = name;
      }
      return options;
    });

/// Searchable dropdown yang mengambil opsi langsung dari endpoint resmi
/// server `8002` (`GET /unit-kerja`, `GET /ruangan`, dll).
class ProfileDropdown extends ConsumerWidget {
  const ProfileDropdown({
    super.key,
    required this.endpoint,
    required this.label,
    required this.icon,
    required this.controller,
    required this.optional,
    required this.enabled,
    this.onChanged,
  });

  final String endpoint;
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final bool optional;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  Future<String?> _showSearchSheet(
    BuildContext context, {
    required Map<String, String> options,
    required String? selectedKey,
  }) async {
    final searchCtrl = TextEditingController();
    final entries = options.entries.toList()
      ..sort((a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()));

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final q = searchCtrl.text.trim().toLowerCase();
            final filtered = q.isEmpty
                ? entries
                : entries
                    .where((e) => e.value.toLowerCase().contains(q))
                    .toList();

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.of(ctx).viewInsets.bottom + 16,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.62,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Pilih ${label[0].toUpperCase()}${label.substring(1)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: searchCtrl,
                        autofocus: false,
                        decoration: InputDecoration(
                          hintText: 'Cari $label...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    searchCtrl.clear();
                                    setModalState(() {});
                                  },
                                )
                              : null,
                        ),
                        onChanged: (_) => setModalState(() {}),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filtered.isEmpty && !optional
                            ? Center(
                                child: Text(
                                  'Tidak ada $label yang cocok.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              )
                            : ListView.builder(
                                itemCount:
                                    filtered.length + (optional && q.isEmpty ? 1 : 0),
                                itemBuilder: (_, index) {
                                  if (optional && q.isEmpty && index == 0) {
                                    final isSelected =
                                        selectedKey == null || selectedKey.isEmpty;
                                    return ListTile(
                                      dense: true,
                                      title: Text('Tanpa $label'),
                                      trailing: isSelected
                                          ? Icon(
                                              Icons.check_rounded,
                                              color: theme.colorScheme.primary,
                                            )
                                          : null,
                                      onTap: () => Navigator.pop(ctx, ''),
                                    );
                                  }
                                  final entry = filtered[
                                      index - (optional && q.isEmpty ? 1 : 0)];
                                  final isSelected = selectedKey == entry.key;
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      entry.value,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: isSelected
                                        ? Icon(
                                            Icons.check_rounded,
                                            color: theme.colorScheme.primary,
                                          )
                                        : null,
                                    onTap: () => Navigator.pop(ctx, entry.key),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    searchCtrl.dispose();
    return picked;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _optionsProvider(endpoint);
    final result = ref.watch(provider);
    final options = result.asData?.value ?? const <String, String>{};
    final current = controller.text.trim();
    final selected = options.containsKey(current)
        ? current
        : options.entries
            .where((e) => e.value.toLowerCase() == current.toLowerCase())
            .firstOrNull
            ?.key;
    final retry = !result.isLoading && options.isEmpty;
    final displayText = selected != null
        ? options[selected] ?? ''
        : (optional && current.isEmpty ? '' : current);

    return FormField<String>(
      key: ValueKey((endpoint, options.length, selected, enabled)),
      initialValue: selected ?? '',
      validator: (id) {
        final v = (id ?? '').trim();
        if (optional && v.isEmpty) return null;
        return options.containsKey(v) ? null : 'Silakan pilih $label';
      },
      onSaved: (id) => controller.text = (id ?? '').trim(),
      builder: (field) {
        final effectiveSelected = (field.value ?? '').trim();
        final shownLabel = options[effectiveSelected] ??
            (effectiveSelected.isEmpty ? displayText : effectiveSelected);
        final canOpen = enabled && options.isNotEmpty;

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: canOpen
              ? () async {
                  final picked = await _showSearchSheet(
                    context,
                    options: options,
                    selectedKey: effectiveSelected.isEmpty
                        ? selected
                        : effectiveSelected,
                  );
                  if (picked != null) {
                    controller.text = picked;
                    field.didChange(picked);
                    onChanged?.call(picked);
                  }
                }
              : null,
          child: InputDecorator(
            isEmpty: shownLabel.isEmpty,
            decoration: InputDecoration(
              prefixIcon: Icon(icon),
              hintText: result.isLoading ? 'Memuat $label...' : 'Pilih $label',
              errorText: field.errorText,
              helperText:
                  retry ? 'Daftar $label tidak tersedia. Coba lagi.' : null,
              suffixIcon: retry
                  ? IconButton(
                      tooltip: 'Muat ulang $label',
                      icon: const Icon(Icons.refresh),
                      onPressed: () => ref.invalidate(provider),
                    )
                  : (result.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Icon(Icons.arrow_drop_down_rounded)),
            ),
            child: Text(
              shownLabel.isEmpty
                  ? (result.isLoading ? 'Memuat $label...' : 'Pilih $label')
                  : shownLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: shownLabel.isEmpty
                  ? Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).hintColor,
                      )
                  : Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        );
      },
    );
  }
}
