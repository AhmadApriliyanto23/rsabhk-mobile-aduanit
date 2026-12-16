import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app/di/providers.dart';
import 'app/router/app_router.dart';
import 'core/network/api_client.dart';
import 'core/ui/theme/liquid_glass_theme.dart';
import 'features/admin/presentation/pages/admin_dashboard_page.dart';
import 'features/qr/presentation/pages/qr_ruangan_page.dart';

/// flutter run -t lib/main_admin_preview.dart
void main() {
  if (!kDebugMode) throw UnsupportedError('Preview hanya untuk debug.');
  runApp(const AdminPreview());
}

class _PreviewSession extends AuthSessionNotifier {
  @override
  AuthSession build() => const AuthSession(
    isAuthenticated: true,
    isAdmin: true,
    displayName: 'Admin Demo',
    username: 'preview',
    userId: 41,
    roleId: 1,
  );

  // Jangan sentuh sesi tersimpan maupun Firebase saat keluar dari preview.
  @override
  void signOut({bool revokeRemote = true}) {}
}

class AdminPreview extends StatelessWidget {
  const AdminPreview({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return ProviderScope(
      overrides: [
        authSessionProvider.overrideWith(_PreviewSession.new),
        apiClientProvider.overrideWith((ref) {
          final client = MobileApiClient(
            baseUrl: 'https://preview.invalid/api/v1',
            httpClientAdapter: _PreviewAdapter(),
            enableDebugLogging: false,
            maxGetRetries: 0,
          );
          ref.onDispose(() => client.dio.close(force: true));
          return client;
        }),
      ],
      child: const _PreviewApp(),
    );
  }
}

class _PreviewApp extends StatefulWidget {
  const _PreviewApp();
  @override
  State<_PreviewApp> createState() => _PreviewAppState();
}

class _PreviewAppState extends State<_PreviewApp> {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, state) =>
            const AdminDashboardPage(adminName: 'Admin Demo'),
      ),
      GoRoute(
        path: AppRoutes.qrRuangan,
        builder: (_, state) => const QrRuanganPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Buka kembali preview admin'),
            ),
          ),
        ),
      ),
    ],
  );

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: LiquidGlassTheme.light(),
    darkTheme: LiquidGlassTheme.dark(),
    routerConfig: router,
    builder: (_, child) => Banner(
      message: 'PREVIEW',
      location: BannerLocation.topEnd,
      child: child!,
    ),
  );
}

// Semua request berhenti di adapter ini, termasuk endpoint yang belum disimulasikan.
class _PreviewAdapter implements HttpClientAdapter {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  late final complaints = [
    for (final (id, status, title, unit) in const [
      (1, 'Dibuat', 'Printer tidak terdeteksi', 'Farmasi'),
      (8, 'Ditugaskan', 'Wi-Fi terputus', 'Radiologi'),
      (2, 'Proses', 'Monitor berkedip', 'IGD'),
      (3, 'Pending', 'Penggantian kabel jaringan', 'Laboratorium'),
      (4, 'Selesai', 'Pemindai barcode bermasalah', 'Farmasi'),
    ])
      {
        'id': id,
        'no_tiket': 'DEMO-K0$id',
        'status_id': id,
        'status': status,
        'unit_kerja_internal': unit,
        'pic_internal': 'Pelapor Demo',
        'kerusakan': title,
        'ruangan': 'Ruang $unit',
        'kategori': id == 8 || id == 3 ? 'Jaringan' : 'Hardware',
        if (id == 4) 'proses_at': '$today 08:35:00',
        if (id == 4) 'selesai_at': '$today 08:45:00',
        'keterangan': 'Simulasi penanganan di unit $unit.',
        'created_at': '$today 08:30:00',
        if (id != 1) ...{
          'assigned_teknisi_ids': [41],
          'teknisi': 'Teknisi Demo',
        },
      },
  ];
  late final request = {
    'id': 21,
    'no_tiket': 'DEMO-A021',
    'status_form': 1,
    'email': 'farmasi@example.com',
    'jenis_permintaan': 'Pengembangan aplikasi',
    'telephone': '08000000000',
    'file_dukung_urls': [
      {'name': 'Permintaan.pdf', 'url': 'preview/permintaan.pdf'},
      {'name': 'Logo contoh.png', 'url': 'preview/logo.png'},
    ],
    'unit_kerja': 'Farmasi',
    'pic': 'Pelapor Demo',
    'permintaan': 'Pengembangan laporan stok obat',
    'keterangan': 'Tambahkan filter tanggal dan kategori obat.',
    'created_at': '$today 09:00:00',
  };

