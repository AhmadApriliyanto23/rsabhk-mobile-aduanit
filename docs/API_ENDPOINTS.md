# Dokumentasi REST API — Helpdesk IT RSAB Harapan Kita (`api/v1`)

Dokumen ini merangkum seluruh endpoint API yang terdaftar pada backend Laravel (`routes/api.php`) dan digunakan oleh aplikasi mobile Flutter (`c:\mobile-req`).

---

## 1. Konvensi Umum

- **Base URL**: `{APP_URL}/api/v1` (contoh lokal emulator Android: `http://10.0.2.2:8000/api/v1`)
- **Autentikasi**: Bearer Token pada header HTTP:
  ```http
  Authorization: Bearer <token>
  Accept: application/json
  ```
- **Format Respons Standar**:
  ```json
  {
    "success": true,
    "message": "Keterangan singkat",
    "data": {},
    "meta": null
  }
  ```
- **Level Akses / Middleware**:
  | Middleware | Siapa yang Diizinkan |
  | :--- | :--- |
  | Publik | Tanpa token (`ping`, `login`, `register`, `logout`) |
  | `mobile.auth` | Semua user terautentikasi (Pelapor, Teknisi, Admin) |
  | `mobile.teknisi` | Khusus akun Teknisi IT (`is_teknisi = 1`) |
  | `mobile.staff` | Admin IT (`role_id > 0`) atau Teknisi IT (`is_teknisi = 1`) |
  | `mobile.admin` | Khusus Admin IT (`role_id > 0`), rate limit `60 req/menit` |
  | `webview.only` | Endpoint legacy khusus WebView internal (bukan Flutter `v1`) |

---

## 2. Publik, Autentikasi & Profil

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/ping` | Publik | — | Health check koneksi server API | `ApiService.ping` |
| `POST` | `/api/v1/login` | Publik (`10/min`) | `username`, `password` | Login user, mengembalikan Bearer token, role, profil, & `firebase_custom_token` | `AuthRepository.login` |
| `POST` | `/api/v1/register` | Publik (`10/min`) | `name`, `username`, `email`, `password`, `jenis_pelapor`, `unit_kerja`, `ruangan`, `no_telepon`, `extension?` | Registrasi akun pelapor/unit baru (`role_id=0, is_teknisi=0`) | `AuthRepository.register` |
| `POST` | `/api/v1/logout` | Publik | — | Mencabut sesi Bearer token aktif | `AuthRepository.logout` |
| `GET` | `/api/v1/me` | `mobile.auth` | — | Data user aktif beserta profil & status role | `AuthController@me` |
| `POST` | `/api/v1/auth/firebase-token` | `mobile.auth` (`30/min`) | `{}` | Mengambil ulang Firebase Custom Token (RS256 JWT) untuk sesi aktif | `AuthRepository.fetchFirebaseCustomToken` |
| `GET` | `/api/v1/profile` | `mobile.auth` | — | Mengambil data identitas/profil user (`profile_completed`, unit, ruangan, telepon) | `AuthRepository.getProfile` |
| `PUT` | `/api/v1/profile` | `mobile.auth` | `name`, `jenis_pelapor`, `unit_kerja`, `ruangan`, `no_telepon`, `extension?` | Menyimpan/memperbarui profil user untuk auto-fill form tiket | `AuthRepository.updateProfile` |

---

## 3. Data Referensi, Dashboard, Pengumuman & Lampiran

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/options` | `mobile.auth` | — | Opsi form: daftar unit kerja, ruangan, tipe permintaan/komplain, status, & teknisi aktif (cache 30 menit) | `TicketRepository.getOptions` |
| `GET` | `/api/v1/dashboard` | `mobile.auth` | Query: `tanggal_awal?`, `tanggal_akhir?` | Ringkasan jumlah tiket + 10 Permintaan & 10 Komplain terbaru | `TicketRepository.getDashboard` |
| `GET` | `/api/v1/announcements/active` | `mobile.auth` | — | Daftar maksimal 5 pengumuman aktif (urut prioritas `critical` → `warning` → `info`) | `TicketRepository.getActiveAnnouncements` |
| `GET` | `/api/v1/aplikasi` | `mobile.auth` | Query: `search?` | Katalog Aplikasi SIMRS & tautan dokumen juknis | `TicketRepository.getPublicAplikasi` |
| `GET` | `/api/v1/files/download` | `mobile.auth` | Query: `path` | Mengunduh file lampiran tiket secara aman | Link dari `file_dukung_urls` / `file_urls` |

