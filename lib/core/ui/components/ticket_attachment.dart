import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';

import '../../../app/di/providers.dart';

Uri attachmentUri(Uri base, String link) {
  final input = link.trim();
  final uri = Uri.parse(input);
  final prefix = base.path.replaceFirst(RegExp(r'^/+'), '');
  final path = uri.path.replaceFirst(RegExp(r'^/+'), '');
  final legacy = uri.hasAuthority || uri.hasScheme
      ? uri.origin == base.origin &&
            uri.path == base.resolve('files/download').path
      : path == 'files/download' || path == '${prefix}files/download';
  if (legacy &&
      uri.queryParameters.length == 1 &&
      uri.queryParameters.containsKey('path')) {
    final file = uri.queryParameters['path']!;
    return base
        .resolve('files/')
        .resolveUri(
          Uri(pathSegments: file.split('/').where((s) => s.isNotEmpty)),
        );
  }
  if (uri.hasScheme || uri.hasAuthority) return base.resolveUri(uri);
  if (path.startsWith(prefix))
    return base.resolve('/$path${uri.hasQuery ? "?${uri.query}" : ""}');
  if (path.startsWith('files/') ||
      (base.host == 'preview.invalid' && path.startsWith('preview/'))) {
    return base.resolve(input.replaceFirst(RegExp(r'^/+'), ''));
  }
  final file = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (file.isEmpty || file.any((s) => s == '..' || s == '.'))
    throw const FormatException();
  final target = base.resolve('files/').resolveUri(Uri(pathSegments: file));
  return uri.hasQuery ? target.replace(query: uri.query) : target;
}

class TicketAttachment extends ConsumerStatefulWidget {
  const TicketAttachment({super.key, required this.file});
  final Map file;
  @override
  ConsumerState<TicketAttachment> createState() => _FileViewState();
}

class _FileViewState extends ConsumerState<TicketAttachment> {
  bool busy = false;
  String? message;
  final cancel = CancelToken();
  @override
  void dispose() {
    cancel.cancel();
    super.dispose();
  }

  Future<Uint8List> load(String link) async {
    final client = ref.read(apiClientProvider);
    final base = client.endpoint('');
    var uri = attachmentUri(base, link);
    // A signed storage URL must never receive the API bearer token.
    final storage = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    try {
      for (var hop = 0; hop < 4; hop++) {
        if (!['http', 'https'].contains(uri.scheme) ||
            uri.userInfo.isNotEmpty) {
          throw const FormatException();
        }
        final local = uri.origin == base.origin;
        if (!local &&
            (uri.scheme != 'https' || base.host == 'preview.invalid')) {
          throw const FormatException();
        }
        final response = await (local ? client.dio : storage).getUri<List<int>>(
          uri,
          cancelToken: cancel,
          options: Options(
            responseType: ResponseType.bytes,
            headers: {
              'Accept': local
                  ? 'application/octet-stream, application/json'
                  : '*/*',
            },
            followRedirects: false,
            validateStatus: (s) => s != null && s >= 200 && s < 400,
          ),
        );
        final location = response.headers.value('location');
        if (response.statusCode! >= 300 && location != null) {
          uri = uri.resolve(location);
          continue;
        }
        final type = response.headers.value('content-type') ?? '';
        if (response.statusCode != 200 ||
            type.contains('text/html') ||
            type.contains('application/json') ||
            response.data?.isNotEmpty != true) {
          throw const FormatException();
        }
        return Uint8List.fromList(response.data!);
      }
      throw const FormatException();
    } finally {
      storage.close(force: true);
    }
  }

  Future<void> open(String link, String name, bool save) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final bytes = await load(link);
      if (!mounted) return;
      if (save) {
        final path = await FilePicker.platform.saveFile(
          dialogTitle: 'Simpan lampiran',
          fileName: name,
          bytes: bytes,
        );
        if (path != null) message = 'Lampiran disimpan.';
      } else {
        final pdf = String.fromCharCodes(bytes.take(5)) == '%PDF-';
        final controller = pdf
            ? PdfControllerPinch(document: PdfDocument.openData(bytes))
            : null;
        try {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => Scaffold(
                appBar: AppBar(title: Text(name)),
                body: controller != null
                    ? PdfViewPinch(controller: controller)
                    : Center(
                        child: InteractiveViewer(
                          maxScale: 6,
                          child: Image.memory(
                            bytes,
                            errorBuilder: (_, error, stack) => const Text(
                              'Pratinjau hanya tersedia untuk gambar dan PDF. Silakan unduh file.',
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          );
        } finally {
          controller?.dispose();
        }
      }
    } catch (_) {
      message =
          'Lampiran gagal dibuka atau disimpan. Coba muat ulang detail tiket.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.file['url']?.toString().trim() ?? '';
    final link = url.isNotEmpty
        ? url
        : widget.file['path']?.toString().trim() ?? '';
    final filename =
        widget.file['name'] ??
        Uri.tryParse(link)?.pathSegments.lastOrNull ??
        'Lampiran';
    final name = filename.toString().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(name),
        if (busy) const LinearProgressIndicator(),
        Wrap(
          children: [
            for (final save in [false, true])
              TextButton.icon(
                onPressed: busy || link.isEmpty
                    ? null
                    : () => open(link, name, save),
                icon: Icon(
                  save ? Icons.download_outlined : Icons.visibility_outlined,
                  size: 17,
                ),
                label: Text(save ? 'Unduh' : 'Lihat'),
              ),
          ],
        ),
        if (message != null) Text(message!),
      ],
    );
  }
}
