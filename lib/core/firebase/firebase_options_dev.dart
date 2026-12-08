import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Konfigurasi Firebase untuk environment **DEVELOPMENT**.
///
/// Ganti isi file ini menggunakan FlutterFire CLI setelah project Firebase Dev dibuat:
/// `flutterfire configure --project=simrs-rsab-dev --out=lib/core/firebase/firebase_options_dev.dart`
class FirebaseOptionsDev {
  FirebaseOptionsDev._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REPLACE_WITH_DEV_WEB_API_KEY',
    appId: 'REPLACE_WITH_DEV_WEB_APP_ID',
    messagingSenderId: 'REPLACE_WITH_DEV_SENDER_ID',
    projectId: 'REPLACE_WITH_DEV_PROJECT_ID',
    authDomain: 'REPLACE_WITH_DEV_PROJECT_ID.firebaseapp.com',
    storageBucket: 'REPLACE_WITH_DEV_PROJECT_ID.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_WITH_DEV_ANDROID_API_KEY',
    appId: 'REPLACE_WITH_DEV_ANDROID_APP_ID',
    messagingSenderId: 'REPLACE_WITH_DEV_SENDER_ID',
    projectId: 'REPLACE_WITH_DEV_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_DEV_PROJECT_ID.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_WITH_DEV_IOS_API_KEY',
    appId: 'REPLACE_WITH_DEV_IOS_APP_ID',
    messagingSenderId: 'REPLACE_WITH_DEV_SENDER_ID',
    projectId: 'REPLACE_WITH_DEV_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_DEV_PROJECT_ID.firebasestorage.app',
    iosBundleId: 'id.go.rsabhk.reqRsab.dev',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'REPLACE_WITH_DEV_MACOS_API_KEY',
    appId: 'REPLACE_WITH_DEV_MACOS_APP_ID',
    messagingSenderId: 'REPLACE_WITH_DEV_SENDER_ID',
    projectId: 'REPLACE_WITH_DEV_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_DEV_PROJECT_ID.firebasestorage.app',
    iosBundleId: 'id.go.rsabhk.reqRsab.dev',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'REPLACE_WITH_DEV_WINDOWS_API_KEY',
    appId: 'REPLACE_WITH_DEV_WINDOWS_APP_ID',
    messagingSenderId: 'REPLACE_WITH_DEV_SENDER_ID',
    projectId: 'REPLACE_WITH_DEV_PROJECT_ID',
    storageBucket: 'REPLACE_WITH_DEV_PROJECT_ID.firebasestorage.app',
  );
}
