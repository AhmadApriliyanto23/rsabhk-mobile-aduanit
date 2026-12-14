import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:req_rsab/app/di/providers.dart';

final _optionsProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>((ref, endpoint) async {
      final response = await ref.watch(apiClientProvider).get(endpoint);
      final options = <String, String>{};
      for (final row in response['data'] as List) {
        if (row['is_active'] == false) continue;
        final id = row['id']?.toString().trim() ?? '';
        final name = row['name']?.toString().trim() ?? '';
        if (id.isNotEmpty && name.isNotEmpty) options[id] = name;
      }
      return options;
    });

class ProfileDropdown extends ConsumerWidget {
  const ProfileDropdown({
    required this.endpoint,
    required this.label,
    required this.icon,
    required this.controller,
    required this.optional,
    required this.enabled,
  });

  final String endpoint;
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final bool optional;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _optionsProvider(endpoint);
    final result = ref.watch(provider);
    final options = result.asData?.value ?? const <String, String>{};
    final current = controller.text;
    final selected = options.containsKey(current)
        ? current
        : options.entries.where((e) => e.value == current).firstOrNull?.key;
    final retry = !result.isLoading && options.isEmpty;
    return DropdownButtonFormField<String>(
      key: ValueKey((endpoint, options, enabled)),
      initialValue: selected,
      isExpanded: true,
      menuMaxHeight: 350,
      decoration: InputDecoration(
        prefixIcon: Icon(icon),
        hintText: result.isLoading ? 'Memuat $label...' : 'Pilih $label',
        suffixIcon: retry
            ? IconButton(
                tooltip: 'Muat ulang $label',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(provider),
              )
            : null,
        helperText: retry ? 'Daftar $label tidak tersedia. Coba lagi.' : null,
      ),
      items: [
        if (optional && options.isNotEmpty)
          const DropdownMenuItem(value: '', child: Text('Tanpa unit kerja')),
        for (final entry in options.entries)
          DropdownMenuItem(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: enabled ? (id) => controller.text = id ?? '' : null,
      onSaved: (id) => controller.text = id ?? '',
      validator: (id) =>
          optional || options.containsKey(id) ? null : 'Silakan pilih $label',
    );
  }
}
