# Persiapan instalasi workspace lokal

Diperbarui 23 November 2026 berdasarkan README, manifest, lockfile, konfigurasi source, dan laporan audit yang tersedia. **Terverifikasi statis** berarti file/kontrak diperiksa; bukan bukti perintah berhasil dijalankan. Seluruh langkah instalasi, konfigurasi, provisioning, dan startup di bawah berstatus **Belum diverifikasi** pada kandidat dalam pekerjaan dokumentasi ini. Tidak ada perintah tersebut dijalankan.

Gunakan `frontend/` untuk Flutter dan `backend/` untuk Laravel. Backend Dart dalam `legacy/` bukan backend aktif. Setelah persiapan selesai, lanjutkan ke [panduan menjalankan lokal](local-development.md).

## Prasyarat

| Komponen | Bukti workspace | Batas verifikasi |
| --- | --- | --- |
| Flutter/Dart | [pubspec.yaml](../frontend/pubspec.yaml) menyatakan Dart `>=3.1.0 <4.0.0`, tetapi [pubspec.lock](../frontend/pubspec.lock) meminta Dart `>=3.13.0 <4.0.0` dan Flutter `>=3.47.0`. Gunakan SDK yang memenuhi lockfile. | Versi SDK yang benar-benar dijalankan, integritasnya, dan keberhasilan toolchain: **Belum diverifikasi** di sini. |
| PHP/Composer | [composer.json](../backend/composer.json) meminta PHP `^8.3`; dependency terkunci seperti Symfony Console meminta `>=8.4.1`. [composer.lock](../backend/composer.lock) memuat Laravel 13.40.0, Filament 5.11.2, dan Sanctum 4.3.3. | PHP `^8.3` saja tidak cukup sebagai kesimpulan kompatibilitas seluruh lock. Versi PHP, ekstensi, Composer, dan platform requirement efektif: **Belum diverifikasi**. |
| MySQL | Target TCP `127.0.0.1:3306` didokumentasikan dalam [audit launcher 4B.1](environment-launcher-audit-stage-4b-1.md). Driver MySQL tersedia di [database.php](../backend/config/database.php). PHP memerlukan dukungan PDO MySQL. | MySQL 8.0.30 adalah versi yang dicatat audit historis; layanan, koneksi, schema, akun, dan grants saat ini: **Belum diverifikasi**. |
| Android | [build.gradle.kts](../frontend/android/app/build.gradle.kts) menetapkan Java/JVM target 17; compile/min/target SDK mengambil nilai dari Flutter. Diperlukan SDK Android dan emulator untuk target demo. | Instalasi JDK/SDK, perangkat, lisensi, dan build Android: **Belum diverifikasi**. |
| Chrome | Target browser pada dokumentasi integrasi sumber memakai Chrome. | Ketersediaan browser dan runtime Web kandidat: **Belum diverifikasi**. |
| Node/npm dan aset backend | [package.json](../backend/package.json) mendefinisikan Vite `^8.0.0`, script `dev` dan `build`; [vite.config.js](../backend/vite.config.js) memuat CSS/JS dan font. | Versi Node yang kompatibel, kebutuhan aset panel, jaringan build, dan strategi lock JavaScript: **Belum diverifikasi**. Jangan menebak versi Node dari versi historis saja. |

Versi Flutter 3.47.4, Dart 3.13.3, dan PHP 8.5.12 pernah dicatat pada [audit environment 3A](environment-preparation-stage-3a.md); itu bukan pembuktian ulang executable sekarang.

## Keberadaan file saat audit ini

Hanya keberadaan path yang diperiksa; isi `.env` maupun `.env.example` tidak dibaca.

