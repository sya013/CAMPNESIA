# Panduan menjalankan workspace lokal

Diperbarui 23 November 2026. Struktur dan konfigurasi di bawah **terverifikasi statis** dari source; seluruh perintah startup merupakan instruksi untuk pelaksanaan berikutnya dan **Belum diverifikasi** pada kandidat melalui pekerjaan dokumentasi ini. Tidak ada server, Flutter, Composer, instalasi, migrasi, seeding, atau test dijalankan.

Mulai dengan [persiapan instalasi](installation.md). Panduan ini tidak menggantikan provisioning database/environment dan tidak menganggap laporan sumber lama sebagai bukti runtime sekarang.

## Direktori dan koneksi

| Komponen | Working directory / target |
| --- | --- |
| Root workspace | `C:\hehe\campnesia\integration-workspace` |
| Laravel | `backend/`; target HTTP lokal `http://127.0.0.1:8000` |
| Flutter | `frontend/` |
| MySQL | Target TCP laptop `127.0.0.1:3306`; database demo `campnesia_integration` masih nama rencana, bukan schema yang dikonfirmasi tersedia. |
| Flutter Chrome | API `http://127.0.0.1:8000/api/v1/` |
| Flutter Android Emulator | API `http://10.0.2.2:8000/api/v1/`; `10.0.2.2` adalah alamat host untuk emulator, bukan alamat database Laravel. |

[api_config.dart](../frontend/lib/config/api_config.dart) membaca `CAMPNESIA_API_BASE_URL` sebagai compile-time define dan menormalisasi prefix. Tanpa define, source memakai host halaman pada web, `10.0.2.2` pada Android, atau `127.0.0.1` pada platform lain, dengan port 8000 dan path `/api/v1/`. URL tidak boleh mengandung kredensial, query, atau fragment. Mengubah define memerlukan peluncuran/build ulang, bukan sekadar hot reload.

## Urutan menjalankan lokal

Semua langkah berikut **Belum diverifikasi** sebagai eksekusi kandidat. Jalankan hanya setelah prasyarat pada [installation.md](installation.md) benar-benar diselesaikan.

### 1. Siapkan MySQL dan konfigurasi backend

Nyalakan instance MySQL yang telah ditentukan operator. Konfirmasikan host/port, schema kandidat, grants, dan koneksi efektif secara privat. Jangan memilih database sumber lama atau database testing sebagai database demo. Tidak ada perintah pembuatan database, migrasi, seeder, atau pembuatan admin sebagai bagian startup rutin ini.

Pastikan dependency Laravel, environment/`APP_KEY`, schema/data, driver session/cache/queue, izin direktori runtime, dan aset yang dibutuhkan sudah siap. Saat audit path, `.env` kandidat dan `vendor/autoload.php` belum tersedia; jangan melanjutkan seolah Laravel telah siap.

### 2. Jalankan Laravel dari terminal backend

Buka terminal PowerShell tersendiri:

```powershell
Set-Location C:\hehe\campnesia\integration-workspace\backend
```

Setelah executable PHP dan prasyarat dikonfirmasi, instruksi server lokalnya:

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Perintah `artisan serve` sudah dipakai pada dokumentasi backend sumber; host/port di atas mengikuti [target audit launcher 4B.1](environment-launcher-audit-stage-4b-1.md). Keberhasilan binding, routing, dan bootstrap kandidat **Belum diverifikasi**. Jangan memakai `composer setup` atau `composer dev` sebagai pengganti server HTTP tunggal tanpa meninjau script-nya.

Endpoint yang didukung source:

- `http://127.0.0.1:8000/up` — health route dari [bootstrap/app.php](../backend/bootstrap/app.php); bukan bukti seluruh koneksi database/fitur siap.
- `http://127.0.0.1:8000/api/v1/products` — katalog dari [routes/api.php](../backend/routes/api.php), memerlukan kesiapan database untuk respons yang benar.
- `http://127.0.0.1:8000/admin` — panel dari [AdminPanelProvider](../backend/app/Providers/Filament/AdminPanelProvider.php); membutuhkan sesi, akun, dan aset yang sesuai.

Tidak ada respons HTTP atau login panel yang diuji pada pembaruan ini. Biarkan terminal server tetap terbuka; penghentian server menggunakan Ctrl+C pada terminal tersebut.

### 3. Siapkan aset backend bila diperlukan

Kebutuhan aset panel serta pilihan build/Vite masih **Belum diverifikasi**. [package.json](../backend/package.json) menyediakan `npm run build` dan `npm run dev`; [vite.config.js](../backend/vite.config.js) menentukan entry CSS/JS. Setelah dependency JavaScript dan strategi lock disiapkan terpisah, pilih build atau dev server sesuai kebutuhan yang sudah ditinjau. Jangan mengarang port Vite tetap atau menyamakan dev server aset dengan Laravel port 8000.

### 4. Jalankan Flutter dari terminal frontend

Buka terminal lain:

```powershell
Set-Location C:\hehe\campnesia\integration-workspace\frontend
```

Untuk Chrome, setelah dependency/cache dinyatakan siap:

```powershell
flutter run -d chrome --no-pub --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8000/api/v1/
```

Untuk Android Emulator yang sudah hidup dan terdeteksi, ganti `ID_EMULATOR` dengan ID perangkat yang benar, bukan nama contoh yang diasumsikan tersedia:

