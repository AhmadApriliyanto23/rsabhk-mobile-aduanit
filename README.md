# req_rsab

A new Flutter project.

## Backend API

Aplikasi memakai endpoint `/api/v1` tanpa autentikasi. Jika Laravel berjalan
di komputer yang sama pada port `8000`, Android Emulator dapat mengaksesnya
melalui `http://10.0.2.2:8000/api/v1` (`10.0.2.2` adalah alamat host dari
Android Emulator, bukan alamat yang dipakai langsung di komputer).

Untuk memilih alamat lain, jalankan aplikasi dengan `API_BASE_URL`. Contoh
untuk Android fisik, gunakan alamat IPv4 komputer/server backend yang berada di
jaringan yang sama:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
```

Ganti `192.168.1.20` dengan alamat komputer yang menjalankan Laravel. Pastikan
backend menerima koneksi dari jaringan (bukan hanya `127.0.0.1`) dan firewall
mengizinkan port `8000`. Untuk Flutter Web atau desktop di komputer yang sama,
gunakan `http://127.0.0.1:8000/api/v1`; Flutter Web juga memerlukan konfigurasi
CORS yang mengizinkan origin aplikasi. Untuk production, gunakan URL HTTPS.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
