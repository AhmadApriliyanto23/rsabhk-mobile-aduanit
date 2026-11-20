# Laporan Redesign UI: Liquid Glass (iOS 26 Style)

Dokumentasi pembaruan antarmuka sistem `req_rsab` ke bahasa desain modern **Liquid Glass**.

## 1. Kebijakan & Audit Dependensi Baru

| Package | Constraint (`pubspec.yaml`) | Versi Terpasang (`pubspec.lock`) | Lisensi | Alasan & Peran |
| :--- | :--- | :--- | :--- | :--- |
| `google_fonts` | `^6.2.1` | `6.3.3` | Apache 2.0 / OFL | Mengaktifkan tipografi modern (Plus Jakarta Sans) yang tajam, sangat terbaca di atas permukaan kaca, dan konsisten di Android & iOS. |
| `skeletonizer` | `^3.0.0` | `3.0.0` | MIT | Skeleton loading deklaratif yang mengadopsi struktur widget tree langsung serta kompatibel penuh dengan API `Canvas` Flutter SDK terbaru tanpa mengubah alur logika bisnis atau model. |
| `animations` | `^2.0.11` | `2.2.0` | BSD-3-Clause | Transisi halaman (*SharedAxis*) dan dialog (*FadeScaleTransition* / `showModal`) resmi dari tim Flutter. |

## 2. Struktur Arsitektur Fondasi (`lib/core/ui/`)

- `tokens/liquid_glass_tokens.dart`: Palet warna terpusat, gradient border specular 1px, radiasi iOS 26 (12, 18, 24, 32, Pill), blur sigma (8, 14, 24), dan konstanta motion spring.
- `glass/liquid_glass_surface.dart`: Komponen adapter kaca adaptif dengan 3 tingkat performa (*Premium*, *Standard*, *Fallback*), specular border gradient, diffuse shadow, dan `RepaintBoundary`.
- `background/liquid_aurora_background.dart`: Kanvas latar belakang aurora mesh gradient lembut untuk memberikan refraksi kaca yang hidup dengan tetap menjaga rasio kontras teks WCAG AAA.
- `theme/liquid_glass_theme.dart`: ThemeData lengkap untuk Light Mode & Dark Mode.

## 3. Log Perkembangan Fase

- **Fase 0 — Audit (Read-Only)**: Pemetaan seluruh 6 layar, identifikasi test identifiers, dan analisis dependensi.
- **Fase 1 — Fondasi**: Pembangunan design tokens, adapter LiquidGlassSurface, aurora background, ThemeData Light/Dark, dan pencatatan dependensi.
- **Fase 2 — App Shell**: Pembuatan komponen shell:
  - `GlassFloatingNavBar`: Bottom dock pill bar mengambang dengan spring indicator morphing dan haptic feedback.
  - `GlassAppBar`: Header adaptif tembus pandang dengan specular 1px border.
  - `GlassScaffold`: Scaffold terintegrasi dengan `extendBody: true` dan latar belakang aurora mesh.
  - Redesign `HomePage` dengan struktur shell Liquid Glass tanpa mengubah callback dan alur navigasi.
- **Fase 3 — Komponen Bersama**: Pembuatan pustaka widget kontrol dan presentasi:
  - `GlassCard`: Kartu frosted glass adaptif dengan interaksi tap haptic.
  - `GlassButton`: Tombol interaktif dengan spring scale feedback, touch target minimal 48dp, dan indikator loading terintegrasi.
  - `GlassTextFormField`: Input teks transparan dengan focused border blue glow dan specular border 1px.
  - `GlassChip`: Chip filter & seleksi dengan transisi spring.
  - `showGlassBottomSheet`: Modal bottom sheet dengan rounded top radius 32 dan pill drag handle.
  - `showGlassDialog`: Popup dialog dengan frosted glass surface dan spring scale.
  - `showGlassSnackBar`: Floating pill notification bar.
