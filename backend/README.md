# Campnesia Backend

Backend Campnesia merupakan layanan backend untuk aplikasi rental peralatan camping. Backend dibangun menggunakan Laravel dan menyediakan REST API untuk aplikasi Flutter serta panel administrasi untuk pengelolaan operasional.

## Teknologi

- PHP 8.3+
- Laravel 13
- Filament
- Laravel Sanctum
- MySQL 8
- Composer
- Node.js dan npm
- Vite dan Tailwind CSS

## Struktur Direktori

- `app/` — controller, model, service, policy, dan logika aplikasi.
- `routes/` — definisi route web dan API.
- `database/` — migration, factory, dan seeder.
- `resources/` — asset CSS, JavaScript, dan view.
- `tests/` — automated tests.
- `docs/` — dokumentasi teknis backend.

## Persyaratan Sistem

Pastikan perangkat telah memiliki:

- PHP dan ekstensi yang diperlukan Laravel.
- Composer.
- MySQL 8.
- Node.js dan npm.

## Instalasi dan Konfigurasi

Jalankan perintah berikut dari direktori `backend`.

### 1. Instal dependency PHP

```bash
composer install
```

### 2. Konfigurasi environment

Salin file konfigurasi contoh:

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

Linux/macOS:

```bash
cp .env.example .env
```

### 3. Konfigurasi database

Buat database khusus untuk lingkungan pengembangan atau instalasi baru. Jangan menggunakan database yang sudah berisi data penting.

Sesuaikan konfigurasi database pada file `.env`:

```dotenv
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=campnesia_integration
DB_USERNAME=root
DB_PASSWORD=
```

Sesuaikan nama database, username, dan password dengan konfigurasi MySQL lokal.

### 4. Generate application key

```bash
php artisan key:generate
```

### 5. Migration database

Untuk instalasi baru dengan database yang telah dipastikan kosong dan benar:

```bash
php artisan migrate
```

Pastikan koneksi database pada `.env` sudah diperiksa sebelum menjalankan migration.

### 6. Instal dan build asset

```bash
npm install
npm run build
```

### 7. Jalankan server Laravel

```bash
php artisan serve
```

Secara default, server Laravel berjalan di:

```text
http://127.0.0.1:8000
```

## API dan Panel Administrasi

- API menggunakan prefix `/api/v1`.
- Panel administrasi tersedia melalui `/admin`.
- Endpoint API digunakan untuk komunikasi dengan aplikasi Flutter.

## Pengujian

Jalankan automated tests menggunakan:

```bash
php artisan test
```

Pastikan konfigurasi database testing terisolasi dan tidak menggunakan database lokal yang berisi data penting.

## Dokumentasi

- [Dokumentasi teknis backend](docs/CAMPNESIA.md)
- [Dokumentasi workspace](../docs/README.md)
- [Panduan instalasi workspace](../docs/installation.md)

## Keamanan

- Jangan mengunggah `.env` ke repository.
- Jangan menyimpan kredensial, token, atau API key di source code.
- Gunakan `.env.example` sebagai template konfigurasi tanpa secret.
- Pastikan database development dan testing terpisah dari database yang berisi data penting.
- Periksa konfigurasi environment sebelum menjalankan migration, seeder, atau automated tests.

Konfigurasi lokal yang berhasil berjalan tidak otomatis menjamin kesiapan produksi. Deployment membutuhkan konfigurasi server, HTTPS, pengelolaan secret, keamanan database, dan konfigurasi layanan eksternal secara terpisah.
