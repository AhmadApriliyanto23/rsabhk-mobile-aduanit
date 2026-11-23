# Layanan IT RSAB — Portal Permintaan, Komplain & Monitoring IT (`req_rsab`)

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14+-0175C2?logo=dart&logoColor=white)
![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-0EA5E9)
![Architecture](https://img.shields.io/badge/Architecture-Feature--First%20Layered-0B5CAD)
![State Management](https://img.shields.io/badge/State-Riverpod%203-38BDF8)
![Routing](https://img.shields.io/badge/Routing-GoRouter-16A34A)
![Tests](https://img.shields.io/badge/Automated%20Tests-41%20Passing-15803D)

An enterprise cross-platform **Flutter** application built for **Kemenkes RSAB Harapan Kita** to streamline hospital IT Service Management (ITSM) — combining IT service requests, hardware/network/application complaint reporting, ticket status tracking, technician SLA analytics, and SIMRS/Serenic infrastructure monitoring inside a **Liquid Glass v2 (iOS 26–inspired)** interface.

---

## Table of Contents

1. [Overview & Role Workflows](#overview--role-workflows)
2. [Architecture & State Management](#architecture--state-management)
3. [Design System, Motion & Accessibility](#design-system-motion--accessibility)
4. [Tech Stack](#tech-stack)
5. [Platform Support (Android & iOS)](#platform-support-android--ios)
6. [Getting Started](#getting-started)
7. [Backend API Configuration](#backend-api-configuration)
8. [API Contract Summary](#api-contract-summary)
9. [Testing & Verification](#testing--verification)
10. [Build & Release Guide](#build--release-guide)
11. [Project Structure](#project-structure)
12. [Troubleshooting](#troubleshooting)

---

## Overview & Role Workflows

### Unified Authentication & Automatic Role Routing
- A single login screen (**Portal Layanan IT RSAB**) authenticates against `POST /api/v1/login`.
- Centralized `GoRouter` guards bound to `authSessionProvider` automatically route:
  - **Admin / IT Technicians** (`is_admin == true`) → `/admin` (`AdminDashboardPage`).
  - **Hospital Unit Requesters** → `/home` (`HomePage`), while blocking unauthorized access to `/admin`.

### Hospital Unit / Requester Portal (`/home`)
- **Request Permintaan Baru** (`/permintaan`): Submit IT service requests (*Pembuatan Aplikasi Baru*, *Pengembangan Aplikasi*, *Permintaan Data*) with searchable unit picker, conditional fields, captcha verification, and multi-file attachments (up to 10 files, max 5 MB each, `JPG/JPEG/PNG/PDF`).
- **Permintaan Komplain Hardware / IT** (`/komplain`): Report *Hardware*, *Jaringan*, *Software*, or *Sistem Aplikasi* incidents for both **Internal** and **External** reporters.
- **Cek Status Permintaan** (`/cek-status`): Real-time ticket lookup and complete chronological handling history by ticket number.
- **Dashboard Permintaan** (`/dashboard-req`): Filterable overview of submitted tickets by status, room/unit, date range, and keyword, plus post-handling rating/review submission.
- **Notifikasi Layanan IT**: Interactive glass bottom sheet for IT helpdesk announcements and quick ticket status tracking.

### Admin & IT Technician Console (`/admin`)
Organized into 4 streamlined bottom-bar domains (zero duplicate menus):
1. **Dashboard (`Dashboard Komplain`)**: Monthly period selector (`Periode Bulan` + `Tampilkan`), 6 status KPI cards (`Dibuat`, `Proses`, `Pending`, `Menunggu Ulasan`, `Selesai`, `Total Periode`), and a 9-column **Performa Teknisi** SLA & rating table (`Proses < 15m`, `Proses ≥ 15m`, `Selesai < 30m`, `Selesai ≥ 30m`, average rating, review count).
2. **Permintaan (`List Permintaan`)**: Live ticket queue with search, status/unit filters, **Tindak Lanjut** bottom sheet (status update, technician assignment, priority, resolution notes), and **Detail & Histori** dialog.
3. **Monitoring (`Smart` | `Serenic`)**:
   - **Smart**: Real-time health checks (`Status Code`, `Latency`, `Last check`) for `SmartV1 (Apache)`, `DATOL`, `Java(P)`, and `Java(S)`, plus `Monitoring Database SMART` active connections and query cancellation actions (`> 1 Menit`, `> 2 Menit`, `Cancel All`).
   - **Serenic**: Unsent encounter queue monitoring and dispatch actions (`Prerequisites`, `New Encounter`, `Completed Encounter`).
4. **Master (`User` | `Aplikasi SIMRS`)**: Live directory of active IT users/technicians, hospital units, and SIMRS applications.

---

## Architecture & State Management

This codebase uses a **Feature-First Layered Architecture** engineered for long-term maintainability and testability:

```text
┌────────────────────────────────────────────────────────────────┐
│ Presentation Layer (lib/features/*/presentation/)              │
│ Pages, Modular Section Widgets, Bottom Sheets, View Models     │
└───────────────────────────────┬────────────────────────────────┘
                                │
┌───────────────────────────────▼────────────────────────────────┐
│ App & Orchestration Layer (lib/app/)                           │
│ Riverpod DI (providers.dart) • GoRouter + Role Guards          │
└───────────────────────────────┬────────────────────────────────┘
                                │
┌───────────────────────────────▼────────────────────────────────┐
│ Data Layer (lib/features/*/data/ & lib/core/network/)          │
│ Domain Repositories • Injectable MobileApiClient • ApiConfig   │
└───────────────────────────────┬────────────────────────────────┘
                                │
┌───────────────────────────────▼────────────────────────────────┐
│ Laravel Backend REST API (/api/v1/*) + PostgreSQL              │
└────────────────────────────────────────────────────────────────┘
```

- **Dependency Injection**: `apiClientProvider`, `authRepositoryProvider`, `adminRepositoryProvider`, `adminMonitoringRepositoryProvider`, and `authSessionProvider` in `lib/app/di/providers.dart`.
- **Declarative Routing**: `appRouterProvider` in `lib/app/router/app_router.dart` listens to `authSessionProvider` via `refreshListenable` to enforce role-based redirects automatically.
- **Testability**: `MobileApiClient` accepts an injectable `http.Client`, enabling isolated repository unit tests via `MockClient` without network dependencies.

---

## Design System, Motion & Accessibility

All visual tokens, surfaces, and animations live in `lib/core/ui/`:

- **Typography**: **IBM Plex Sans** (`google_fonts`) with optical letter-spacing, comfortable line-height (`1.42–1.50`), and `FontFeature.tabularFigures()` for vertically aligned KPIs, ticket numbers, and latency values.
- **Floating Slide-Glass Navigation (`AppGlassNavBar`)**:
  - Single reusable wrapper (`lib/core/ui/shell/app_glass_nav_bar.dart`) with press-and-slide tab selection (RTL-aware), sliding translucent pill with **squash & stretch**, **elastic bounce** on commit and re-tap, haptic feedback (`selectionClick` & `lightImpact`), outline → filled icon cross-fade, scroll-to-minimize, and automatic hiding when the soft keyboard opens.
- **Directional Tab Transitions (`GlassDirectionalTabTransition`)**: Smooth 280 ms `Curves.easeOutCubic` directional slide + fade-through while preserving tab state.
- **GPU & Low-End Performance Budget**:
  - Strictly enforces **<= 3 active `BackdropFilter`s per screen** (and **exactly 1 `BackdropFilter`** for the floating nav bar, wrapped in `RepaintBoundary`).
  - Toggleable 0-blur solid frosted fallback via `GlassSurface.lowEndFallbackMode` and `AppGlassNavBar.lowEndFallbackMode`, automatically activated when `highContrast` or `accessibleNavigation` is enabled.
- **WCAG AA & Accessibility**:
  - Color contrast `>= 4.5:1` across Light and Dark themes.
  - Minimum `48dp` interactive touch targets and full `Semantics` labels.
  - Honors `MediaQuery.disableAnimations` (disables bounce, squash & stretch, and slide transitions).
  - Verified zero layout overflow on compact viewports (`320dp @ 1.3x` and `360x800 @ 1.5x`).

---

## Tech Stack

| Category | Package / Tool | Purpose |
|---|---|---|
| Framework | Flutter (Material 3) / Dart `^3.14.0` | Cross-platform UI runtime |
| State & DI | `flutter_riverpod` | Reactive state & provider DI |
| Routing | `go_router` | Declarative routing & role guards |
| Networking | `http` | REST JSON & multipart file uploads |
| Typography | `google_fonts` | `IBM Plex Sans` font family |
| Motion & Loading | `animations`, `skeletonizer` | Shared-axis transitions & skeleton loaders |
| File Picker | `file_picker` | Multi-file attachment selection (`JPG/PNG/PDF`) |

---

## Platform Support (Android & iOS)

| Platform | Configuration Status | Key Details |
|---|---|---|
| **Android** | **Verified (`assembleDebug` OK)** | `compileSdk = 36`, Java 17, `INTERNET` permission, `usesCleartextTraffic="true"` for local/LAN dev, `adjustResize` keyboard handling, app label `Layanan IT RSAB`. |
| **iOS** | **Config Ready (Requires macOS/Xcode to compile `.ipa`)** | `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, `NSAppTransportSecurity` configured for local networking, `NSPhotoLibraryUsageDescription` & `NSDocumentsFolderUsageDescription` configured for `file_picker`, `SafeArea` + home-indicator insets handled, display name `Layanan IT RSAB`. |
| **Web / Desktop** | **Supported** | Auto-targets `http://127.0.0.1:8000/api/v1` (requires CORS on backend for Web). |

> **Production iOS Security Checklist**: Before App Store / TestFlight distribution over HTTPS, remove `NSAllowsArbitraryLoads` from `ios/Runner/Info.plist` (and set `android:usesCleartextTraffic="false"` in `AndroidManifest.xml`).

---

## Getting Started

### Prerequisites
- Flutter SDK (Dart `^3.14.0`)
- **For Android**: Android Studio + Android SDK (API 36) / Emulator
- **For iOS**: macOS + Xcode + CocoaPods
- Running Laravel backend exposing `/api/v1/*`

### Local Development Setup

```bash
# 1. Clone repository
git clone <repository-url>
cd mobile-req

# 2. Fetch packages
flutter pub get

# 3. Run on Android Emulator (default API: http://10.0.2.2:8000/api/v1)
flutter run

# 4. Run on iOS Simulator on macOS (default API: http://127.0.0.1:8000/api/v1)
flutter run -d "iPhone"
```

---

## Backend API Configuration

`ApiConfig.baseUrl` (`lib/core/network/api_client.dart`) selects the optimal default URL per platform and supports runtime overrides via `--dart-define`:

| Environment | URL Used | Run Command |
|---|---|---|
| **Android Emulator** | `http://10.0.2.2:8000/api/v1` | `flutter run` |
| **iOS Simulator / Web / Desktop** | `http://127.0.0.1:8000/api/v1` | `flutter run` |
| **Physical Android (USB)** | `http://127.0.0.1:8000/api/v1` | `adb reverse tcp:8000 tcp:8000` then `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1` |
| **Physical Device (Wi-Fi LAN)** | `http://<HOST_LAN_IP>:8000/api/v1` | Run Laravel with `php artisan serve --host=0.0.0.0 --port=8000`, then `flutter run --dart-define=API_BASE_URL=http://<HOST_LAN_IP>:8000/api/v1` |
| **Staging / Production** | `https://<API_DOMAIN>/api/v1` | `flutter run --dart-define=API_BASE_URL=https://<API_DOMAIN>/api/v1` |

---

## API Contract Summary

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/api/v1/ping` | Health check (`{"success": true, "data": {"status": "ok"}}`) |
| `POST` | `/api/v1/login` | User authentication & role resolution (`is_admin`, `is_teknisi`, `role_id`) |
| `GET` | `/api/v1/options` | Master options (`units`, `rooms`, types, statuses, `teknisi`) |
| `GET` | `/api/v1/dashboard` | Requester dashboard counters & latest tickets |
| `POST` | `/api/v1/permintaan` | Create IT service request (JSON or multipart attachments) |
| `GET` | `/api/v1/permintaan/status/{ticketNo}` | Service request status & audit history |
| `GET` / `POST` | `/api/v1/komplain` | Paginated complaint list or create complaint |
| `GET` | `/api/v1/komplain/status/{ticketNo}` | Complaint status & audit history |
| `POST` | `/api/v1/komplain/{ticketNo}/ulasan` | Submit rating & review |
| `GET` | `/api/v1/admin/dashboard-komplain?bulan=YYYY-MM` | Monthly complaint metrics, technician SLA performance, & metadata |
| `POST` | `/api/v1/admin/komplain/{ticketNo}/tindak-lanjut` | Update status, assign technician(s), & log notes |
| `GET` / `POST` | `/api/v1/admin/monitoring-smart` & `/cancel` | Live service health checks & DB SMART query cancellation |
| `GET` / `POST` | `/api/v1/admin/serenic/unsent-encounters` & `/send/{action}` | Serenic encounter monitoring & dispatch |
| `GET` | `/api/v1/admin/users` & `/aplikasi` | Master IT users & SIMRS application catalog |

---

## Testing & Verification

```bash
# Static analysis
flutter analyze

# Execute all 41 automated unit, widget, router, accessibility & QA tests
flutter test
```

| Test Suite | Coverage |
|---|---|
| `test/accessibility_performance_test.dart` | WCAG AA contrast ratios, `<= 3 BackdropFilter` budget, Semantics tree |
| `test/app_glass_nav_bar_test.dart` | Tap, slide-to-select, re-tap bounce, keyboard auto-hide, `320dp @ 1.3x`, low-end fallback |
| `test/app_router_test.dart` | `GoRouter` + `Riverpod` Admin/User role guards & logout redirects |
| `test/dashboard_v2_test.dart` | Dashboard v2 layout geometry, Admin workflows, overflow checks at `360x800 @ 1.5x` |
| `test/motion_test.dart` | Spring motion & `MediaQuery.disableAnimations` compliance |
| `test/qa_regression_test.dart` | End-to-end form validation, navigation parity, Light & Dark themes |
| `test/repositories_test.dart` | Isolated `MockClient` unit tests for `AuthRepository`, `AdminRepository`, & `AdminMonitoringRepository` |
| `test/widget_test.dart` | Core screen rendering & input validation checks |

---

## Build & Release Guide

### Android
```bash
# Debug APK
flutter build apk --debug

# Release APK (production HTTPS endpoint)
flutter build apk --release --dart-define=API_BASE_URL=https://<API_DOMAIN>/api/v1

# Google Play App Bundle (AAB)
flutter build appbundle --release --dart-define=API_BASE_URL=https://<API_DOMAIN>/api/v1
```

### iOS (macOS + Xcode Required)
```bash
flutter pub get
flutter build ipa --release --dart-define=API_BASE_URL=https://<API_DOMAIN>/api/v1
```
*(Configure **Signing & Capabilities → Team** in `ios/Runner.xcworkspace` before archiving).*

---

## Project Structure

```text
lib/
├── main.dart                                 # Entry point (ProviderScope + MaterialApp.router)
├── app/
│   ├── di/providers.dart                     # Riverpod providers & AuthSessionNotifier
│   └── router/app_router.dart                # GoRouter declarative routes & role guards
├── core/
│   ├── network/api_client.dart               # ApiConfig, ApiException, MobileApiClient
│   └── ui/
│       ├── background/                       # AuroraBackground
│       ├── components/                       # GlassButton, GlassCard, GlassChip, GlassDialog, GlassSheet, GlassSnackBar, GlassTextFormField
│       ├── glass/                            # GlassSurface (frosted, tinted, bar, simulated, fallback)
│       ├── motion/                           # LiquidMotion & GlassDirectionalTabTransition
│       ├── shell/                            # AppGlassNavBar, GlassFloatingNavBar, GlassAppBar, GlassScaffold
│       ├── theme/                            # LiquidGlassTheme (IBM Plex Sans, Light & Dark)
│       └── tokens/                           # DashboardV2Tokens & LiquidGlassTokens
├── features/
│   ├── admin/
│   │   ├── data/                             # AdminRepository, AdminMonitoringRepository
│   │   └── presentation/                     # AdminDashboardPage, models, & modular section widgets
│   ├── auth/
│   │   ├── data/                             # AuthRepository
│   │   └── presentation/pages/               # LoginPage
│   ├── dashboard_req/presentation/pages/     # DashboardReqPage
│   ├── home/presentation/pages/              # HomePage
│   ├── komplain/presentation/pages/          # KomplainFormPage
│   ├── permintaan/presentation/pages/        # RequestFormPage
│   └── status/presentation/pages/            # CekStatusPage
└── services/
    └── api_service.dart                      # Backwards-compatible API facade
```

---

## Troubleshooting

- **Android Emulator cannot reach local Laravel (`Connection refused`)**:
  Ensure Laravel is running on port `8000` (`php artisan serve`) and do not override `API_BASE_URL` with `127.0.0.1` on Android Emulator (use the default `10.0.2.2:8000`).
- **Physical device cannot reach local Laravel**:
  Start Laravel with `php artisan serve --host=0.0.0.0 --port=8000`, allow port `8000` in Windows Firewall, or use `adb reverse tcp:8000 tcp:8000` over USB.
- **Low-end device frame drops**:
  Enable `GlassSurface.lowEndFallbackMode = true;` (and `AppGlassNavBar.lowEndFallbackMode = true;`) to switch all glass surfaces to crisp 0-blur frosted solids.