- **Fase 4 — Layar demi Layar (Screen Redesign & Skeleton Loading)**:
  - `lib/cek_status/form.dart`: Didesain ulang menggunakan `GlassScaffold`, `GlassAppBar`, `GlassCard`, dan `Skeletonizer` deklaratif saat pencarian tiket berlangsung.
  - `lib/req_permintaan/form.dart`: Didesain ulang menggunakan kartu-kartu frosted glass terorganisir, `GlassButton`, `showGlassBottomSheet` untuk pemilihan unit kerja, `showGlassDialog` untuk konfirmasi sukses nomor tiket, dan mempertahankan `DropdownButtonFormField<String>` untuk jenis permintaan.
  - `lib/req_komplain/form.dart`: Didesain ulang dengan kartu kaca bertingkat, radio jenis pelapor (Internal & External), grid kategori komplain (Hardware, Jaringan, Software, Sistem Aplikasi), validasi telepon 13 digit, dan feedback haptic/dialog.
  - `lib/dashboard_req/index.dart`: Didesain ulang dengan hero logo RSAB dalam `GlassCard`, filter card komprehensif, `Skeletonizer` pada tabel komplain saat `_isLoadingTickets` aktif, dan dialog detail tiket `showGlassDialog`.
  - `lib/auth/login.dart`: Terintegrasi penuh dengan `LiquidAuroraBackground`, `GlassCard`, `GlassTextFormField`, dan `GlassButton`.
  - Pembaruan dependensi `skeletonizer: ^3.0.0` untuk kompatibilitas penuh dengan Canvas Flutter SDK terbaru.
  - Seluruh 8 pengujian widget pada `test/widget_test.dart` lulus 100%.
- **Fase 5 — Motion dan Polish**:
  - `lib/core/ui/tokens/liquid_glass_tokens.dart`: Penyempurnaan token motion (`durationSpring: 280ms`, `durationPage: 320ms`, `durationStaggerStep: 40ms`) serta pemisahan kurva `springCurve` (*critically damped* untuk fade/translasi aman) dan `springBounceCurve` (*overshoot* ringan khusus transformasi spasial).
  - `lib/core/ui/motion/liquid_motion.dart`: Pembuatan primitif motion baru tanpa `Timer` (`LiquidMotion`, `LiquidHaptics`, `LiquidStaggeredEntrance`, `LiquidContentTransition`, `LiquidAnimatedExpand`) yang seluruhnya menghormati pengaturan sistem *Reduce Motion*.
  - `lib/core/ui/theme/liquid_glass_theme.dart` & `lib/core/ui/components/glass_dialog.dart`: Integrasi paket `animations` untuk transisi antar halaman (`SharedAxisPageTransitionsBuilder` horizontal) dan dialog (`FadeScaleTransitionConfiguration` via `showModal`).
  - Micro-interactions pada komponen & shell: Press-scale spring feedback pada `GlassCard` & `GlassButton`, haptic seleksi pada `GlassChip` & `GlassFloatingNavBar`, serta animasi ikon tab aktif dan show/hide navbar saat scroll di `HomePage`.
  - Screen polish: Staggered entrance dan `LiquidContentTransition` (skeleton ke data/empty state) di `CekStatusPage`, `DashboardReqPage`, `LoginPage`; `LiquidAnimatedExpand` dan rotasi refresh captcha di `RequestFormPage` dan `KomplainFormPage`; serta `RefreshIndicator.adaptive` pull-to-refresh di `DashboardReqPage`.
  - Pengujian unit/widget baru di `test/motion_test.dart` untuk staggered animation, transisi konten, navbar scroll visibility, dan preferensi *Reduce Motion*.
- **Fase 6 — Aksesibilitas dan Performa**:
  - **Kontras WCAG AA ($\ge$ 4,5:1)**: Pembaruan palet di `lib/core/ui/tokens/liquid_glass_tokens.dart` (`primaryBlue: #0062CC` [5,80:1], `primaryButtonDark: #0066D6` [5,56:1], `primaryBlueDark: #4DA3FF` [6,39:1 di permukaan gelap], `accentRed: #DC2626` [4,83:1], `accentGreenAccessible: #047857` [5,48:1]), token teks semantik (`textSecondary` & `textMuted` Light/Dark), serta warna badge status pada `DashboardReqPage`.
  - **Target Sentuh $\ge$ 48dp & Skala Teks 1,5x**: Perbaikan `LiquidGlassTheme` (`minimumSize: Size(48, 48)` menggantikan `Size.fromHeight(48)` yang berisiko memicu overflow pada `Row`/`Wrap`, plus `outlinedButtonTheme` & `textButtonTheme`), penyesuaian ukuran sentuh `GlassButton`, `GlassChip`, link/checkbox `LoginPage`, radio/grid kategori `KomplainFormPage`, tombol refresh captcha, serta date picker & tombol filter `DashboardReqPage` dengan layout `Wrap`/`LayoutBuilder` responsif pada 360px + skala teks 1,5x.
  - **Reduce Transparency & High Contrast**: `LiquidGlassSurface` dan `LiquidAuroraBackground` otomatis beralih ke permukaan solid berborder tegas tanpa `BackdropFilter` ketika `MediaQuery.highContrast` atau `accessibleNavigation` aktif.
  - **Glass Budget ($\le$ 3 Lapisan Kaca per Layar) & Performa**: Penegakan maksimal 3 `BackdropFilter` aktif per layar di seluruh 6 layar (konten padat dan list scroll memakai `GlassQuality.fallback`), isolasi orb aurora dengan `RepaintBoundary` + `ExcludeSemantics`, `RepaintBoundary` pada item bottom sheet unit kerja, serta `cacheHeight: 144` dan `semanticLabel` pada `Image.asset` logo RSAB.
  - **Pengujian Terotomatisasi**: Penambahan `test/accessibility_performance_test.dart` untuk memvalidasi rasio kontras WCAG AA, budget glass $\le 3$, mode *Reduce Transparency/High Contrast*, target sentuh $\ge$ 48dp tanpa overflow di 360x800 skala 1,5x, dan atribut `Semantics`.