| Path | Keadaan yang diamati |
| --- | --- |
| `backend/.env.example` | Ada; merupakan calon sumber template, bukan konfigurasi efektif yang diverifikasi. |
| `backend/.env` | Tidak ada pada saat pemeriksaan path. Environment proses/cache tetap **Belum diverifikasi**. |
| `backend/vendor/autoload.php` | Tidak ada; Laravel belum dapat dianggap siap bootstrap. |
| `backend/node_modules`, `backend/package-lock.json`, `backend/public/build/manifest.json` | Tidak ada. Strategi instalasi/build aset belum dipastikan. |
| `backend/public/storage` | Tidak ada. |
| `frontend/.dart_tool/package_config.json` | Ada; keberadaannya tidak menjamin semua dependency/cache/toolchain siap. |
| `frontend/.vscode` | Tidak ada; pilihan task/launch dari mesin sumber tidak dapat diasumsikan tersedia. |

## Persiapan dependency dan environment

Urutan berikut merupakan instruksi bersyarat untuk pekerjaan instalasi terpisah, **Belum diverifikasi**, bukan pekerjaan yang sudah dilakukan.

1. Pastikan toolchain memenuhi lockfile dan pertahankan `composer.lock` serta `pubspec.lock`; jangan melakukan upgrade sebagai bagian setup lokal.
2. Dari `backend/`, siapkan dependency Composer berdasarkan lockfile. `composer install` adalah perintah instalasi pada script sumber, tetapi hook-nya mencakup `package:discover` dan `filament:upgrade`. Tinjau serta sepakati eksekusi hook sebelum instalasi; keberhasilan/dampaknya **Belum diverifikasi**.
3. **Jangan memakai `composer setup` sebagai jalan pintas.** Script itu menyalin environment, menghasilkan key, menjalankan `migrate --force`, memasang dependency JavaScript, dan membangun aset. `composer dev` juga bukan launcher HTTP tunggal: script memanggil `artisan dev`, yang perilaku runtime-nya belum diverifikasi di sini.
4. Dari `frontend/`, resolusi dependency memakai `flutter pub get` jika diperlukan setelah SDK ditetapkan. Perintah ini dapat mengubah metadata/cache; belum dijalankan pada pekerjaan ini. Jangan menyimpulkan package config yang sudah ada pasti masih valid.
5. Untuk environment backend baru, operator dapat menggunakan template `.env.example` sebagai titik awal setelah meninjaunya secara lokal. Isi nilai akun, password, dan `APP_KEY` secara privat; jangan menyalinnya ke dokumentasi atau output. Jangan menyalin environment sumber lama tanpa peninjauan.
6. `php artisan key:generate` hanya menjadi langkah untuk environment baru yang belum memiliki key, setelah dependency dan konfigurasi disiapkan. Jangan mengganti key environment yang sudah berjalan. Pembuatan key kandidat: **Belum diverifikasi**.
7. Kebutuhan pemasangan JavaScript harus diputuskan sebelum eksekusi karena npm lockfile belum tersedia. `npm install --ignore-scripts` tercantum dalam script setup sumber dan `npm run build` tersedia dalam package.json; keduanya **Belum diverifikasi** untuk kandidat dan tidak dijalankan otomatis oleh panduan ini. Penyiapan aset Filament setelah hook Composer juga perlu dibuktikan tersendiri.

## Konfigurasi environment yang perlu ditetapkan

Tabel ini bersumber dari `backend/config/` dan rencana integrasi; bukan isi environment aktif. Tidak ada kredensial yang ditetapkan oleh panduan ini.

