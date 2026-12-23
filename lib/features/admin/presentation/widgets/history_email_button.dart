import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:req_rsab/app/di/providers.dart';
import 'package:req_rsab/core/network/api_client.dart';

class HistoryEmailButton extends ConsumerStatefulWidget {
  const HistoryEmailButton({
    super.key,
    required this.history,
    required this.ticketNo,
  });
  final Map<String, dynamic> history;
  final String ticketNo;

  @override
  ConsumerState<HistoryEmailButton> createState() => _HistoryEmailButtonState();
}

class _HistoryEmailButtonState extends ConsumerState<HistoryEmailButton> {
  bool busy = false;
  String? result;

  Future<void> send(int id) async {
    if (busy) return;
    setState(() {
      busy = true;
      result = null;
    });
    try {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kirim email ke pemohon?'),
          content: Text(
            'Kirim notifikasi riwayat #$id untuk tiket #${widget.ticketNo}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kirim'),
            ),
          ],
        ),
      );
      final staff = ref.read(authSessionProvider);
      if (!mounted || confirm != true || !(staff.isAdmin || staff.isTechnician))
        return;
      result = await ref.read(adminRepositoryProvider).sendHistoryEmail(id);
    } on ApiException catch (e) {
      result = e.message;
    } catch (_) {
      result = 'Gagal mengirim email. Silakan coba lagi.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse(
      '${widget.history['history_id'] ?? widget.history['id']}',
    );
    final staff = ref.watch(authSessionProvider);
    if (id == null || id <= 0 || !(staff.isAdmin || staff.isTechnician)) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: busy ? null : () => send(id),
          icon: const Icon(Icons.outgoing_mail, size: 18),
          label: Text(busy ? 'Mohon tunggu…' : 'Kirim email'),
        ),
        if (result != null)
          Text(result!, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
