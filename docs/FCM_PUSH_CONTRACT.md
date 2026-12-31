# Kontrak Push Notification Realtime (FCM) — Laravel ↔ Flutter

Aplikasi mobile (`mobile-req`) sudah siap menerima **Push Notification realtime via Firebase Cloud Messaging (FCM)** menggunakan `firebase_messaging` + `flutter_local_notifications`.

---

## 1. Status Implementasi Flutter
- **Izin & Channel Android:** `POST_NOTIFICATIONS` dan default channel `rsab_helpdesk_high` (`Layanan IT RSAB`) sudah dikonfigurasi di `android/app/src/main/AndroidManifest.xml`.
- **Foreground, Background & Terminated:** Ditangani oleh `PushNotificationService` (`lib/features/notifications/data/push_notification_service.dart`).
- **Keamanan Perangkat Bersama:** Saat user logout, aplikasi otomatis unsubscribe dari semua topic & (jika flag aktif) mengirim request hapus token ke backend.
- **Topic Otomatis (langsung aktif saat Firebase siap):**
  - `user_{userId}` — notifikasi pribadi ke user tertentu (pelapor / teknisi).
  - `role_admin` — notifikasi ke seluruh akun Admin (bukan teknisi).
  - `role_teknisi` — notifikasi ke seluruh akun Teknisi IT.
  - `role_unit` — notifikasi broadcast ke akun Unit.

---

## 2. Endpoint Opsional untuk Token Perangkat (Backend Laravel)

Jika backend memilih menyimpan token per perangkat (lebih presisi daripada topic), sediakan 2 endpoint terautentikasi Sanctum berikut, lalu jalankan build Flutter dengan `--dart-define=ENABLE_FCM_TOKEN_SYNC=true`:

### `POST /api/v1/fcm-token`
```json
{
  "token": "fcm_device_token_string",
  "platform": "android"
}
```
Response `200 OK`: `{ "status": true, "data": null, "msg": "Token FCM tersimpan" }`

### `DELETE /api/v1/fcm-token`
```json
{
  "token": "fcm_device_token_string"
}
```
Response `200 OK`: `{ "status": true, "data": null, "msg": "Token FCM dihapus" }`

---

## 3. Format Payload FCM yang Dikirim Backend

Gunakan **Firebase Admin SDK (HTTP v1 API)** dengan `android.notification.channel_id = "rsab_helpdesk_high"`:

```json
{
  "message": {
    "topic": "user_42",
    "notification": {
      "title": "Tiket #A00000012 Selesai Dikerjakan",
      "body": "Silakan berikan rating & ulasan layanan teknisi."
    },
    "data": {
      "ticket_no": "A00000012",
      "jenis": "Komplain",
      "status_id": "4",
      "event": "menunggu_rating"
    },
    "android": {
      "priority": "HIGH",
      "notification": {
        "channel_id": "rsab_helpdesk_high"
      }
    }
  }
}
```

## 4. Rekomendasi Event Trigger di Laravel

| Kejadian | Target Topic / Token | Contoh Judul |
|---|---|---|
| Komplain baru dibuat | `role_admin` | `Komplain Baru #A00000012` |
| Permintaan baru dibuat | `role_admin` | `Permintaan Baru #R00000005` |
| Tiket ditugaskan ke teknisi | `user_{teknisi_id}` | `Penugasan Baru #A00000012` |
| Teknisi mulai proses / pending | `user_{pelapor_id}` | `Tiket #A00000012 Sedang Diproses` |
| Teknisi menandai selesai | `user_{pelapor_id}` | `Tiket #A00000012 Menunggu Rating` |
| Pelapor mengirim rating | `user_{teknisi_id}` & `role_admin` | `Rating Baru (5/5) #A00000012` |
| Status permintaan diperbarui | `user_{pelapor_id}` | `Status Permintaan #R00000005 Diperbarui` |