- **Fase 7 — QA dan Laporan Akhir**:
  - **Suite Regresi End-to-End (`test/qa_regression_test.dart`)**: Menambahkan 5 pengujian interaksi menyeluruh yang memverifikasi: (1) validasi form kosong dan alur login ke `HomePage`, (2) navigasi penuh seluruh tab `GlassFloatingNavBar` serta kartu `DashboardReqPage` di `HomePage`, (3) pencarian bottom sheet unit kerja, field kondisional `Lainnya`, dan validator `RequestFormPage` pada tema Light, (4) pilihan kategori, toggle pelapor Internal/External, serta seluruh validator `KomplainFormPage` pada tema Dark, dan (5) validasi `CekStatusPage` serta paritas navigasi tombol `+ Buat Baru` di `DashboardReqPage`.
  - **Perbaikan Bug Runtime QA (`lib/core/ui/components/glass_sheet.dart`)**: Saat pengujian bottom sheet unit kerja dijalankan, QA mendeteksi assertion Flutter karena `ListTile` berada di dalam `DecoratedBox` milik `LiquidGlassSurface` tanpa leluhur `Material` transparan. Diperbaiki dengan membungkus `builder(ctx)` menggunakan `Material(type: MaterialType.transparency)` agar ink splash dan warna seleksi `ListTile` ter-render normal.
  - **Hasil Verifikasi QA Akhir**:
    - `flutter analyze`: **0 error, 0 warning** (hanya 30 `info` depresiasi SDK 3.47 bawaan `package:flutter/material.dart` & `Radio.groupValue`/`onChanged`).
    - `flutter test`: **23/23 lulus** (`test/widget_test.dart`: 8, `test/motion_test.dart`: 5, `test/accessibility_performance_test.dart`: 5, `test/qa_regression_test.dart`: 5).
    - `flutter build web --no-pub`: **Sukses** (`Built build\web`, *Wasm dry run succeeded*, tree-shaking font ikon selesai dalam 42,6 detik).
    - `git diff fefade0..HEAD -- lib/services/ test/widget_test.dart`: **Kosong** (0 perubahan pada layer logika/API maupun test asli).

## 4. Matriks Verifikasi & Audit Akhir

### 4.1 Matriks Budget Glass Aktif per Layar

Setiap layar dibatasi maksimal 3 lapisan `BackdropFilter` aktif pada mode Light maupun Dark, dan otomatis turun menjadi **0** `BackdropFilter` saat *High Contrast* atau *Accessible Navigation (Reduce Transparency)* aktif:

| Layar | File | Komponen Glass Aktif | Total Aktif (Light/Dark) | High Contrast / Reduce Transparency | Permukaan Solid (`GlassQuality.fallback`) |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `LoginPage` | `lib/auth/login.dart` | Login `GlassCard` (`standard`) | **1** | **0** | — |
| `HomePage` | `lib/screens/home_page.dart` | `GlassAppBar`, `GlassFloatingNavBar`, Welcome Banner (`standard`) | **3** | **0** | 4 Kartu Menu Utama |
| `CekStatusPage` | `lib/cek_status/form.dart` | `GlassAppBar`, Search `GlassCard` (`standard`) | **2** | **0** | Kartu Hasil Pelacakan |
| `RequestFormPage` | `lib/req_permintaan/form.dart` | `GlassAppBar`, Header `GlassCard` (`standard`), Captcha & Aksi (`standard`) | **3** | **0** | Form Isian Utama, Kartu Lampiran |
| `KomplainFormPage` | `lib/req_komplain/form.dart` | `GlassAppBar` | **1** | **0** | Kartu Form Komplain 8-Field |
| `DashboardReqPage` | `lib/dashboard_req/index.dart` | `GlassAppBar`, Header Logo (`standard`), Filter Card (`standard`) | **3** | **0** | Banner Error Jaringan, Kartu `DataTable` |