---

## 4. QR Petugas On-Duty & QR Stiker Ruangan

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/qr/on-duty` | `mobile.auth` | — | Info petugas IT yang sedang on-duty & payload QR petugas | `QrRepository.getQrOnDuty` |
| `POST` | `/api/v1/qr/verify` | `mobile.auth` (`30/min`) | `qr_payload` | Verifikasi QR petugas on-duty sebelum mengirim komplain | `QrRepository.verifyDutyQr` |
| `GET` | `/api/v1/qr/ruangan` | `mobile.auth` | Query: `unit?`, `ruangan?` | Daftar stiker QR ruangan statis RSAB | `QrRepository.getQrRooms` |
| `POST` | `/api/v1/qr/ruangan/scan` | `mobile.auth` (`30/min`) | `qr_payload` | Memindai QR stiker ruangan; server menentukan ruangan & petugas on-duty otomatis | `QrRepository.scanRoomQr` |
| `POST` | `/api/v1/admin/on-duty` | `mobile.staff` | `is_on_duty` (bool), `user_id?` | Mengaktifkan / menonaktifkan status on-duty teknisi | `QrRepository.toggleOnDuty` |

---

## 5. Tiket Permintaan IT

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/permintaan` | `mobile.auth` (`30/min`) | JSON atau Multipart: `unit_kerja`, `unit_kerja_lainnya?`, `permintaan`, `pic`, `email`, `no_telpon`, `keterangan`, `file_upload[]?` (maks 10 file, 5 MB/file) | Membuat tiket Permintaan IT baru & mengirim email notifikasi | `TicketRepository.submitPermintaan` / `submitPermintaanWithFiles` |
| `GET` | `/api/v1/permintaan/status/{ticketNo}` | `mobile.auth` | Path: `ticketNo` | Detail & riwayat status satu tiket Permintaan IT (dibatasi pemilik atau staf IT) | `TicketRepository.getPermintaanStatus` |

---

## 6. Tiket Komplain IT & Alur Pelapor

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/komplain` | `mobile.auth` | Query: `page?`, `per_page?`, `tab?` (`open\|ditugaskan\|proses\|histori\|semua`), `status_id?`, `kategori?`, `unit_kerja?`, `search?`, `tanggal_awal?`, `tanggal_akhir?` | Daftar tiket komplain berpaginasi (digunakan pada Panel Admin/Teknisi & Monitoring) | `TicketRepository.getKomplainList` |
| `POST` | `/api/v1/komplain` | `mobile.auth` (`30/min`) | `jenis_pelapor` (`internal\|external`), `unit_kerja_internal` / `lokasi_external`, `pic_internal` / `pic_eksternal`, `permintaan` (kategori), `no_telepon`, `extension?`, `ruangan?`, `qr_payload?`, `kerusakan`, `keterangan` | Membuat tiket Komplain IT baru (mendukung auto-assign via QR ruangan/petugas) | `TicketRepository.submitKomplainInternal` / `submitKomplainEksternal` |
| `GET` | `/api/v1/komplain/status/{ticketNo}` | `mobile.auth` | Path: `ticketNo` | Detail lengkap komplain, daftar `assign_records` per teknisi, & riwayat tindak lanjut | `TicketRepository.getKomplainStatus` |
| `GET` | `/api/v1/komplain/{ticketNo}/catatan-txt` | `mobile.auth` | Path: `ticketNo`, Query: `format=json` | Mengambil catatan kendala pending dalam format teks `.txt` | `TicketRepository.getPendingNoteTxt` |
| `GET` | `/api/v1/my/tickets` | `mobile.auth` | Query: `status_id?`, `page?`, `per_page?` | Daftar tiket Komplain & Permintaan milik pelapor login + ringkasan `needs_rating` & `in_progress` | `TicketRepository.getMyTickets` |
| `POST` | `/api/v1/komplain/{ticketNo}/ulasan` | `mobile.auth` (`30/min`) | `rating` (`1..5`), `ulasan_kategori?`, `ulasan_kategoris[]?`, `ulasan?` | Mengirim rating & ulasan pelapor (khusus pemilik saat status `4=Selesai`; rating disalin hanya ke teknisi dengan `is_end=1`) | `TicketRepository.submitUlasan` |
| `POST` | `/api/v1/komplain/{ticketNo}/selesai-user` | `mobile.auth` (`30/min`) | `validasi_nohp` (4 digit terakhir), `keterangan_selesai` | Pelapor menyelesaikan sendiri komplain berstatus `1=Dibuat` → `7=Selesai By User` | `TicketRepository.userCompleteKomplain` |
| `POST` | `/api/v1/komplain/{ticketNo}/buka-ulang` | `mobile.auth` (`30/min`) | `alasan` (min 5 karakter) | Pelapor membuka ulang tiket `4=Selesai` yang belum diulas → kembali `2=Proses` | `TicketRepository.reopenKomplain` |

---

## 7. Pusat Notifikasi Mandiri

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/notifications` | `mobile.auth` | Query: `page?`, `unread_only?` (`1`) | Daftar notifikasi user + `unread_count` | `NotificationRepository.getNotifications` |
| `GET` | `/api/v1/notifications/unread-count` | `mobile.auth` | — | Jumlah notifikasi belum dibaca (untuk badge lonceng) | `NotificationRepository.getUnreadCount` |
| `POST` | `/api/v1/notifications/{id}/read` | `mobile.auth` | Path: `id` | Menandai 1 notifikasi sebagai telah dibaca | `NotificationRepository.markRead` |
| `POST` | `/api/v1/notifications/read-all` | `mobile.auth` | `{}` | Menandai seluruh notifikasi user sebagai telah dibaca | `NotificationRepository.markAllRead` |

