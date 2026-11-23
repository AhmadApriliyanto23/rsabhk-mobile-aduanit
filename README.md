# Portal Layanan IT — RSAB Harapan Kita (`req_rsab`)

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14+-0175C2?logo=dart&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-Feature--First%20Layered-0B5CAD)
![State Management](https://img.shields.io/badge/State-Riverpod%203-0EA5E9)
![Routing](https://img.shields.io/badge/Routing-GoRouter-16A34A)
![Tests](https://img.shields.io/badge/Tests-41%20Passing-15803D)

A cross-platform **Flutter** mobile & web application for **Kemenkes RSAB Harapan Kita** IT Service Management — unifying IT service requests, hardware/software complaint reporting, real-time ticket tracking, technician performance analytics, and SIMRS/Serenic infrastructure monitoring in a **Liquid Glass v2 (iOS 26–inspired)** interface.

---

## Table of Contents

1. [Key Features](#key-features)
2. [Architecture](#architecture)
3. [Design System & Accessibility](#design-system--accessibility)
4. [Tech Stack](#tech-stack)
5. [Getting Started](#getting-started)
6. [Backend API Configuration](#backend-api-configuration)
7. [API Endpoints Overview](#api-endpoints-overview)
8. [Testing & Quality Assurance](#testing--quality-assurance)
9. [Project Structure](#project-structure)

---

## Key Features

### Automatic Role-Based Access (`GoRouter` + `Riverpod`)
- Single unified login screen (`Portal Layanan IT RSAB`) backed by `POST /api/v1/login`.
- Automatically routes **Admin / IT Technicians** to `/admin` (`AdminDashboardPage`) and **Hospital Unit Requesters** to `/home` (`HomePage`), with centralized route guards protecting `/admin`.

### User / Unit Requester Portal (`/home`)
- **Request Permintaan Baru**: Submit new IT service requests (New Application, Enhancement, Data Request) with unit search, conditional fields, captcha validation, and optional multi-file attachments (up to 10 files, 5 MB each).
- **Permintaan Komplain Hardware / IT**: Report Hardware, Network, Software, or Application issues for both Internal and External reporters.
- **Cek Status Permintaan**: Track ticket status and full handling history by ticket number.
- **Dashboard Permintaan**: Filterable ticket overview by status, room/unit, date range, and keyword, plus service review/rating submission.
- **Notifikasi Layanan IT**: Quick glass sheet for helpdesk announcements and direct ticket tracking.

### Admin & IT Technician Console (`/admin`)
- **Dashboard Komplain**: Monthly period filter (`Periode Bulan` + `Tampilkan`), 6 complaint status KPI cards (`Dibuat`, `Proses`, `Pending`, `Menunggu Ulasan`, `Selesai`, `Total Periode`), and a 9-column **Performa Teknisi** SLA & rating table.
- **List Permintaan**: Unified ticket queue with live search, status/unit filtering, interactive **Tindak Lanjut** bottom sheet (status update, technician assignment, priority, resolution notes), and **Detail & Histori** dialog.
- **Monitoring (`Smart` | `Serenic`)**:
  - **Monitoring Smart**: Live health status, HTTP status code, and latency for `SmartV1 (Apache)`, `DATOL`, `Java(P)`, and `Java(S)`, plus `Monitoring Database SMART` active connections and query cancellation triggers.
  - **Monitoring Serenic**: Unsent encounter queue monitoring and SatuSehat/Serenic dispatch actions (`Prerequisites`, `New Encounter`, `Completed Encounter`).
- **Master (`User` | `Aplikasi SIMRS`)**: Live directory of IT technicians/users, hospital units, and SIMRS applications.

---

## Architecture

The project follows a **Feature-First Layered Architecture** designed for scalability, testability, and clean separation of concerns:

```text
Presentation (Pages & Modular Widgets)
       │
       ▼
App Layer (Riverpod Providers + GoRouter Role Guards)
       │
       ▼
Domain Data Repositories (Auth, Admin, AdminMonitoring)
       │
       ▼
Core Network (Injectable MobileApiClient + ApiConfig + ApiException)
       │
       ▼
Laravel REST API (/api/v1/*)
```

- **State & DI**: `flutter_riverpod` (`ProviderScope`, `NotifierProvider`, repository providers).
- **Routing**: `go_router` with `refreshListenable` bound to `authSessionProvider` for automatic role-based redirects.
- **Backwards-Compatible Facade**: `ApiService` delegates to `MobileApiClient` and domain repositories while keeping legacy service calls intact.

---

## Design System & Accessibility

Built around a reusable **Liquid Glass v2** design system located in `lib/core/ui/`:

- **Typography**: `IBM Plex Sans` via `google_fonts` with optical letter-spacing, comfortable line-heights, and `FontFeature.tabularFigures()` for aligned KPIs, ticket IDs, and latencies.
- **Floating Slide-Glass Navigation (`AppGlassNavBar`)**:
  - Press-and-slide across tabs (RTL-aware), sliding translucent pill with **squash & stretch**, **elastic bounce** on commit and re-tap, haptic feedback (`selectionClick` & `lightImpact`), outline → filled icon transitions, and auto-hide when the soft keyboard opens.
- **Performance Guardrails**:
  - Enforces **<= 3 active `BackdropFilter` surfaces per screen** (exact 1 `BackdropFilter` for the nav bar wrapped in `RepaintBoundary`).
  - Automatic **0-blur solid frosted fallback** via `GlassSurface.lowEndFallbackMode` / `AppGlassNavBar.lowEndFallbackMode`, `MediaQuery.highContrast`, or `MediaQuery.accessibleNavigation`.
- **Accessibility**: WCAG AA contrast ratios (`>= 4.5:1`), `>= 48dp` minimum touch targets, `MediaQuery.disableAnimations` (Reduce Motion) compliance, and zero overflow verified down to `320dp @ 1.3x` and `360x800 @ 1.5x` text scale.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Material 3) & Dart `^3.14.0` |
| State Management & DI | `flutter_riverpod` |
| Routing & Guards | `go_router` |
| Networking | `http` (`MobileApiClient`) |
| UI & Motion | `google_fonts` (`IBM Plex Sans`), `animations`, `skeletonizer` |
| File Handling | `file_picker` |
| Backend Integration | Laravel REST API (`/api/v1/*`) + PostgreSQL |

---

## Getting Started

### Prerequisites
- Flutter SDK (compatible with Dart `^3.14.0`)
- Android Studio / Android Emulator (or physical Android/iOS device)
- Running Laravel backend server exposing `/api/v1/*`

### Installation

```bash
# 1. Clone the repository
git clone <repository-url>
cd mobile-req

# 2. Install Flutter dependencies
flutter pub get

# 3. Run on Android Emulator / connected device
flutter run
```

---

## Backend API Configuration

`ApiConfig.baseUrl` (defined in `lib/core/network/api_client.dart`) automatically resolves the best local development URL:

| Target Environment | Default Base URL | Command |
|---|---|---|
| **Android Emulator** | `http://10.0.2.2:8000/api/v1` | `flutter run` |
| **Web / iOS Simulator / Desktop** | `http://127.0.0.1:8000/api/v1` | `flutter run -d chrome` |
| **Physical Android (USB)** | `http://127.0.0.1:8000/api/v1` | `adb reverse tcp:8000 tcp:8000` then `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1` |
| **Physical Device (Same Wi-Fi LAN)** | `http://<HOST_IP>:8000/api/v1` | Start Laravel with `php artisan serve --host=0.0.0.0 --port=8000`, then `flutter run --dart-define=API_BASE_URL=http://<HOST_IP>:8000/api/v1` |
| **Production / Staging** | `https://<DOMAIN>/api/v1` | `flutter build apk --release --dart-define=API_BASE_URL=https://<DOMAIN>/api/v1` |

> **Note:** For Flutter Web, ensure CORS is configured on the Laravel backend to allow the web app origin.

---

## API Endpoints Overview

| Method | Endpoint | Purpose |
|---|---|---|
| `GET` | `/api/v1/ping` | Backend health check |
| `POST` | `/api/v1/login` | Authenticate user & resolve Admin/User role |
| `GET` | `/api/v1/options` | Form options (units, rooms, request/complaint types, statuses, technicians) |
| `GET` | `/api/v1/dashboard` | Requester dashboard summary & latest tickets |
| `POST` | `/api/v1/permintaan` | Submit new IT service request (JSON or multipart with attachments) |
| `GET` | `/api/v1/permintaan/status/{ticketNo}` | Fetch service request detail & history |
| `GET` / `POST` | `/api/v1/komplain` | List or submit IT complaints (internal & external) |
| `GET` | `/api/v1/komplain/status/{ticketNo}` | Fetch complaint detail & history |
| `POST` | `/api/v1/komplain/{ticketNo}/ulasan` | Submit user rating & review |
| `GET` | `/api/v1/admin/dashboard-komplain?bulan=YYYY-MM` | Monthly complaint stats, technician SLA performance, & metadata |
| `POST` | `/api/v1/admin/komplain/{ticketNo}/tindak-lanjut` | Update ticket status, assign technicians, & log notes |
| `GET` / `POST` | `/api/v1/admin/monitoring-smart` & `/cancel` | Health checks (SmartV1/DATOL/Java) & DB SMART query management |
| `GET` / `POST` | `/api/v1/admin/serenic/unsent-encounters` & `/send/{action}` | Serenic encounter monitoring & dispatch |
| `GET` | `/api/v1/admin/users` & `/aplikasi` | Master user/technician & SIMRS application directories |

---

## Testing & Quality Assurance

Run the full automated verification suite:

```bash
# Static analysis
flutter analyze

# Full unit, widget, accessibility, router, and regression test suite (41 tests)
flutter test
```

Test coverage includes:
- `test/accessibility_performance_test.dart` — WCAG AA contrast, `BackdropFilter <= 3` budget, Semantics.
- `test/app_glass_nav_bar_test.dart` — Tap, slide-to-select, re-tap bounce, keyboard auto-hide, `320dp @ 1.3x`, low-end fallback.
- `test/app_router_test.dart` — `GoRouter` + `Riverpod` role guards & logout redirects.
- `test/dashboard_v2_test.dart` — Dashboard v2 geometry, Admin workflows, overflow checks at `360x800 @ 1.5x`.
- `test/motion_test.dart` — Spring motion & `disableAnimations` compliance.
- `test/qa_regression_test.dart` — End-to-end form validation, navigation parity, light/dark themes.
- `test/repositories_test.dart` — Isolated unit tests for `AuthRepository`, `AdminRepository`, and `AdminMonitoringRepository` via `MockClient`.
- `test/widget_test.dart` — Core widget render & field validation checks.

---

## Project Structure

```text
lib/
├── main.dart                         # App entry point (ProviderScope + MaterialApp.router)
├── app/
│   ├── di/providers.dart             # Riverpod DI & AuthSessionNotifier
│   └── router/app_router.dart        # GoRouter routes & role-based redirect guards
├── core/
│   ├── network/api_client.dart       # ApiConfig, ApiException, MobileApiClient
│   └── ui/                           # Liquid Glass v2 design system (theme, tokens, glass, shell, motion, components)
├── features/
│   ├── admin/                        # Admin repositories, models, pages, & modular widgets
│   ├── auth/                         # AuthRepository & LoginPage
│   ├── dashboard_req/                # DashboardReqPage
│   ├── home/                         # HomePage
│   ├── komplain/                     # KomplainFormPage
│   ├── permintaan/                   # RequestFormPage
│   └── status/                       # CekStatusPage
└── services/
    └── api_service.dart              # Backwards-compatible API facade
```