```powershell
flutter run -d ID_EMULATOR --no-pub --dart-define=CAMPNESIA_API_BASE_URL=http://10.0.2.2:8000/api/v1/
```

Kedua instruksi **Belum diverifikasi** pada kandidat. `--no-pub` menghindari resolusi dependency otomatis saat startup; flag tersebut bukan pengganti dependency yang belum siap dan tidak menjamin semua kebutuhan build/cache sudah tersedia. Tidak menetapkan port aplikasi Flutter Web; port 8000 pada define adalah port API Laravel.

Setelah aplikasi terbuka, konfirmasi katalog dan sesi terhadap backend yang benar. [Session Fix 1–4](api-integration.md) menyediakan expiry/cleanup serta retry restore setelah gangguan layanan; kegagalan restore jaringan tidak membenarkan penghapusan token atau retry otomatis checkout/upload.

## Android, Chrome, dan HP fisik

[Manifest utama](../frontend/android/app/src/main/AndroidManifest.xml) mempunyai izin Internet. [Manifest debug](../frontend/android/app/src/debug/AndroidManifest.xml) memakai [auth_network_security.xml](../frontend/android/app/src/debug/res/xml/auth_network_security.xml), yang mengizinkan HTTP hanya untuk host tertentu termasuk loopback dan `10.0.2.2`; konfigurasi dasarnya melarang cleartext. Jangan mengubahnya menjadi izin HTTP global sebagai langkah troubleshooting. Kebijakan debug bukan jaminan koneksi build release.

Untuk Chrome, origin UI dapat berbeda dari API. [BrowserClient](../frontend/lib/auth/api/auth_http_client_web.dart) default memakai `withCredentials = false`; token web default berada di memori. Keberhasilan opsi cookie pada unit test bukan bukti konfigurasi cookie/CORS/CSRF browser nyata siap. CORS efektif serta reload sesi pada browser nyata **Belum diverifikasi** di sini.

HP fisik bukan target yang sudah dikonfigurasi oleh panduan ini. IP LAN sekarang, binding Laravel untuk LAN, firewall, dan kecocokan allowlist Android **Belum diverifikasi**. IP dari dokumen mesin sumber tidak boleh langsung dianggap IP laptop sekarang. Jangan memperluas binding jaringan atau mengubah firewall/allowlist otomatis.

## Troubleshooting berbasis bukti source

| Gejala | Pemeriksaan/tindak lanjut yang didukung source |
| --- | --- |
| Laravel gagal memuat `vendor/autoload.php` | File tersebut tidak tersedia pada pemeriksaan path. Selesaikan instalasi Composer dan review hook sesuai panduan instalasi; bukan masalah yang diselesaikan dengan migrasi. |
| Error key atau koneksi database | Periksa environment efektif secara privat, termasuk override `DB_URL`, driver MySQL, dan schema yang disepakati. Default driver source adalah SQLite. Jangan menampilkan key/password atau mengganti `APP_KEY` environment lama. |
| Error tabel session/cache/jobs | Default driver source menggunakan database. Cocokkan driver yang dipilih dengan tabel hasil persiapan schema; jangan menjalankan migration/seeder tanpa memastikan target. |
| Katalog tidak tersambung di emulator | Periksa URL `10.0.2.2:8000/api/v1/`, backend yang berjalan, perangkat, dan allowlist HTTP debug. URL laptop `127.0.0.1` di dalam emulator bukan alamat host laptop. |
| Error browser/CORS atau 401 | Bedakan jaringan/origin dengan sesi invalid; gunakan kategori error pada [kontrak sesi](api-integration.md). Token yang dipertahankan saat offline tidak berarti akun sudah terverifikasi. Jangan beralih ke cookie tanpa verifikasi backend. |
| Foto publik tidak tampil | Periksa `APP_URL`, disk public, dan link `public/storage` ke `storage/app/public`. Link belum tersedia pada audit path. Jangan mengekspos storage privat/bukti pembayaran. |
| Panel tampil tanpa aset atau meminta manifest | Manifest build dan `node_modules` belum tersedia pada audit path. Tinjau kebutuhan Vite dan publikasi aset Filament; keberhasilan homepage tidak membuktikan panel siap. |
| Flutter menolak versi SDK/dependency | Cocokkan lockfile: Dart `>=3.13.0 <4.0.0`, Flutter `>=3.47.0`. Jangan meng-upgrade dependency atau menghapus cache sebagai perbaikan otomatis. Integritas SDK **Belum diverifikasi** di sini. |
| Task VS Code lama tidak ditemukan / launcher mengarah ke 8081 | Folder `.vscode` kandidat tidak tersedia dan script `frontend/tool/` masih berasal dari launcher Dart lama. Gunakan working directory kandidat dan instruksi Laravel di atas setelah persiapan; jangan menjalankan launcher legacy. |

[routes/console.php](../backend/routes/console.php) menjadwalkan pembatalan pesanan belum dibayar setiap menit. Startup HTTP di atas tidak mencakup worker queue atau scheduler; mengaktifkannya adalah keputusan terpisah karena dapat mengubah data/status pesanan. Backup folder source juga bukan bukti backup MySQL siap dipulihkan.

Hasil kelompok test yang dilaporkan pengguna, termasuk 43/43 dan layout 39/39, tersedia pada [testing.md](testing.md). Hasil tersebut tidak membuktikan environment, layanan nyata, atau alur demo end-to-end telah diverifikasi. Laporan historis tetap dipertahankan tanpa perubahan.
