# Panduan menjalankan CAMPNESIA untuk anggota tim

Panduan ini untuk menjalankan frontend Flutter, backend Laravel, dan panel admin Filament pada komputer pengembang. Untuk menjalankan keduanya secara lokal, setiap anggota tim membuat konfigurasi dan database sendiri. Jika hanya menjalankan FE dengan BE milik teman, gunakan bagian koneksi jaringan lokal. Database, akun, kata sandi, serta unggahan dari komputer pengembang lain tidak ikut diunduh dari GitHub.

## 1. Ambil branch yang berisi FE dan BE

Repo: [sya013/CAMPNESIA](https://github.com/sya013/CAMPNESIA).

Branch berisi gabungan Flutter dan Laravel: **`update-campnesia-flutter-laravel`**. Selama branch belum digabungkan, mengunduh `main` tidak memberikan versi gabungan ini.

Dengan Git:

```powershell
git clone --branch update-campnesia-flutter-laravel https://github.com/sya013/CAMPNESIA.git
cd CAMPNESIA
```

Jika memakai Download ZIP, pilih branch tersebut di GitHub, lalu **Code > Download ZIP** dan ekstrak arsip. Buka folder hasil ekstrak yang berisi `pubspec.yaml` dan folder `laravel/`. Nama folder hasil ekstrak dapat berbeda dari contoh `CAMPNESIA`.

Repo privat memerlukan akun GitHub yang sudah diberi akses dan telah menerima undangan. Akun yang masuk di browser, VS Code, dan Git Credential Manager dapat berbeda. Tidak perlu membagikan kata sandi/token melalui chat atau memasukkannya ke URL Git.

Jika sudah mempunyai clone repo, jalankan dari folder clone yang bersih:

```powershell
git fetch origin
git switch update-campnesia-flutter-laravel
git pull --ff-only
```

Simpan perubahan lokal terlebih dahulu jika Git menolak perpindahan branch. Pengguna ZIP dapat mengunduh ZIP branch terbaru ke folder terpisah, lalu menyiapkan konfigurasi lokalnya kembali.

## 2. Pahami struktur proyek

| Lokasi | Fungsi |
| --- | --- |
| `pubspec.yaml`, `lib/`, `assets/`, `test/` | Aplikasi Flutter pelanggan. Jalankan perintah Flutter dari folder utama ini. |
| `laravel/` | Backend aktif Laravel, API `/api/v1`, dan panel admin Filament. Jalankan Composer, npm, dan Artisan dari sini. |
| `laravel/.env.example` | Template konfigurasi tanpa kunci aplikasi atau kata sandi database. |
| `backend/` | Backend Dart/SQLite lama. Jangan menjalankannya untuk integrasi Laravel ini. |
| `docs/laporan-tahap-*.md` | Riwayat perubahan, hasil pengujian, dan fitur yang masih tertunda. |

Jangan menjalankan `tool/run-local.ps1` untuk menyalakan Laravel; launcher itu milik implementasi lama. Konfigurasi `.vscode/` dan path PHP/Flutter khusus komputer pengembang tidak disertakan.

## 3. Siapkan perangkat lunak

| Kebutuhan | Acuan proyek |
| --- | --- |
| Flutter dan Dart | `pubspec.lock` saat ini membutuhkan Flutter **minimal 3.47.0** dan Dart **minimal 3.13.0, di bawah 4.0**. Lingkungan verifikasi menggunakan Flutter 3.47.4/Dart 3.13.3. |
| PHP | Lingkungan proyek menggunakan **PHP 8.5**. Kesesuaian extension dan versi dependency diperiksa Composer. |
| Composer | Composer 2 untuk menginstal paket berdasarkan `laravel/composer.lock`. |
| MySQL | Service berjalan dan akun lokal memiliki izin pada database pengembangan. Laragon dapat digunakan di Windows. |
| Node.js dan npm | Paket panel memakai Vite 8. Node yang didukung dimulai dari 20.19 atau 22.12 pada jalur rilis terkait; lihat [persyaratan resmi Vite 8](https://vite.dev/blog/announcing-vite8.html). |
| Browser | Chrome atau Edge untuk menjalankan Flutter Web. |
| Android, opsional | Android Studio, Android SDK, emulator atau HP dengan USB debugging, serta platform-tools/ADB. |

Periksa dari terminal baru:

```powershell
flutter --version
flutter doctor
php --version
php --ini
composer --version
node --version
npm --version
```

Jika perintah tidak dikenal, periksa instalasi dan PATH. Untuk Flutter, ikuti [panduan instalasi resmi](https://docs.flutter.dev/install) dan [pengaturan PATH](https://docs.flutter.dev/install/add-to-path). PHP CLI harus memakai versi dan `php.ini` yang sesuai, bukan PHP lain yang kebetulan lebih dahulu ditemukan pada PATH.

Contoh perintah dalam panduan menggunakan PowerShell Windows. Jalankan hanya bagian untuk perangkat yang digunakan.

## 4. Siapkan database lokal

1. Nyalakan service MySQL melalui Laragon atau pengelola database yang digunakan.
2. Buat database pengembangan bernama `campnesia` menggunakan pengelola database Anda. SQL yang dapat dijalankan pada server lokal:

```sql
CREATE DATABASE IF NOT EXISTS campnesia
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

3. Catat host, port, nama pengguna, dan kata sandi MySQL lokal Anda. Nilainya tidak harus sama dengan milik teman.

Membuat database belum membuat tabel. Tabel dibuat oleh migration pada langkah berikutnya. Jangan menggunakan database produksi atau database berisi data penting untuk percobaan awal.

## 5. Instal dan konfigurasi backend

Dari folder utama repo:

```powershell
cd laravel
Copy-Item .env.example .env
composer install
```

`Copy-Item` di atas hanya untuk instalasi pertama. Jika `.env` sudah ada, edit file tersebut dan jangan menimpanya tanpa memeriksa konfigurasi sendiri. Gunakan `composer install`, bukan `composer update`, untuk mengikuti versi paket dalam lockfile.

Buka `laravel/.env` di editor. Cocokkan pengaturan berikut dengan komputer Anda:

```dotenv
APP_NAME=CAMPNESIA
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000
APP_LOCALE=id
APP_FALLBACK_LOCALE=id
APP_TIMEZONE=Asia/Jakarta

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=campnesia
DB_USERNAME=GANTI_DENGAN_PENGGUNA_MYSQL_ANDA
DB_PASSWORD="GANTI_DENGAN_KATA_SANDI_MYSQL_ANDA"
```

Kedua nilai `GANTI_DENGAN_...` adalah placeholder, bukan kredensial. Jika akun MySQL lokal memang tidak memakai kata sandi, isi `DB_PASSWORD=`. Jangan menyalin kata sandi teman atau mengunggah `.env` ke GitHub.

Lanjutkan dari folder `laravel/`:

```powershell
php artisan key:generate --no-interaction
php artisan config:clear --no-interaction
php artisan migrate --no-interaction
php artisan storage:link --no-interaction
npm install
npm run build
composer check-platform-reqs
```

`key:generate` hanya diperlukan saat menyiapkan kunci aplikasi baru; jangan menjalankannya berulang pada instalasi yang sudah memiliki data terenkripsi. `storage:link` menghubungkan foto publik produk; bukti pembayaran privat tidak dimasukkan ke folder publik.

Paket JavaScript belum memiliki `package-lock.json` pada versi repo ini, sehingga perintah awalnya `npm install`, bukan `npm ci`. Jangan melakukan upgrade paket sebagai bagian dari penyiapan rutin.

`npm run build` membangun aset web Laravel/panel. Perintah ini berbeda dari build Flutter. Untuk penggunaan biasa cukup build sekali setelah instalasi; jika sedang mengedit CSS/JS Laravel, `npm run dev` dapat dijalankan pada terminal tambahan.

Jangan menjalankan `migrate:fresh` untuk penyiapan biasa. Perintah tersebut menghapus tabel beserta datanya.

## 6. Buat akun admin sendiri

Dari `laravel/`, jalankan:

```powershell
$adminEmail = Read-Host 'Masukkan email admin Anda'
php artisan campnesia:admin $adminEmail --name="Admin CAMPNESIA"
```

Perintah ini sengaja interaktif: masukkan kata sandi saat diminta, minimal **12 karakter**. Kata sandi tidak dimasukkan sebagai argumen perintah dan tidak dicantumkan dalam dokumentasi. Gunakan email yang belum dipakai; command tidak mengubah akun yang sudah ada.

Tidak ada akun admin bersama yang ikut diunduh. Akun pelanggan yang dibuat melalui aplikasi tidak otomatis memiliki akses panel admin. Default `DatabaseSeeder` juga bukan cara membuat akun admin proyek ini.

## 7. Jalankan BE dan buka panel admin

Pada **Terminal A**, tetap di `laravel/`:

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Biarkan terminal ini berjalan. Buka:

| Tujuan | URL pada komputer backend |
| --- | --- |
| Panel admin | http://127.0.0.1:8000/admin |
| API produk | http://127.0.0.1:8000/api/v1/products |
| API kategori | http://127.0.0.1:8000/api/v1/categories |
| Info pengambilan | http://127.0.0.1:8000/api/v1/pickup-info |

Masuk panel dengan akun admin yang baru dibuat. Isi kategori, produk, status aktif, stok, harga, dan foto sesuai data proyek Anda. Pastikan kategori serta produk aktif agar tampil pada katalog pelanggan. Isi pengaturan rekening/mode simulasi dan info pengambilan jika dibutuhkan.

Database baru dapat menampilkan katalog kosong dan info pengambilan kosong. Itu bukan kegagalan instalasi. Data pelanggan, pesanan, foto unggahan, dan database dari komputer pengembang lain memang tidak dikirim melalui GitHub.

Untuk memeriksa API pada PowerShell tanpa aplikasi Flutter:

```powershell
Invoke-RestMethod 'http://127.0.0.1:8000/api/v1/products'
Invoke-RestMethod 'http://127.0.0.1:8000/api/v1/pickup-info'
```

Respons katalog kosong berbentuk data kosong tetap merupakan respons API yang valid. Jika mendapat HTTP 500, perbaiki backend/database terlebih dahulu sebelum memeriksa Flutter.

## 8. Jalankan FE Flutter

Buka **Terminal B** pada folder utama repo, bukan di `laravel/`. Jika terminal baru masih berada di `laravel/`, jalankan `cd ..`.

```powershell
flutter pub get
flutter devices
```

Biarkan `CAMPNESIA_DEMO` tidak diaktifkan. Jika pernah memakai `--dart-define=CAMPNESIA_DEMO=true`, hentikan proses dan jalankan ulang menggunakan perintah di bawah agar autentikasi memakai Laravel.

### Browser pada komputer backend yang sama

```powershell
flutter run -d chrome --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8000/api/v1/
```

Jika menggunakan Edge, ganti target dengan `-d edge` apabila target tersebut muncul pada `flutter devices`.

### Emulator Android Studio

Nyalakan emulator, cari ID melalui `flutter devices`, lalu:

```powershell
$deviceId = Read-Host 'Masukkan ID emulator dari flutter devices'
flutter run -d $deviceId --dart-define=CAMPNESIA_API_BASE_URL=http://10.0.2.2:8000/api/v1/
```

`10.0.2.2` digunakan oleh emulator Android Studio untuk menjangkau komputer host. `127.0.0.1` di dalam emulator mengarah ke emulator sendiri. Emulator lain dapat memiliki pengaturan host yang berbeda.

### HP Android melalui USB

Cara ini dapat memakai backend yang tetap mendengarkan localhost. Aktifkan USB debugging, hubungkan HP, dan izinkan debugging pada HP:

```powershell
adb devices
flutter devices
$deviceId = Read-Host 'Masukkan ID HP yang terdeteksi'
adb -s $deviceId reverse tcp:8000 tcp:8000
flutter run -d $deviceId --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8000/api/v1/
```

Jalankan ulang `adb reverse` jika koneksi USB atau sesi ADB terputus. Perintah ini ditujukan untuk pengembangan Android, bukan koneksi aplikasi rilis. Mekanisme reverse port forwarding dijelaskan pada [dokumentasi Android](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server).

### HP atau komputer FE melalui jaringan lokal

Gunakan bagian ini jika perangkat FE dan komputer backend berbeda. Keduanya harus berada pada jaringan lokal yang saling dapat dijangkau.

1. Cari IPv4 antarmuka jaringan komputer backend dengan `ipconfig`. Jangan memakai IP dari dokumentasi lama atau IP milik komputer teman.
2. Hentikan server localhost pada Terminal A, lalu jalankan server pada alamat LAN komputer backend tersebut:

```powershell
$backendIp = Read-Host 'Masukkan IPv4 LAN komputer backend'
php artisan serve --host=$backendIp --port=8000
```

3. Sesuaikan `APP_URL` pada `.env` menjadi alamat backend tersebut, lalu jalankan `php artisan config:clear --no-interaction` dari terminal lain di `laravel/`. Ini juga membantu tautan foto publik menggunakan host yang dapat dijangkau.
4. Bila firewall memblokirnya, izinkan koneksi pengembangan yang diperlukan pada jaringan privat. Jangan mematikan firewall atau mengekspos server pengembangan ke internet.
5. Untuk HP Android dengan HTTP lokal, tambahkan alamat LAN backend Anda pada daftar domain yang diizinkan di `android/app/src/debug/res/xml/auth_network_security.xml`, di dalam `domain-config` yang sudah ada:

```xml
<domain>GANTI_DENGAN_IPV4_LAN_BACKEND</domain>
```

Ganti placeholder dengan IP sebenarnya sebelum menjalankan aplikasi. Jangan membuka HTTP global. File saat ini juga berisi alamat LAN lingkungan pengembang lama; itu bukan alamat otomatis komputer tim.

6. Dari folder utama repo pada komputer FE:

```powershell
$backendIp = Read-Host 'Masukkan IPv4 LAN komputer backend'
$deviceId = Read-Host 'Masukkan ID perangkat dari flutter devices'
flutter run -d $deviceId --dart-define="CAMPNESIA_API_BASE_URL=http://${backendIp}:8000/api/v1/"
```

Sebelum menjalankan Flutter, coba buka `http://IP_BACKEND_ANDA:8000/api/v1/products` dari perangkat FE dengan IP sebenarnya. Jika alamat itu tidak terjangkau, masalah jaringan harus diselesaikan terlebih dahulu.

Mengganti nilai `--dart-define` memerlukan penghentian dan peluncuran ulang Flutter; hot reload saja tidak cukup. Base URL harus menyertakan `/api/v1/`. Jangan memasukkan token atau kata sandi ke base URL. Konfigurasi HTTP debug tidak menggantikan kebutuhan HTTPS dan konfigurasi jaringan yang sesuai untuk aplikasi rilis.

## 9. Buat akun pelanggan dan periksa alur

1. Buka aplikasi Flutter dan pilih **Daftar akun baru**. Isi identitas Anda sendiri, nomor telepon, kata sandi, dan konfirmasinya.
2. Setelah pendaftaran berhasil, masuk menggunakan akun tersebut. Akun dari komputer atau database lain tidak otomatis tersedia.
3. Pastikan katalog menampilkan produk aktif yang dibuat admin. Jika kosong, periksa data kategori/produk di panel dan respons API.
4. Pilih Ambil dan Kembali pada tanggal yang valid. Aplikasi membaca ketersediaan dari server.
5. Tambahkan alat ke keranjang dan pilih cara bayar. Satu pengajuan memakai satu periode yang sama untuk semua alat.
6. Setelah pesanan berhasil dibuat, periksa konfirmasi dan **Pesanan saya**.
7. Untuk uji pembayaran, periksa mode simulasi terlebih dahulu. Jika server menandai simulasi, jangan transfer uang nyata. Bukti yang diunggah diperiksa admin dan pelanggan memuat ulang pesanan untuk melihat perubahan.

Tidak ada janji semua fitur selesai: pemulihan kata sandi dan hapus akun belum memiliki endpoint; notifikasi push belum diterapkan; penanganan 401 menyeluruh dan audit akhir Tahap 5 masih tertunda. Lihat [laporan Tahap 5](laporan-tahap-5.md).

## 10. Rutinitas setelah instalasi pertama

| Terminal | Folder | Perintah |
| --- | --- | --- |
| A | `laravel/` | `php artisan serve --host=127.0.0.1 --port=8000` |
| B | Folder utama | Perintah `flutter run` sesuai perangkat pada bagian 8. |
| C, hanya saat mengedit aset Laravel | `laravel/` | `npm run dev` |

Nyalakan MySQL sebelum mengakses backend. Tidak perlu menyalin `.env`, membuat kunci aplikasi, menjalankan migration atau membuat akun admin dari awal setiap kali proyek dibuka. Jalankan `composer install`, `flutter pub get`, `npm install`/`npm run build`, dan migration kembali bila ada perubahan dependency, aset, atau migration dari tim.

## 11. Kendala umum

| Gejala | Pemeriksaan/tindakan |
| --- | --- |
| Repo privat menjawab Repository not found | Periksa akses collaborator, undangan, URL dan akun Git yang digunakan. Akses browser tidak otomatis sama dengan akun Git lokal. |
| Folder `laravel/` tidak ada | Pastikan mengunduh branch `update-campnesia-flutter-laravel`, bukan versi lama `main`. |
| `vendor/autoload.php` tidak ditemukan | Jalankan `composer install` di `laravel/`. Jangan menyalin vendor dari komputer lain. |
| Composer menolak PHP/extension | Periksa `php --version`, `php --ini`, dan `composer check-platform-reqs`; gunakan PHP/extension yang diminta paket. |
| No application encryption key | Jalankan `php artisan key:generate --no-interaction` pada instalasi baru yang belum punya APP_KEY. |
| SQLSTATE atau koneksi database ditolak | Periksa service MySQL, port, nama database, pengguna, kata sandi, dan konfigurasi `.env`; jalankan config:clear sesudah mengedit. |
| Tabel sessions/cache tidak ada | Pastikan migration sudah berhasil pada database yang benar; `.env.example` memakai penyimpanan database untuk sesi/cache. |
| Vite manifest tidak ditemukan / panel tanpa aset | Jalankan `npm install` lalu `npm run build` di `laravel/`. Composer juga menjalankan publikasi aset Filament melalui script proyek. |
| `npm ci` gagal karena lockfile | Versi repo ini belum menyertakan package-lock.json. Gunakan `npm install`. |
| npm menolak versi Node | Cocokkan versi Node dengan persyaratan Vite 8 pada bagian 3. |
| Foto produk tidak muncul | Jalankan storage:link, periksa file foto pada storage/app/public dan APP_URL. File unggahan lama tidak ikut diunduh. |
| `Building with plugins requires symlink support` pada Windows | Selesaikan dukungan symlink/Developer Mode sesuai petunjuk Flutter dan kebijakan komputer Anda, lalu ulangi flutter pub get. Panduan ini tidak mengubah pengaturan Windows secara otomatis. |
| Flutter gagal mengambil dependency dengan SDK lama | Ikuti persyaratan SDK dalam pubspec.lock; jangan menjalankan pub upgrade untuk menyembunyikan ketidakcocokan. |
| Flutter tidak dapat terhubung | Uji URL API di luar aplikasi; periksa server, host sesuai perangkat, prefix /api/v1/, serta akses jaringan. |
| Error izin HTTP Android | Periksa daftar domain debug. Gunakan USB + adb reverse atau tambahkan hanya IP lokal backend yang diperlukan, lalu bangun ulang. |
| Berhasil membuka panel tetapi pelanggan gagal login | Panel dan aplikasi memakai akun/role berbeda. Daftarkan akun pelanggan melalui aplikasi. |
| Akun admin baru gagal dibuat | Gunakan email yang belum ada dan kata sandi minimal 12 karakter. Jangan menganggap akun pelanggan otomatis dapat dipromosikan oleh command ini. |
| Katalog/riwayat kosong | Database baru memang kosong. Isi produk aktif melalui admin dan buat pesanan melalui aplikasi. Jangan mengarang data yang tidak dikirim API. |
| Browser kembali ke layar masuk setelah reload penuh | Penyimpanan sesi web saat ini menggunakan memori; masuk kembali. Android memakai secure storage. |
| Di satu terminal perintah terasa tidak berjalan | Server Laravel dan Flutter run berjalan terus. Buka terminal baru untuk perintah konfigurasi lainnya. |
| Port 8000 sudah digunakan | Periksa apakah itu server proyek yang benar. Jika memakai port lain, sesuaikan URL API, APP_URL dan adb reverse bila digunakan. |

Untuk mendiagnosis HTTP 500, lihat `laravel/storage/logs/laravel.log` secara lokal. Jangan mengunggah log utuh yang dapat berisi detail koneksi atau data permintaan.

## 12. Pengujian dan berkas privat

Dari folder utama:

```powershell
flutter analyze
flutter test
```

Pada pemeriksaan sebelum panduan ini, 163 tes Flutter lulus; analyzer masih memiliki info penamaan tiga model lama. Angka tersebut adalah hasil lingkungan pengembang, bukan jaminan lingkungan baru sudah siap.

Tes Laravel memerlukan database terpisah **campnesia_testing**. `laravel/phpunit.xml` saat ini memaksa koneksi MySQL lokal pada port 3306, pengguna root dan kata sandi kosong. `tests/TestCase.php` juga membatasi nama database. Jangan menggunakan database operasional untuk tes. Bila konfigurasi MySQL Anda berbeda, koordinasikan konfigurasi pengujian lokal dengan tim; jangan memasukkan kata sandi pribadi ke file tracked. `.env.testing` saja tidak mengalahkan nilai yang memiliki `force="true"` pada phpunit.xml.

Jika database pengujian sudah disiapkan dan cocok, perintah tes dari `laravel/` adalah:

```powershell
php artisan test --no-interaction
```

Tetap simpan secara lokal: `.env`, token, kata sandi, signing key, database/dump SQL, log, bukti pembayaran, dependency, dan konfigurasi mesin pribadi. `.env.example` adalah template yang boleh disertakan selama tidak diisi rahasia.

Panduan ini diperiksa terhadap source repo dan bantuan command yang tersedia. Instalasi penuh dari awal pada komputer anggota tim, runtime HP/emulator, dan koneksi database baru belum dijalankan sebagai bagian dari penulisan dokumentasi ini.
