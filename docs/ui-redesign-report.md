# Laporan Redesign UI: Liquid Glass (iOS 26 Style)

Dokumentasi pembaruan antarmuka sistem `req_rsab` ke bahasa desain modern **Liquid Glass**.

## 1. Kebijakan & Audit Dependensi Baru

| Package | Versi Terpasang | Lisensi | Alasan & Peran |
| :--- | :--- | :--- | :--- |
| `google_fonts` | `^6.3.3` | Apache 2.0 / OFL | Mengaktifkan tipografi modern (Plus Jakarta Sans) yang tajam, sangat terbaca di atas permukaan kaca, dan konsisten di Android & iOS. |
| `skeletonizer` | `^1.4.3` | MIT | Skeleton loading deklaratif yang mengadopsi struktur widget tree langsung tanpa mengubah alur logika bisnis atau model. |
| `animations` | `^2.2.0` | BSD-3-Clause | Transisi halaman modern (*SharedAxis*, *FadeThrough*) resmi dari tim Flutter. |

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
  - `lib/dashboard_req/index.dart`: Didesain ulang dengan hero logo RSAB dalam `GlassCard`, filter card komprehensif, `Skeletonizer` pada tabel komplain saat `_isLoadingTickets` aktif, and dialog detail tiket `showGlassDialog`.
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