### 4.2 Matriks Kontras WCAG AA ($\ge$ 4,5:1)

Seluruh pasangan foreground/background telah lolos verifikasi terotomatisasi pada `test/accessibility_performance_test.dart`:

| Token / Elemen UI | Foreground | Background Referensi | Rasio Kontras |
| :--- | :--- | :--- | :--- |
| `primaryBlue` (tombol & aksen Light) | `#FFFFFF` / `#0062CC` | `#0062CC` / `#FFFFFF` | **5,80:1** |
| `primaryButtonDark` (tombol isi Dark) | `#FFFFFF` | `#0066D6` | **5,56:1** |
| `primaryBlueDark` (teks/ikon/border Dark) | `#4DA3FF` | `#131A29` | **6,39:1** |
| `accentGreenAccessible` (`+ Buat Baru` / sukses) | `#FFFFFF` | `#047857` | **5,48:1** |
| `accentRed` (destruktif / validasi error) | `#FFFFFF` / `#DC2626` | `#DC2626` / `#FFFFFF` | **4,83:1** |
| `textPrimaryLight` / `textPrimaryDark` | `#0F172A` / `#F8FAFC` | `#FFFFFF` / `#131A29` | **Terverifikasi $\ge$ 4,5:1** |
| `textSecondaryLight` / `textMutedLight` | `#475569` / `#526071` | `#FFFFFF` | **7,58:1** / **6,35:1** |
| `textSecondaryDark` / `textMutedDark` | `#CBD5E1` / `#94A3B8` | `#131A29` | **12,1:1** / **6,4:1** |
| Badge Status `DashboardReqPage` | Selesai (`#15803D`), Diproses (`#0369A1`), Menunggu (`#92400E`), Ditolak (`#B91C1C`), Default (`#334155`) | `#DCFCE7`, `#E0F2FE`, `#FEF3C7`, `#FEE2E2`, `#F1F5F9` | **Terverifikasi $\ge$ 4,5:1** |

### 4.3 Audit Kepatuhan Aturan Mutlak (UI-Only)

- **Logika Bisnis, API & Test Asli (`lib/services/`, `test/widget_test.dart`)**: `0` baris diubah (`git diff fefade0..HEAD -- lib/services/ test/widget_test.dart` kosong).
- **Dependensi Eksisting**: Tidak ada package yang dihapus; hanya 3 package UI baru ditambahkan (`google_fonts`, `skeletonizer`, `animations`).
- **Teks UI, Validator, Callback & Key**: Dipertahankan identik (`8/8` test pada `test/widget_test.dart` dan `5/5` regresi pada `test/qa_regression_test.dart` lulus).
- **Kontrol Branch & Commit**: Dikerjakan pada branch `ui/liquid-glass` mulai dari base `fefade0` dengan **1 commit per fase** (Fase 1 hingga Fase 7).

### 4.4 Checklist Manual QA Perangkat Fisik (Android Low-End & iOS)

Karena pengujian widget headless tidak mengukur rasterisasi GPU perangkat nyata, lakukan verifikasi singkat berikut pada perangkat fisik sebelum rilis:

- [ ] **Android Low-End (60 fps & Thermal)**: Aktifkan *Flutter DevTools Performance Overlay* saat menggulir cepat `HomePage`, `RequestFormPage`, `KomplainFormPage`, dan `DashboardReqPage` untuk memastikan tidak ada frame jank > 16 ms pada area `BackdropFilter`.
- [ ] **Pergantian Tema Sistem (Light $\leftrightarrow$ Dark)**: Ubah mode tampilan OS saat aplikasi terbuka; pastikan aurora backdrop, highlight specular 1px, kontras teks form, dan `DataTable` dashboard bertransisi bersih tanpa artefak.
- [ ] **Aksesibilitas Sistem — Reduce Motion**: Aktifkan *Remove animations* (Android) / *Reduce Motion* (iOS); pastikan transisi halaman, staggered cards, dialog, dan indikator pill navbar tampil instan tanpa efek overshooting.
- [ ] **Aksesibilitas Sistem — Reduce Transparency / High Contrast**: Aktifkan *High contrast text* / *Reduce Transparency*; pastikan efek blur digantikan permukaan solid berborder tegas yang sangat mudah dibaca.
- [ ] **Skala Font Besar (1,3x–1,5x) pada Layar Sempit ($\le$ 360dp)**: Cek label captcha, radio Pelapor Internal/External, grid kategori komplain, dan filter tanggal dashboard tidak terpotong di perangkat 5 inci–6 inci.