| Pengaturan | Nilai/keputusan berbasis bukti |
| --- | --- |
| `APP_URL` | Target lokal `http://127.0.0.1:8000`, sesuai host/port yang akan dilayani. URL ini tidak otomatis cocok untuk tautan yang dibuka dari HP/emulator. |
| `APP_TIMEZONE` | Default source `Asia/Jakarta` pada [app.php](../backend/config/app.php). |
| `APP_KEY` | Diperlukan aplikasi; nilai dan validitasnya **Belum diverifikasi** dan tidak dicantumkan. |
| `DB_CONNECTION` | Target integrasi `mysql`; default source tanpa override justru `sqlite`. |
| `DB_HOST`, `DB_PORT` | Target TCP `127.0.0.1`, `3306`. Bukan jaminan listener/koneksi tersedia. |
| `DB_DATABASE` | `campnesia_integration` adalah nama rencana demo dari [rencana 3D](integration-database-plan-stage-3d.md) dan audit 4B.1, bukan database yang sudah terbukti tersedia. Jangan memakai fallback nama database source sebagai target tanpa keputusan. |
| `DB_USERNAME`, `DB_PASSWORD`, `DB_URL` | Operator menetapkan akun/grants dan memeriksa override URL secara privat. Nama akun dan kredensial tidak diasumsikan. `DB_URL` dapat mengalihkan koneksi dari host/schema yang diharapkan. |
| `SESSION_DRIVER`, `CACHE_STORE`, `QUEUE_CONNECTION` | Default source ketiganya `database`; tabel pendukung harus tersedia bila default dipakai. Driver file untuk session/cache dan sync untuk queue tersedia dalam konfigurasi, tetapi pemilihannya **Belum diverifikasi**; jangan menganggap rencana driver sudah diterapkan. |
| `FILESYSTEM_DISK` | Default `local` menunjuk penyimpanan privat. Disk `public` dan link public storage memiliki peran berbeda; jangan membuat seluruh file privat menjadi publik. |
| `MAIL_MAILER` | Default `log` bukan pengiriman email ke inbox. Pengiriman nyata dan konfigurasi mail **Belum diverifikasi**; jangan membagikan log yang mungkin berisi tautan reset. |

Rujukan: [database](../backend/config/database.php), [session](../backend/config/session.php), [cache](../backend/config/cache.php), [queue](../backend/config/queue.php), [filesystem](../backend/config/filesystems.php), dan [mail](../backend/config/mail.php).

## Persiapan database dan storage

1. Operator harus mengonfirmasi instance MySQL, database demo terpisah, akun runtime/migrator, dan grants berdasarkan [rencana database 3D](integration-database-plan-stage-3d.md) serta [desain provisioning 4A.2](provisioning-final-design-stage-4a-2.md). Keberadaan schema tidak diperiksa lewat koneksi dalam audit ini; jangan menyatakan database belum dibuat hanya berdasarkan tidak adanya `.env`.
2. Sebelum migrasi, pastikan koneksi efektif benar-benar menunjuk schema kandidat yang disetujui. [Direktori migration](../backend/database/migrations/) memuat 15 file, termasuk backfill yang mengubah data. `php artisan migrate`, bila nanti diizinkan untuk target yang tepat, harus dijalankan dari `backend/` dengan identitas migrator yang sesuai. Keberhasilan migrasi: **Belum diverifikasi**. Jangan menjalankan seeder atau migrasi destruktif sebagai langkah startup rutin.
3. Akun admin dan data katalog demo tidak diasumsikan tersedia. Source memiliki [command admin](../backend/app/Console/Commands/CreateCampnesiaAdmin.php), tetapi pembuatan akun/data adalah pekerjaan terpisah yang menulis database; tidak ada akun/password bawaan yang dijanjikan.
4. Bila dibutuhkan untuk foto produk publik, konfigurasi link adalah `backend/public/storage` menuju `backend/storage/app/public`. `php artisan storage:link` hanya merupakan instruksi persiapan bersyarat setelah target dan izin dikonfirmasi; eksekusinya **Belum diverifikasi**. Bukti pembayaran privat tidak boleh dijadikan bagian link publik.
5. Database demo dan testing harus dipisahkan. Rencana database testing baru tidak mengubah guard test backend yang sekarang; lihat [status pengujian](testing.md) sebelum menjalankan test apa pun.

Tahap persiapan selesai hanya setelah ada bukti dependency, environment, schema/data, storage, dan aset yang diperlukan berhasil disiapkan. Dokumen ini tidak mengesahkan kesiapan runtime maupun perubahan permission/Git.
