import 'package:firebase_core/firebase_core.dart';

/// Environment Firebase aktif, dikontrol via `--dart-define=APP_ENV=prod|dev`.
enum AppFirebaseEnv {
  dev,
  prod;

  static AppFirebaseEnv fromEnvironment() {
    const raw = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    switch (raw.trim().toLowerCase()) {
      case 'prod':
      case 'production':
        return AppFirebaseEnv.prod;
      default:
        return AppFirebaseEnv.dev;
    }
  }

  bool get isProduction => this == AppFirebaseEnv.prod;
  String get label => isProduction ? 'production' : 'development';
}

/// Deteksi apakah [FirebaseOptions] masih berisi placeholder sebelum
/// `flutterfire configure` dijalankan.
bool isPlaceholderFirebaseOptions(FirebaseOptions options) {
  final values = [
    options.apiKey,
    options.appId,
    options.messagingSenderId,
    options.projectId,
  ];
  return values.any(
    (v) => v.trim().isEmpty || v.contains('REPLACE_WITH_'),
  );
}
