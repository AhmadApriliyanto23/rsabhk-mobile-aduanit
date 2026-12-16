import 'package:flutter/material.dart';

import '../models/admin_models.dart';

DateTime? requestDay(String raw) {
  final value = raw.trim();
  final dmy = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})').firstMatch(value);
  if (dmy != null) {
    return DateTime(int.parse(dmy[3]!), int.parse(dmy[2]!), int.parse(dmy[1]!));
  }
  final iso = DateTime.tryParse(value);
  return iso == null ? null : DateUtils.dateOnly(iso.toLocal());
}

class AdminRequestList extends StatefulWidget {
  const AdminRequestList({
    super.key,
    required this.requests,
    required this.card,
    this.initialQuery = '',
  });
  final List<AdminTicket> requests;
  final Widget Function(AdminTicket) card;
  final String initialQuery;

  @override
  State<AdminRequestList> createState() => _AdminRequestListState();
}

class _AdminRequestListState extends State<AdminRequestList> {
  late final search = TextEditingController(text: widget.initialQuery);
  DateTimeRange? range;
  String? status;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> pickDates() async {
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: range,
      helpText: 'Tanggal permintaan',
      saveText: 'Terapkan',
    );
    if (mounted && dates != null) setState(() => range = dates);
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final dates = range;
    final statuses = widget.requests.map((t) => t.status).toSet();
    if (status != null) statuses.add(status!);
    final rows = widget.requests.where((t) {
      if (status != null && t.status != status) return false;
      if (dates != null) {
        final day = requestDay(t.tanggal);
        if (day == null || day.isBefore(dates.start) || day.isAfter(dates.end))
          return false;
      }
      return [
        t.ticketNo,
        t.judul,
        t.unitKerja,
        t.pelapor,
      ].join(' ').toLowerCase().contains(q);
    }).toList();
    final format = MaterialLocalizations.of(context).formatShortDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Cari tiket, pemohon, atau unit',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ActionChip(
              avatar: const Icon(Icons.date_range, size: 18),
              label: Text(
                dates == null
                    ? 'Rentang tanggal'
                    : '${format(dates.start)} – ${format(dates.end)}',
              ),
              onPressed: pickDates,
            ),
            PopupMenuButton<String>(
              onSelected: (s) => setState(() => status = s.isEmpty ? null : s),
              itemBuilder: (_) => [
                for (final s in ['', ...statuses])
                  PopupMenuItem(
                    value: s,
                    child: Text(s.isEmpty ? 'Semua status' : s),
                  ),
              ],
              child: Chip(
                label: Text(status ?? 'Semua status'),
                avatar: const Icon(Icons.filter_list, size: 18),
              ),
            ),
            if (q.isNotEmpty || status != null || dates != null)
              TextButton(
                onPressed: () => setState(() {
                  search.clear();
                  status = null;
                  range = null;
                }),
                child: const Text('Reset filter'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Permintaan aplikasi dan data (${rows.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty) const Text('Tidak ada permintaan yang sesuai.'),
        for (final t in rows)
          Padding(
            key: ValueKey(t.ticketNo),
            padding: const EdgeInsets.only(bottom: 12),
            child: widget.card(t),
          ),
      ],
    );
  }
}