---

## 8. Antrean & Aksi Teknisi IT

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/teknisi/antrean` | `mobile.teknisi` | Query: `limit?` (default 50, maks 100) | Antrean teknisi terkelompok: `assigned`, `available`, `mine` (termasuk `status=4` dengan `is_end=0`), `team_active`, & `summary` | `TechnicianRepository.getQueue` |
| `GET` | `/api/v1/teknisi/riwayat` | `mobile.teknisi` | Query: `per_page?`, `page?` | Riwayat tiket yang pernah dikerjakan teknisi login + `my_rating`, `is_rating_eligible`, & rata-rata rating | `TechnicianRepository.getHistory` |
| `POST` | `/api/v1/komplain/{ticketNo}/klaim` | `mobile.teknisi` (`30/min`) | `{}` | Teknisi mengambil tiket baru (`1=Dibuat`) langsung ke `2=Proses` | `TechnicianRepository.claimKomplain` |
| `POST` | `/api/v1/komplain/{ticketNo}/join` | `mobile.teknisi` (`30/min`) | `{}` | Teknisi bergabung ke tim penanganan tiket yang sedang berjalan (`8/2/3`) | `TechnicianRepository.joinKomplain` |
| `POST` | `/api/v1/komplain/{ticketNo}/lanjutkan` | `mobile.teknisi` (`30/min`) | `catatan?` | Melanjutkan kembali tiket berstatus `3=Pending` → `2=Proses` | `TechnicianRepository.resumeKomplain` |
| `POST` | `/api/v1/komplain/{ticketNo}/mulai-proses` | `mobile.staff` (`30/min`) | `assign_id?`, `catatan?` | Memulai pengerjaan tiket `8=Ditugaskan` → `2=Proses` (mengisi `assign_komplains.proses_at` untuk KPI < 15 menit) | `TechnicianRepository.startProcessKomplain` |
| `POST` | `/api/v1/komplain/{ticketNo}/batal` | `mobile.staff` (`30/min`) | `alasan` | Membatalkan tiket komplain (`5=Batal`) | `TechnicianRepository.cancelKomplain` |

---

## 9. Tindak Lanjut Staf (Admin & Teknisi)

| Method | Endpoint | Akses | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/admin/komplain/{ticketNo}/tindak-lanjut` | `mobile.staff` | `status_id`, `teknisi_ids[]?`, `catatan?` | Penugasan multi-teknisi (`8=Ditugaskan`) & pembaruan status komplain/permintaan | `AdminRepository.submitTindakLanjut` |
| `POST` | `/api/v1/admin/komplain/{ticketNo}/complete` | `mobile.staff` | `catatan?` | Teknisi ter-assign menandai bagiannya `Selesai` (`is_end=1`, `selesai_at=now`); mendukung teknisi ke-2+ menutup bagiannya setelah tiket berstatus `4` | `TechnicianRepository.completeKomplain` |
| `POST` | `/api/v1/admin/komplain/{ticketNo}/pending-note` | `mobile.staff` | `catatan` (wajib, min 5 karakter) | Mengubah status ke `3=Pending` & menulis file catatan kendala `.txt` | `TechnicianRepository.submitPendingNote` |

---

## 10. Khusus Admin IT (`mobile.admin`, `60 req/menit`)

