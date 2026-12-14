# Panduan Aktivasi Firebase & Cloud Firestore (Dev & Production)

Fondasi Firebase, Firebase Auth Custom Token, Cloud Firestore, dan cache `SharedPreferences` sudah siap dipakai. Saat project Firebase sudah dibuat di Firebase Console, ikuti langkah berikut untuk menyambungkan kredensial asli.

---

## 1. Siapkan 2 Firebase Project Terpisah
- **Development:** mis. `rsabhk-mobile-dev`
- **Production:** mis. `simrs-rsab-prod`

Aktifkan layanan di masing-masing project:
1. **Authentication** → biarkan aktif (login memakai Custom Token dari server Laravel).
2. **Cloud Firestore** → pilih region terdekat (`asia-southeast2` Jakarta) dalam **Production Mode**.
3. **App Check** (disarankan sebelum rilis Play Store / App Store) → aktifkan Play Integrity (Android) & App Attest (iOS).

---

## 2. Konfigurasi Flutter (`c:\mobile-req`)

Install FlutterFire CLI lalu generate konfigurasi untuk masing-masing environment:

```bash
dart pub global activate flutterfire_cli

# Development
flutterfire configure \
  --project=rsabhk-mobile-dev \
  --out=lib/core/firebase/firebase_options_dev.dart

# Production
flutterfire configure \
  --project=simrs-rsab-prod \
  --out=lib/core/firebase/firebase_options_prod.dart
```

Setelah generate, ubah nama class di masing-masing file menjadi:
- `FirebaseOptionsDev` di `lib/core/firebase/firebase_options_dev.dart`
- `FirebaseOptionsProd` di `lib/core/firebase/firebase_options_prod.dart`

Jalankan aplikasi dengan memilih environment:

```bash
# Development (default)
flutter run --dart-define=APP_ENV=dev

# Production
flutter build apk --release --dart-define=APP_ENV=prod
```

Deploy Security Rules yang sudah disiapkan di root repo:

```bash
firebase deploy --only firestore:rules --project rsabhk-mobile-dev
firebase deploy --only firestore:rules --project simrs-rsab-prod
```

---

## 3. Konfigurasi Backend Laravel (`C:\Appmobile\permintaan_simrs-rsab`)

1. Di Firebase Console → **Project Settings → Service Accounts → Generate new private key**.
2. Simpan file JSON di server Laravel (sudah di-`.gitignore`, jangan pernah commit ke Git):
   - Dev: `storage/app/firebase/service-account-dev.json`
   - Prod: `storage/app/firebase/service-account-prod.json`
3. Tambahkan di `.env` server Laravel:

```env
FIREBASE_ENABLED=true
FIREBASE_ENV=production
FIREBASE_PROJECT_ID=simrs-rsab-prod
FIREBASE_CREDENTIALS=storage/app/firebase/service-account-prod.json
FIREBASE_CUSTOM_TOKEN_TTL=3600
```

4. Endpoint yang tersedia otomatis:
   - `POST /api/v1/login` → menyertakan `data.firebase_custom_token` saat aktif.
   - `POST /api/v1/auth/firebase-token` (Bearer auth) → menerbitkan ulang custom token jika diperlukan.

---

## 4. Arsitektur Sinkronisasi Cloud Firestore ↔ SharedPreferences

- **Stale-While-Revalidate:** UI selalu membaca `SharedPreferences` lebih dulu (`0ms`, offline-safe), lalu menyinkronkan dengan Cloud Firestore di background dan memperbarui cache lokal (`fs_v1_*` dengan `schema_version` & TTL).
- **Keamanan Data:** Token sesi tetap disimpan di `FlutterSecureStorage`, sedangkan `SharedPreferences` hanya menyimpan konfigurasi & preferensi non-sensitif. Cache per-user otomatis dibersihkan saat logout (`LocalPrefsStore.clearUserScoped()`).
