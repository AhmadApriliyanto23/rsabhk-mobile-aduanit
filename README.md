# Layanan IT RSAB (`req_rsab`)

Cross-platform Flutter client for **Kemenkes RSAB Harapan Kita** IT Service Management. Provides a unified portal for hospital units to submit and track IT requests/complaints, and an Admin console for ticket follow-up, technician SLA monitoring, and SIMRS/Serenic system health checks.

## Features

- **Role-Based Access**: Single login (`POST /api/v1/login`) with automatic routing via `GoRouter` guards (`/home` for Hospital Units, `/admin` for Admin & IT Technicians).
- **Unit Requester Portal (`/home`)**: Submit IT service requests (with multi-file attachments up to 10 files / 5 MB), report hardware/network/application complaints, track ticket status & history, filter tickets, and submit service ratings.
- **Admin & Technician Console (`/admin`)**:
  - **Dashboard**: Monthly complaint statistics (`Periode Bulan`) and technician SLA/rating performance table.
  - **Permintaan**: Searchable ticket queue with status/unit filters, follow-up (`Tindak Lanjut`) sheet, and detail history.
  - **Monitoring (`Smart` | `Serenic`)**: Live health checks for SmartV1, DATOL, Java(P), Java(S), DB SMART active queries, and Serenic encounter dispatch.
  - **Master (`User` | `Aplikasi SIMRS`)**: IT user/technician directory, hospital units, and SIMRS application catalog.

## Architecture & Stack

Follows a **Feature-First Layered Architecture**:

```text
lib/
├── main.dart               # ProviderScope + MaterialApp.router
├── app/                    # Riverpod DI (di/) and GoRouter role guards (router/)
├── core/                   # Network client (network/) and Liquid Glass v2 UI system (ui/)
├── features/               # Feature modules: admin, auth, dashboard_req, home, komplain, permintaan, status
└── services/               # Backwards-compatible ApiService facade
```

- **State & DI**: `flutter_riverpod`
- **Routing**: `go_router`
- **Networking**: `dio` (`MobileApiClient` with granular timeouts, Bearer token hook, idempotent `GET` retry, multipart progress, and redacted debug logging)
- **UI**: Liquid Glass v2 (`lib/core/ui/`), `IBM Plex Sans` (`google_fonts`), `animations`, `skeletonizer`, `file_picker`
- **Performance & Accessibility**: Capped at `<= 3` active `BackdropFilter`s per screen, automatic 0-blur fallback (`GlassSurface.lowEndFallbackMode` / `AppGlassNavBar.lowEndFallbackMode` / High Contrast), WCAG AA contrast, and `MediaQuery.disableAnimations` support.

## Getting Started

### Prerequisites
- Flutter SDK (Dart `^3.14.0`)
- Running Laravel backend exposing `/api/v1/*`
- Android Studio / Android SDK (Android) or macOS + Xcode (iOS)

### Run Locally

```bash
flutter pub get
flutter run
```

## API Configuration

`ApiConfig.baseUrl` (`lib/core/network/api_client.dart`) selects the local default automatically and can be overridden via `--dart-define`:

| Target | Base URL | Command |
|---|---|---|
| Android Emulator | `http://10.0.2.2:8000/api/v1` | `flutter run` |
| iOS Simulator / Web / Desktop | `http://127.0.0.1:8000/api/v1` | `flutter run` |
| Physical Android (USB) | `http://127.0.0.1:8000/api/v1` | `adb reverse tcp:8000 tcp:8000` then `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1` |
| Physical Device (Wi-Fi LAN) | `http://<HOST_IP>:8000/api/v1` | Start Laravel with `--host=0.0.0.0`, then `flutter run --dart-define=API_BASE_URL=http://<HOST_IP>:8000/api/v1` |
| Production / Staging | `https://<DOMAIN>/api/v1` | `flutter build apk --release --dart-define=API_BASE_URL=https://<DOMAIN>/api/v1` |

## Testing & Build

```bash
# Static analysis
flutter analyze

# Full unit, widget, router, accessibility, and regression test suite
flutter test

# Android release builds
flutter build apk --release --dart-define=API_BASE_URL=https://<DOMAIN>/api/v1
flutter build appbundle --release --dart-define=API_BASE_URL=https://<DOMAIN>/api/v1

# iOS release build (macOS + Xcode required)
flutter build ipa --release --dart-define=API_BASE_URL=https://<DOMAIN>/api/v1
```

## Platform Notes

- **Android**: Configured with `compileSdk = 36`, Java 17, `INTERNET` permission, `adjustResize`, and `usesCleartextTraffic="true"` for local HTTP development.
- **iOS**: Configured with deployment target `15.0`, `NSAppTransportSecurity` for local HTTP networking, and `NSPhotoLibraryUsageDescription` / `NSDocumentsFolderUsageDescription` for `file_picker`.
- **Production Hardening**: Before production release over HTTPS, remove `NSAllowsArbitraryLoads` from `ios/Runner/Info.plist` and set `android:usesCleartextTraffic="false"` in `android/app/src/main/AndroidManifest.xml`.