### 10.1 Manajemen Tiket, Dashboard, Laporan & Tools
| Method | Endpoint | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/api/v1/admin/permintaan/{ticketNo}/status` | JSON/Multipart: `status` / `status_id`, `tanggal_estimasi?`, `keterangan?`, `send_email?`, `file_upload[]?` | Update status Permintaan IT (`Proses`/`Selesai`/`Batal`), upload hasil, & kirim email | `AdminRepository.updatePermintaanStatus` |
| `POST` | `/api/v1/admin/permintaan/{ticketNo}/send-email` | `{}` | Kirim ulang email notifikasi status terakhir Permintaan IT | `AdminRepository.resendPermintaanEmail` |
| `POST` | `/api/v1/admin/komplain/import` | Multipart: `file` (`.xlsx/.xls/.csv`, maks 15 MB) | Import data komplain massal dari Excel/CSV | `AdminRepository.importKomplainExcel` |
| `PUT` | `/api/v1/admin/komplain/{ticketNo}` | `unit_kerja?`, `pic?`, `no_telepon?`, `extension?`, `permintaan?`, `kerusakan?`, `keterangan?`, `status_id?`, `teknisi_ids[]?`, `alasan_edit?` | Edit penuh data laporan komplain dengan audit log otomatis | `AdminRepository.updateKomplain` |
| `GET` | `/api/v1/admin/dashboard-komplain` | Query: `bulan` (`YYYY-MM`), Header: `If-None-Match` (ETag) | Statistik komplain bulanan, KPI performa & ranking teknisi, daftar teknisi & status | `AdminRepository.getDashboardKomplain` |
| `GET` | `/api/v1/admin/laporan-rating` | Query: `bulan` (`YYYY-MM`) | Ringkasan rating bulanan, distribusi bintang 1–5, kategori ulasan, & rata-rata per teknisi | `AdminRepository.getRatingReport` |
| `GET` | `/api/v1/admin/reports/export` | Query: `bulan` (`YYYY-MM`), `kategori?` | Export rekap laporan bulanan format CSV | `AdminRepository.exportMonthlyReport` |
| `GET` | `/api/v1/admin/sla-alerts` | Query: `threshold_minutes` (default `240`) | Daftar tiket aktif yang mendekati batas SLA 24 jam | `AdminRepository.getSlaAlerts` |
| `GET` | `/api/v1/admin/teknisi-shift` | — | Daftar status shift / on-duty seluruh teknisi | `AdminRepository.getTeknisiShift` |
| `GET` | `/api/v1/admin/tools/unclosed-assignments` | Query: `search?` | Daftar penugasan teknisi yang belum ditutup (`is_end = 0`) | `AdminRepository.getUnclosedAssignments` |
| `POST` | `/api/v1/admin/tools/finish-backdate` | `komplain_id`, `assign_id` | Tools admin menutup penugasan backdate (`is_end = 1`) | `AdminRepository.finishBackdateAssignment` |

### 10.2 Monitoring Smart & Serenic
| Method | Endpoint | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/admin/monitoring-smart` | — | Monitoring query/koneksi database Smart | `AdminMonitoringRepository.getMonitoringSmart` |
| `POST` | `/api/v1/admin/monitoring-smart/cancel` | `mode` (`15/min`) | Membatalkan query Smart yang berjalan lama | `AdminMonitoringRepository.cancelMonitoringSmartQuery` |
| `GET` | `/api/v1/admin/serenic/unsent-encounters` | Query: `start_date?`, `end_date?`, `search?` | Daftar encounter Serenic yang belum terkirim | `AdminMonitoringRepository.getSerenicUnsentEncounters` |
| `GET` | `/api/v1/admin/serenic/detail` | Query: `service`, `date`, `search?`, `page?` | Detail status pengiriman per layanan Serenic | `AdminMonitoringRepository.getSerenicDetail` |
| `POST` | `/api/v1/admin/serenic/post-encounter` | `noregistrasi[]` | Kirim encounter baru ke Serenic | `AdminMonitoringRepository.postSerenicEncounter` |
| `POST` | `/api/v1/admin/serenic/update-encounter` | `noregistrasi[]` | Update encounter ke Serenic | `AdminMonitoringRepository.updateSerenicEncounter` |
| `POST` | `/api/v1/admin/serenic/send/{action}` | Path: `action` (`prerequisites\|new-ecounter\|completed-ecounter`) | Trigger pengiriman batch Serenic | `AdminMonitoringRepository.sendSerenicAction` |