  Map<String, dynamic> _dashboard(String month) {
    final offset = int.tryParse(month.split('-').last) ?? 1;
    final technicians = [
      for (final (i, name) in ['Dina', 'Rafi', 'Sari', 'Arif'].indexed)
        {
          'id': 101 + i,
          'name': name,
          'total_komplain': 12 + (i + offset) % 4 * 8,
          'rating_rata_rata': i == 0 ? null : 4.1 + i * 0.2,
          'jumlah_ulasan': i == 0 ? 0 : 6 + i,
          'kurang_15_menit': 9 + (i + offset) % 4 * 8,
          'lebih_15_menit': 3,
          'proses_kurang_30_menit': 10 + (i + offset) % 4 * 8,
          'proses_lebih_30_menit': 2,
        },
    ];
    return {
      'bulan': month,
      'summary': {
        'dibuat': 1,
        'ditugaskan': 1,
        'proses': 1,
        'pending': 1,
        'selesai': 96,
        'total': 100,
      },
      'teknisi_performa': technicians,
      'teknisi_ranking': [
        for (final tech in technicians)
          {
            'id': tech['id'],
            'name': tech['name'],
            'total_komplain': tech['total_komplain'],
            'target': 30,
          },
      ],
    };
  }

  Object? read(String path) => switch (path) {
    'admin/laporan-komplain/rekap' => {
      'hari': 5,
      'minggu': 5,
      'bulan': 5,
      'kurang_15': 1,
      'kurang_30': 1,
      'rata_rata': 1,
    },
    'admin/komplain' => complaints,
    'admin/komplain/tugas/baru' => [complaints[1]],
    'admin/komplain/tugas/proses' => [complaints[2]],
    'admin/permintaan' => [request],
    'admin/permintaan/21' => request,
    'admin/permintaan/21/history' => [
      {
        'id': 2101,
        'status_name': 'Dibuat',
        'created_at': '$today 09:00:00',
        'keterangan': 'Permintaan berhasil diajukan.',
      },
    ],
    'admin/users' => [
      {'id': 41, 'name': 'Admin Demo', 'username': 'preview', 'is_active': 1},
    ],
    'admin/aplikasi' => [
      {'id': 1, 'nama_aplikasi': 'SIMRS Demo', 'keterangan': 'Data simulasi'},
    ],
    'admin/monitoring-smart' => <String, dynamic>{},
    'admin/serenic/unsent-encounters' || 'admin/sla-alerts' => [],
    _ => null,
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path.replaceFirst('/api/v1/', '');
    if (options.method == 'GET' && path == 'preview/logo.png') {
      final logo = await rootBundle.load('icons/logo-fullname.png');
      return ResponseBody.fromBytes(
        logo.buffer.asUint8List(logo.offsetInBytes, logo.lengthInBytes),
        200,
      );
    }
    if (options.method == 'GET' && path == 'preview/permintaan.pdf') {
      const pdf =
          "%PDF-1.4\n1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>\nendobj\n4 0 obj\n<< /Length 237 >>\nstream\nBT /F1 20 Tf 52 758 Td (Permintaan laporan stok obat) Tj /F1 12 Tf 0 -42 Td (Unit: Farmasi    |    Tiket DEMO-A021) Tj 0 -30 Td (Mohon tambahkan filter tanggal dan kategori obat.) Tj 0 -60 Td (Dokumen simulasi untuk preview admin.) Tj ET\nendstream\nendobj\n5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\nxref\n0 6\n0000000000 65535 f \n0000000009 00000 n \n0000000058 00000 n \n0000000115 00000 n \n0000000241 00000 n \n0000000529 00000 n \ntrailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n599\n%%EOF\n";
      return ResponseBody.fromBytes(ascii.encode(pdf), 200);
    }
    if (options.method == 'GET' && path == 'admin/komplain/export') {
      // Workbook simulasi berisi lima tiket demo, tanpa data server.
      const workbook =
          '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';
      return ResponseBody.fromBytes(base64Decode(workbook), 200);
    }
    final data = options.method != 'GET'
        ? null
        : path == 'admin/komplain/dashboard'
        ? _dashboard(
            options.queryParameters['bulan']?.toString() ??
                today.substring(0, 7),
          )
        : read(path);
    return ResponseBody.fromString(
      jsonEncode({
        'status': data != null,
        'data': data,
        'msg': data == null
            ? 'Aksi ini tidak tersedia dalam preview offline.'
            : 'OK',
      }),
      data == null ? 422 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
