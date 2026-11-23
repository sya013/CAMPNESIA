# Campnesia Frontend

Campnesia merupakan aplikasi rental peralatan camping berbasis Flutter. Frontend terintegrasi dengan backend Laravel melalui REST API untuk mendukung fitur katalog produk, autentikasi, pengajuan pesanan, riwayat pesanan, dan profil pengguna.

## Teknologi

- Flutter
- Dart
- REST API
- Laravel Backend
- MySQL

## Persyaratan

- Flutter SDK
- Dart SDK (termasuk dalam Flutter)
- Android Studio atau Visual Studio Code
- Chrome untuk menjalankan aplikasi web
- Backend Laravel Campnesia

## Struktur Direktori

- `lib/` — source code utama aplikasi.
- `assets/` — gambar, ikon, dan aset aplikasi.
- `test/` — pengujian aplikasi.
- `android/` — konfigurasi platform Android.
- `web/` — konfigurasi platform web.
- `docs/` — dokumentasi frontend dan integrasi.

## Instalasi

Jalankan perintah berikut dari direktori `frontend`.

### 1. Instal dependency

```bash
flutter pub get
```

### 2. Pastikan Flutter siap

```bash
flutter doctor
```

## Integrasi Backend

Frontend menggunakan backend Laravel melalui REST API dengan prefix:

```text
/api/v1/
```

Pastikan MySQL dan server backend Laravel telah berjalan sebelum membuka aplikasi.

## Menjalankan Aplikasi

### Chrome

```bash
flutter run -d chrome --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8000/api/v1/
```

### Android Emulator

Gunakan alamat host emulator untuk mengakses backend yang berjalan di komputer:

```bash
flutter run --dart-define=CAMPNESIA_API_BASE_URL=http://10.0.2.2:8000/api/v1/
```

### Perangkat Android

Untuk perangkat fisik, gunakan alamat IP LAN komputer yang menjalankan backend. Pastikan perangkat dan komputer terhubung ke jaringan yang sama serta backend dapat diakses melalui jaringan tersebut.

## Dokumentasi

- [Panduan integrasi Laravel](docs/laravel-integration.md)

## Pengembangan

Untuk memeriksa konfigurasi Flutter dan perangkat yang tersedia:

```bash
flutter devices
flutter doctor
```

Untuk menjalankan pengujian:

```bash
flutter test
```