### 10.3 Master User, Master Aplikasi, Pengumuman & Audit Log
| Method | Endpoint | Parameter / Body Utama | Keterangan | Pemanggil Flutter |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/admin/users` | Query: `search?`, `role?`, `active?` | Daftar user untuk Master User | `AdminMonitoringRepository.getUsers` |
| `PATCH` | `/api/v1/admin/users/{id}/toggle-active` | Path: `id` | Aktifkan / nonaktifkan akun user (otomatis cabut token bila dinonaktifkan) | `AdminMonitoringRepository.toggleUserActive` |
| `POST` | `/api/v1/admin/users/{id}/reset-password` | Path: `id`, Body: `new_password` (`15/min`) | Reset password user & cabut token lama | `AdminRepository.resetUserPassword` |
| `GET` | `/api/v1/admin/aplikasi` | — | Daftar Master Aplikasi SIMRS | `AdminMonitoringRepository.getAplikasi` |
| `POST` | `/api/v1/admin/aplikasi` | JSON/Multipart: `nama_aplikasi`, `url`, `keterangan?`, `gambar?`, `file_juknis?` | Tambah Aplikasi SIMRS baru | `AdminMonitoringRepository.createAplikasi` |
| `PUT` / `POST` | `/api/v1/admin/aplikasi/{id}` | Path: `id`, Body/Multipart sama seperti create | Perbarui Aplikasi SIMRS (`POST` dipakai saat upload multipart) | `AdminMonitoringRepository.updateAplikasi` |
| `DELETE` | `/api/v1/admin/aplikasi/{id}` | Path: `id` | Hapus Aplikasi SIMRS | `AdminMonitoringRepository.deleteAplikasi` |
| `GET` | `/api/v1/admin/announcements` | — | Daftar semua pengumuman (aktif & nonaktif) | `AdminRepository.getAnnouncements` |
| `POST` | `/api/v1/admin/announcements` | `title`, `message`, `severity`, `duration_hours?` | Buat pengumuman baru | `AdminRepository.createAnnouncement` |
| `PATCH` | `/api/v1/admin/announcements/{id}/toggle` | Path: `id` | Aktifkan / nonaktifkan pengumuman | `AdminRepository.toggleAnnouncement` |
| `DELETE` | `/api/v1/admin/announcements/{id}` | Path: `id` | Hapus pengumuman | `AdminRepository.deleteAnnouncement` |
| `GET` | `/api/v1/admin/audit-logs` | Query: `limit?` (default `50`) | Riwayat log audit aksi admin | `AdminRepository.getAuditLogs` |

---

## 11. Endpoint WebView Legacy (`webview.only`)

Digunakan oleh integrasi WebView internal (bukan aplikasi Flutter `v1`):

| Method | Endpoint | Keterangan |
| :--- | :--- | :--- |
| `POST` | `/api/get_list_komplain` | Daftar komplain untuk WebView |
| `POST` | `/api/get_rekap_komplain` | Rekap komplain untuk WebView |
| `GET` | `/api/status` | Daftar status komplain |
| `GET` | `/api/teknisi` | Daftar teknisi (`is_teknisi = 1`) |
| `GET` | `/api/ruangan` | Daftar ruangan dari `public/assets/json/ruangan.json` |

---

## 12. Referensi Kode Status

### Status Komplain (`permintaan_komplains.status_id`)
| ID | Nama Status | Keterangan |
| :---: | :--- | :--- |
| `1` | Dibuat | Tiket baru masuk, belum ditugaskan |
| `8` | Ditugaskan | Teknisi sudah dipilih, menunggu klik **Mulai Proses** (`proses_at`) |
| `2` | Proses | Sedang dikerjakan teknisi |
| `3` | Pending | Ditunda dengan catatan kendala (timer 24 jam dijeda) |
| `4` | Selesai | Diselesaikan teknisi (`ulasan_at == null` tampil *Menunggu Rating*; bagi teknisi ke-2+ dengan `is_end == 0` tampil *Belum ditutup*) |
| `5` | Batal | Dibatalkan oleh staf IT |
| `6` | Hangus/Expired | Melewati batas sesi 24 jam |
| `7` | Selesai By User | Diselesaikan sendiri oleh pelapor (verifikasi 4 digit No. HP) |

### Status Permintaan IT (`permintaans.status_id`)
| ID | Nama Status |
| :---: | :--- |
| `1` | Dibuat |
| `2` | Proses |
| `3` | Selesai |
| `4` | Ditolak |
| `5` | Batal |
| `6` | Hangus/Expired |
