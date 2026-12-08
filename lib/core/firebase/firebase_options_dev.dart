import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

import '../../firebase_options.dart';

/// Konfigurasi Firebase untuk environment **DEVELOPMENT** (`simrs-rsab-dev`).
///
/// Mengambil konfigurasi resmi hasil `flutterfire configure` dari
/// `lib/firebase_options.dart`.
class FirebaseOptionsDev {
  FirebaseOptionsDev._();

  static FirebaseOptions get currentPlatform =>
      DefaultFirebaseOptions.currentPlatform;

  static const FirebaseOptions web = DefaultFirebaseOptions.web;
  static const FirebaseOptions android = DefaultFirebaseOptions.android;
  static const FirebaseOptions ios = DefaultFirebaseOptions.ios;
  static const FirebaseOptions macos = DefaultFirebaseOptions.macos;
  static const FirebaseOptions windows = DefaultFirebaseOptions.windows;
}
