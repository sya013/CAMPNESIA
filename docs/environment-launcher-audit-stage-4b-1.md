# Campnesia UAS — Stage 4B.1: Environment & Launcher Readiness Audit

Tanggal: 23 November 2026 (Asia/Jakarta). Jenis pekerjaan: READ-ONLY, kecuali laporan ini.

Workspace yang diperiksa: `C:/hehe/campnesia/integration-workspace`.
Tujuan penempatan yang diminta: `docs/environment-launcher-audit-stage-4b-1.md` di workspace tersebut.
Lokasi aktual laporan: `C:/Users/maulv/Documents/Codex/2026-11-23/new-chat-4/docs/environment-launcher-audit-stage-4b-1.md`.

**Keterbatasan penempatan:** workspace integrasi dapat dibaca tetapi berada di luar writable roots sesi. Laporan dibuat satu kali di folder kerja yang diizinkan; tidak disalin ke tujuan yang tidak diizinkan. Penempatan di workspace integrasi masih belum selesai. Tidak mencoba mengubah izin atau melewati sandbox.

Semua rujukan `path:baris` di bawah relatif terhadap workspace integrasi. Baris berasal dari pembacaan file saat audit; rentang berarti bagian kode terkait. Status metadata keberadaan path tidak memiliki nomor baris. VERIFIED STATIC berarti bukti source/metadata, bukan keberhasilan runtime. HISTORICAL berarti pernyataan laporan terdahulu. UNVERIFIED berarti tidak dibuktikan pada tahap ini.

## 1. Ringkasan eksekutif

**Keputusan: belum siap menjalankan demo; siap dilanjutkan ke persetujuan persiapan yang terpisah.** Tidak menjalankan aplikasi untuk menutupi kekurangan environment.

- Flutter sudah mempunyai konfigurasi terpusat yang sesuai: Android memakai `http://10.0.2.2:8000/api/v1/`; override tersedia melalui `CAMPNESIA_API_BASE_URL` (`frontend/lib/config/api_config.dart:4–28`). Tidak diperlukan perpindahan arsitektur besar untuk memilih Laravel.
- Ketiga script PowerShell merupakan launcher lama: Dart/8081, Chrome, atau ADB reverse 8081. Bahkan path backend yang dihitung adalah `frontend/backend`, yang tidak ada (`frontend/tool/start-local-api.ps1:2–3`). Jangan dijalankan sebagai launcher integrasi.
- Laravel belum mempunyai `.env`, `.env.testing`, atau `vendor/autoload.php` berdasarkan metadata sekarang. Entry HTTP wajib memuat autoloader (`backend/public/index.php:14`). APP_KEY dibutuhkan konfigurasi enkripsi (`backend/config/app.php:98–100`); nilainya tidak diperiksa.
- Target database dan akun masih rancangan. Stage 3E melaporkan kedua schema integrasi belum terlihat dan akun khusus belum ada; itu bukan pemeriksaan keadaan sekarang (`docs/database-preflight-stage-3e.md:9,36–37,58`). Tidak ada koneksi database pada audit ini.
- Dependency dan kesiapan toolchain Android belum terbukti. Lock Flutter meminta Dart >=3.13 dan Flutter >=3.47 (`frontend/pubspec.lock:765–767`); jangan mengandalkan minimum root saja.
- Launcher backend dapat dirancang hanya untuk memulai server setelah seluruh prasyarat disiapkan terpisah. Composer setup/hook, npm, migration, seeder, scheduler, dan worker tidak boleh menjadi efek otomatis start.

## 2. Arsitektur target

| Komponen | Lokasi/target | Tanggung jawab |
| --- | --- | --- |
| Flutter pelanggan | `frontend/`, Android Emulator | Rental, rekomendasi, katalog, keranjang, checkout, pembayaran, riwayat, profil dan account lifecycle |
| Laravel | `backend/`, HTTP laptop port 8000 | API `/api/v1/` dan panel `/admin`; operasional, produk/kategori, verifikasi pembayaran, favorit/tugas/kontak/inbox, pengguna/pengaturan |
| MySQL | TCP `127.0.0.1:3306` dari PHP laptop | Penyimpanan relasional melalui akun runtime terisolasi |
| Database demo | `campnesia_integration` | Nama rencana; bukan database yang dinyatakan tersedia |
| Database test | `campnesia_integration_testing` | Nama rencana terpisah; bukan target launcher demo |
| Backend Dart lama | `legacy/dart-backend/` | Arsip; bukan server aktif |

Flutter mengakses Laravel melalui `10.0.2.2`, bukan mengakses MySQL langsung. Laravel tetap menggunakan loopback laptop untuk MySQL. Bukti pembagian workspace: `README.md:5–8,16`; target host: `docs/local-development.md:6–14`. Tidak memindahkan fitur panel ke Flutter dan tidak menambah modul.

## 3. Kesiapan Flutter

| Aspek | Bukti dan penilaian |
| --- | --- |
| Root dependency | `frontend/pubspec.yaml:21–44`: Dart >=3.1 <4, provider, shared_preferences, http, flutter_secure_storage, image_picker dan flutter_svg. Tidak ditemukan dependency layanan backend Dart pada daftar root tersebut |
| Lock/toolchain | `frontend/pubspec.lock:765–767`: Dart >=3.13 <4, Flutter >=3.47. Root minimum tidak cukup mewakili lock. Versi SDK aktual dan pemenuhan semua constraint UNVERIFIED; tidak menjalankan Flutter/Dart |
| Base URL | `frontend/lib/config/api_config.dart:5–14`: dart-define diutamakan; default Android 10.0.2.2, port 8000, `/api/v1/`. URL dinormalisasi dengan trailing slash dan menolak userinfo/query/fragment pada :17–28 |
| Pemilihan repository | `frontend/lib/main.dart:24–26`: demo repository atau ApiAuthRepository. Launcher integrasi kelak harus secara eksplisit memilih `CAMPNESIA_DEMO=false`; mode demo bukan bukti Laravel/MySQL |
| Transport | `frontend/lib/auth/api/auth_api_service.dart:14–15,28–40`: base URI terpusat, Accept JSON, bearer native, resolve path dan metode GET/POST/PUT/UPLOAD. Tidak perlu membuat backend baru untuk menunjuk Laravel |
| INTERNET | `frontend/android/app/src/main/AndroidManifest.xml:2` serta debug/profile :6. Main menonaktifkan backup pada :6; tidak menambah permission sensitif saat audit |
| HTTP debug | `frontend/android/app/src/debug/AndroidManifest.xml:7` menunjuk `res/xml/auth_network_security.xml`. File tersebut :3–8 melarang cleartext secara default lalu mengizinkan 10.0.2.2, localhost, 127.0.0.1 dan satu IP LAN lama. Target emulator sesuai secara statis |
| Profile/release | Profile manifest hanya INTERNET (:6–7); main tidak memasang pengecualian cleartext. Konfigurasi HTTP debug tidak otomatis berlaku pada profile/release. Demo dirancang debug; perilaku merged manifest/runtime UNVERIFIED |
| Android build | `frontend/android/app/build.gradle.kts:9–10,13–14,22–23,36`: SDK/NDK diturunkan dari Flutter, target Java 17, release memakai debug signing. `frontend/android/settings.gradle.kts:5–7,21–23`: butuh local.properties, AGP 9.1.0, Kotlin 2.4.0. Wrapper Gradle 9.3.1 pada `frontend/android/gradle/wrapper/gradle-wrapper.properties:5` |
| Metadata lokal | `.dart_tool/package_config.json` ada; `android/local.properties` tidak ada. Isi package_config tidak dibaca dan keberadaannya tidak membuktikan dependency lengkap, path valid, atau SDK cocok |
| Sisa legacy | Script tool masih 8081/Dart, sedangkan pencarian konfigurasi aktif di lib menemukan host 8000 terpusat. `README.md:16` sudah memperingatkan script salinan sebagai arsip. Keberadaan arsip bukan alasan menghidupkan Dart |

Executable yang ditemukan melalui Get-Command: Flutter dan Dart di `C:/Users/maulv/flutter/bin/`; Java di direktori Eclipse Adoptium JDK 25. Nama path bukan hasil pemeriksaan versi. ADB dan emulator tidak ter-resolve dari PATH sesi, tetapi metadata file keduanya ditemukan di `C:/Users/maulv/AppData/Local/Android/Sdk/`. Tidak memanggil ADB karena dapat memulai daemon. Versi, AVD, emulator aktif, Android platform, lisensi, plugin, cache Gradle dan kecocokan Java/AGP/Flutter tetap UNVERIFIED.

## 4. Kesiapan Laravel

### Dependency, PHP dan bootstrap

`backend/composer.json:8–23` menetapkan PHP ^8.3, Laravel ^13.17, Filament ~5.0 dan Sanctum ^4.0. Lock yang dibaca menetapkan Laravel v13.40.0 (`backend/composer.lock:2279–2280`), Filament v5.11.2 (:1208–1209), Sanctum v4.3.3 (:2570–2571). Minimum PHP root bukan batas seluruh package: sebagian dependency meminta >=8.4.1 (contoh :6223), sementara OpenSpout menerima ~8.3/~8.4/~8.5 (:4203).

Bukti audit PHP terdahulu: `docs/environment-preparation-stage-3a.md:36–38,79–99` melaporkan PHP CLI 8.5.12 Laragon, seluruh 19 ekstensi eksplisit lock tersedia, beserta PDO/pdo_mysql, curl, zip dan gd. Daftar eksplisit historis: ctype, dom, fileinfo, filter, hash, iconv, intl, json, libxml, mbstring, openssl, pcre, phar, session, tokenizer, xml, xmlreader, xmlwriter, zip. PDO/pdo_mysql diperlukan khusus koneksi MySQL. Requirement/suggestion pada lock tidak disamakan: misalnya pcntl/posix bukan otomatis kebutuhan server demo Windows.

Get-Command sekarang menemukan PHP di `C:/laragon/bin/php/php-8.5.12-1-Win32-vs17-x64/php.exe`; tidak memanggil PHP atau membaca php.ini. Versi aktif/extensions saat ini dan PHP untuk proses HTTP tetap UNVERIFIED. Composer tidak ter-resolve di PATH; tidak menyimpulkan tidak terinstal di seluruh komputer.

`backend/public/index.php:14,18–20` dan `backend/artisan:10–16` wajib memuat vendor/autoload.php, yang sekarang tidak tersedia. Tidak ada fallback aman untuk menjalankan Laravel tanpa dependency. `.env` bukan satu-satunya cara memasok environment: process environment dapat menjadi alternatif, tetapi effective environment dan APP_KEY belum diverifikasi. Audit tidak membaca isi file `.env*`, termasuk template, dan tidak membaca environment variable rahasia.

### Konfigurasi layanan dan routing

| Aspek | Bukti | Implikasi |
| --- | --- | --- |
| Database | `backend/config/database.php:20,48–57` | Default SQLite; MySQL harus dipilih eksplisit. Host/port/default schema bukan bukti koneksi. DB_URL dapat mengalihkan konfigurasi dan perlu ditolak/ditinjau aman pada preflight kelak |
| Session | `backend/config/session.php:21,63,76,89,172–202` | Default database. Usulan file membutuhkan direktori writable dan cookie yang sesuai HTTP lokal; panel membutuhkan sesi/CSRF |
| Cache | `backend/config/cache.php:18,44–53` | Default database. Usulan file menghindari dependency tabel cache untuk demo, tetap perlu izin filesystem dan dukungan rate limiter/lock |
| Queue | `backend/config/queue.php:16,40–43,106,124–125` | Default database. Usulan sync tidak mengizinkan worker/batching; konfigurasi failed-job/batch masih perlu review bila jalur tersebut dipakai |
| Filesystem | `backend/config/filesystems.php:16,35–46,76–77` | Local private terpisah dari public. Link yang direncanakan hanya public/storage menuju storage/app/public kandidat |
| Mail | `backend/config/mail.php:17,42–49,75` | Default log, bukan pengiriman inbox. SMTP/catcher memerlukan pilihan dan persiapan terpisah; jangan membaca log reset aktual |
| APP_URL/reset | `backend/config/app.php:55`; `backend/app/Notifications/ResetCustomerPassword.php:27–31` | Reset URL dibangun dari app.url. Loopback laptop tidak menunjuk laptop ketika link dibuka di emulator |
| API | `backend/bootstrap/app.php:9–13`; `backend/routes/api.php:15–35` | `/api/v1/`, publik dan auth:sanctum terpisah; bootstrap juga menyediakan `/up`. Endpoint legacy `/health` bukan kontrak health Laravel ini |
| Panel | `backend/app/Providers/Filament/AdminPanelProvider.php:33–34,67–78`; `backend/routes/web.php:7–10` | Panel `/admin`, sesi/middleware; form reset web dan proof route terautentikasi. Daftar route runtime belum dihasilkan |
| Scheduler | `backend/routes/console.php:8` | CancelUnpaidOrders dijadwalkan setiap menit; start HTTP tidak boleh otomatis menyalakan scheduler yang dapat mengubah status order |

Metadata sekarang: `.env`, `.env.testing`, vendor/autoload.php, node_modules, public/storage, public/build/manifest.json, public/hot dan bootstrap/cache/config.php tidak ada. Ketiga CSS panel tersedia secara metadata di public. `AdminPanelProvider.php:49–51` meregistrasikan CSS publik langsung; ketiadaan Vite manifest tidak otomatis membuktikan seluruh panel memerlukan npm build. Aset vendor Filament/Livewire, render seluruh halaman dan kebutuhan Vite pada view terkait tetap UNVERIFIED; persiapan aset harus diputuskan terpisah dari start.

Produk membentuk image_url melalui public disk (`backend/app/Http/Resources/ProductResource.php:13`), sehingga APP_URL loopback dapat merusak gambar emulator juga. Bukti pembayaran disimpan local private (`backend/app/Services/PaymentService.php:52`) dan disajikan khusus admin dengan private/no-store (`backend/app/Http/Controllers/Api/V1/PaymentController.php:24–28`); jangan mengekspos seluruh storage. Validasi proof: image jpg/jpeg/png <=5120 KB (`backend/app/Http/Requests/StorePaymentRequest.php:28`). Ukuran upload/post PHP, write permission, dan realisasi pembatasan akses belum diuji. Cleanup file saat transaksi gagal pada PaymentService:60 adalah perilaku runtime, bukan operasi launcher dan tidak dijalankan audit.

## 5. Kesiapan MySQL berdasarkan bukti historis

Bagian ini hanya memakai empat dokumen yang diizinkan; tidak mengamati MySQL aktif, service, listener atau isi datadir sekarang.

| Sumber | Bukti historis/desain | Batas kesimpulan |
| --- | --- | --- |
| Stage 3C-3 | `docs/mysql-metadata-audit-stage-3c-3.md:9,13,25,31–36,44–46`: TCP 127.0.0.1:3306 berhasil, MySQL 8.0.30, akun audit administratif; schema existing masing-masing 21 tabel | Schema existing bukan target demo. Tampilan listener OS pernah berbeda dari keberhasilan koneksi; ketiadaan listener pada satu enumerasi bukan bukti final |
| Stage 3E | `docs/database-preflight-stage-3e.md:9,36–37,58,81–83`: kedua target belum terlihat, akun khusus belum ada, akun audit mempunyai hak global | Tidak membuktikan keadaan saat ini. Root tidak boleh menjadi akun runtime |
| Stage 4A.2 | `docs/provisioning-final-design-stage-4a-2.md:11–17,98–107`: runtime/migrator dipisah; file/file/sync untuk D0; secret executor masih desain | Tidak ada grant atau secret store yang dinyatakan sudah aktif; runtime minimum D0 tidak mewakili seluruh fitur panel |
| Stage 4A.3 | `docs/full-lifestyle-demo-audit-stage-4a-3.md:7,378–395,403`: semua paket existing tetap scope; privilege runtime lengkap dibedakan dari D0; keadaan instance belum diuji ulang | Menjadi rujukan scope penuh, bukan izin provisioning atau pengurangan fitur |

Kebutuhan koneksi kelak: Laravel memilih mysql, TCP 127.0.0.1:3306, database demo literal campnesia_integration, utf8mb4/utf8mb4_unicode_ci dan akun runtime khusus. Nama database testing literal campnesia_integration_testing hanya untuk proses test terisolasi yang disetujui. Nama akun/host final, autentikasi, secret handling dan grants masih perlu persetujuan/revalidasi.

Runtime membutuhkan DML per tabel sesuai seluruh scope Stage 4A.3, termasuk kebutuhan locking read products serta cleanup token/sessions. Driver session file tidak menghilangkan DELETE sessions pada lifecycle. Migrator desain mempunyai SELECT/INSERT/UPDATE/CREATE/ALTER/INDEX/REFERENCES pada schema demo untuk forward migration, tanpa DROP (`Stage 4A.2:13`). Akun testing terpisah; reset/fresh/rollback tidak otomatis diizinkan. Scope underscore grant database perlu review sesuai Stage 3E:117 dan Stage 4A.2:109. Tidak menulis SQL executable dalam laporan ini.

## 6. Audit launcher/script

Inventaris file script pada frontend/backend/legacy menemukan tiga PowerShell dan dua wrapper Gradle. Composer/package scripts ikut diperiksa sebagai entry otomatis. Tidak ditemukan launch.json, tasks.json, Dockerfile atau Makefile di inventaris kandidat yang diperiksa. Keberadaan task mesin sumber yang disebut dokumentasi tidak diasumsikan tersedia.

| Script/entry | Tujuan, path, port dan backend | Tool/efek otomatis | Operasi berisiko dan kecocokan |
| --- | --- | --- | --- |
| `frontend/tool/start-local-api.ps1:2–54` | API akun lama; root frontend lalu frontend/backend; health 127.0.0.1:8081/health, CORS Chrome 8080; Dart server bin/server.dart | Menemukan Flutter untuk dart.exe; membuat .data (:15–16), dart pub get bila package_config absen (:17–20), start Dart (:29–32), tulis log/PID (:31–33), HTTP health/CORS | Tidak ada migration/seeder/Composer/npm; tidak ada stop/delete eksplisit. Dapat menulis data runtime SQLite, log/PID dan dependency; salah backend/path. **Tidak cocok** |
| `frontend/tool/run-local.ps1:2–11` | Memulai script API lama lalu Flutter Chrome localhost:8080 dari frontend | Flutter/Dart, memanggil start-local-api, flutter run --no-pub; dependency backend masih dapat diambil melalui child | Tidak langsung migration/seeder/delete. Flutter run memicu build/run; tidak memilih Android atau override Laravel. **Tidak cocok** |
| `frontend/tool/prepare-android.ps1:4–60` | Memilih perangkat ADB lalu API lama; reverse tcp:8081, optional Flutter Android ke 127.0.0.1:8081 | ADB devices/getprop, start-local-api (:43), adb reverse (:44), Flutter run jika -Run (:54); child dapat pub get | ADB dapat memulai daemon dan mengubah forwarding walau -Run tidak dipakai. Tidak delete/kill/database provisioning eksplisit; salah target Laravel. **Tidak cocok** |
| `frontend/android/gradlew.bat:20–43,72–75` | Wrapper build Android, APP_HOME/Gradle wrapper JAR, Java dari JAVA_HOME/PATH; tidak menentukan port API/backend | Java GradleWrapperMain dan task caller; distribusi pada gradle-wrapper.properties:5 | Dapat mengunduh Gradle/dependency dan menulis cache/build; task clean dapat menghapus hasil build bila diminta. Tidak ada migration/seeder pada wrapper. Bukan launcher demo |
| `frontend/android/gradlew:63–81,160` | Padanan shell wrapper Gradle; backend/port tidak ditetapkan | Java dan Gradle task sesuai argumen; efek task/distribusi seperti wrapper Windows | Bukan launcher Laravel. Tidak dijalankan |
| `backend/composer.json:38–44` setup | Root backend; provisioning aplikasi, bukan start murni | composer install, copy .env, key:generate, migrate --force, npm install, npm build | Mengubah environment/key/schema/dependency/aset; **dilarang pada start**. --force melewati prompt migration; bukan bukti aman |
| `backend/composer.json:46–60,62–68` dev/test/hooks | dev memanggil artisan dev; test clear config dan test; hook discover/filament upgrade/vendor publish --force; create project menyentuh SQLite dan migrate | Composer/PHP/Artisan; perilaku lengkap artisan dev bergantung dependency belum tersedia | Hook menulis aset/cache dan dapat bootstrap aplikasi; vendor publish --force dapat overwrite. Tidak cocok sebagai start tanpa provisioning. Jangan menganggap composer install hanya membaca lock |
| `backend/package.json:5–7` | dev=Vite, build=vite build, cwd backend; bukan API | npm/node, build aset atau dev server; port efektif Vite belum diverifikasi | Output build/cache dan kemungkinan unduhan bila tahap instalasi; tidak ada migration/seeder dalam dua entry. Tidak diperlukan otomatis oleh launcher HTTP |

`frontend/docs/laravel-integration.md:8,14,17–19` menyebut task VS Code Laravel dan emulator dari mesin sumber, tetapi `docs/local-development.md:3` menyatakan folder .vscode dikecualikan. Dokumentasi tersebut bukan bukti launcher tersedia pada kandidat.

**Konflik port statis:** tiga script lama memakai 8081, browser lama 8080, target Laravel 8000. 8000 dan 8081 berbeda sehingga tidak saling bentrok numerik, tetapi server lama dapat menyesatkan pemeriksaan health atau membuat Flutter menunjuk backend yang salah. Proses lain mungkin memakai 8000/8081; occupancy, PID dan identitas listener sekarang UNVERIFIED karena tidak diperiksa. Jangan menghentikan atau memakai ulang server berdasarkan health generik semata. Tidak menjalankan netstat, HTTP, atau proses server saat audit.

## 7. Matriks konfigurasi environment

Nilai berikut adalah rancangan nonrahasia, bukan konfigurasi efektif. Tidak ada password/key/token dibuat atau dibaca.

| Konfigurasi | Rancangan/kebutuhan | Bukti/risiko |
| --- | --- | --- |
| CAMPNESIA_API_BASE_URL | `http://10.0.2.2:8000/api/v1/` untuk Android | api_config.dart:5–14; bukan rahasia dan tidak berisi credential |
| CAMPNESIA_DEMO | false untuk integrasi nyata | main.dart:24–26; jangan mendemokan repository lokal sebagai koneksi backend |
| APP_ENV / APP_DEBUG | Lingkungan lokal yang disetujui; pilih debug secara sadar | config/app.php:29,42; jangan membocorkan stack/konfigurasi pada jaringan |
| APP_KEY | Secret unik kandidat, dipasok aman pada tahap terpisah | config/app.php:98–100; bukan dart-define atau source/argumen/log |
| APP_URL | Host yang dapat dijangkau konsumen generated URL; untuk link/gambar emulator kandidatnya `http://10.0.2.2:8000` | Notification:27–31; filesystems.php:44. Alamat tersebut bukan URL browser laptop; uji panel/asset/reset lintas konteks setelah izin |
| DB_CONNECTION | mysql eksplisit, fail closed bila bukan mysql | database.php:20,48; jangan fallback SQLite |
| DB_HOST / DB_PORT | 127.0.0.1 / 3306, TCP | database.php:50–55; socket/DB_URL tidak boleh mengalihkan target diam-diam |
| DB_DATABASE | campnesia_integration untuk demo | database.php:52; nilai fallback laravel bukan target sah |
| DB_URL | Tidak digunakan atau direview melalui validasi aman | database.php:49; dapat berisi rahasia dan override target; jangan dicetak |
| DB_USERNAME / DB_PASSWORD | Akun runtime terisolasi + secret di luar source | Stage 3E:128; tidak menggunakan root/migrator/test pada server |
| Credential migrator | Terpisah, hanya proses persiapan yang disetujui | Stage 4A.2:13; launcher runtime tidak memuatnya |
| SESSION_DRIVER | Usulan file, direktori sessions writable | session.php:21,63; default database tidak cocok dengan grant file-only |
| CACHE_STORE | Usulan file, data/locks writable | cache.php:18,52–53; rate limiting/locking tetap perlu validasi |
| QUEUE_CONNECTION | Usulan sync | queue.php:16; worker/scheduler/failed-job/batch bukan otomatis diizinkan |
| Cookie session | Host/domain tepat, HttpOnly, SameSite sesuai; secure harus sesuai HTTP lokal | session.php:159,172–202; jangan meluaskan domain atau menyalin kebijakan HTTP ke production |
| FILESYSTEM_DISK | Local private untuk proof; public untuk foto katalog | filesystems.php:35–46; link hanya public root |
| MAIL_MAILER | Inbox lokal/transport yang dipilih terpisah; log tidak mengirim inbox | mail.php:17,42–49; mail credential disimpan di luar source; reset token dapat muncul dalam log |
| Test environment | Target integration_testing dan akun terpisah; dilarang dijalankan sekarang | phpunit.xml:26–27; tests/TestCase.php:14–15 masih mengunci campnesia_testing lama |
| SDK/Java | Flutter/Dart memenuhi lock; Android SDK/AVD/Java kompatibel | pubspec.lock:765–767; settings.gradle.kts:5–7,21–23; jangan menyalin machine path lama tanpa validasi |

Secret store Stage 4A.2 belum diimplementasikan. Pilihan process environment atau file environment lokal yang dikecualikan source control memerlukan rancangan secret handling yang disetujui; keberadaan folder .git tidak membuktikan exclusion tepat. Launcher hanya boleh menampilkan nama prasyarat yang gagal, tanpa nilai, connection string atau exception mentah yang memuat rahasia.

## 8. Rancangan launcher yang aman

Hanya konsep; tidak membuat file launcher atau command yang dijalankan pada tahap ini.

### 8.1 Pemeriksaan kesiapan MySQL

1. Validasi root integrasi canonical, target host/port/schema yang diizinkan dan identitas akun runtime melalui metadata konfigurasi aman. Jangan membaca credential pada tahap audit ini.
2. Untuk tahap runtime kelak yang telah disetujui, bedakan pemeriksaan TCP dari autentikasi/otorisasi. Port terbuka tidak membuktikan MySQL benar, schema tersedia, grants cukup atau migration lengkap.
3. Pemeriksaan koneksi read-only kelak perlu izin tersendiri: secret diperoleh melalui mekanisme yang sudah disetujui, timeout pendek, verifikasi instance/schema/identitas efektif, tanpa DDL/DML dan tanpa mencetak credential. Pemeriksaan tidak pernah membuat database/user/grant atau mencoba akun root sebagai fallback.
4. Jika objek belum ada, target berbeda, akses ditolak atau hasil ambigu: berhenti dengan error jelas. Jangan bootstrap, reuse schema existing, atau memperbaiki sendiri.

### 8.2 Start Laravel API server

1. Resolve root tetap `C:/hehe/campnesia/integration-workspace`; canonical working directory harus `backend`, tidak mengikuti cwd caller atau symlink keluar kandidat.
2. Periksa executable PHP terpilih, versi/ekstensi melalui mode yang sudah disetujui, vendor/autoload, environment lengkap/APP_KEY tanpa mencetak nilainya, target database dan direktori storage/cache yang dibutuhkan. Jika hilang, keluar; tidak install, generate key atau membuat direktori diam-diam.
3. Periksa listener 8000 dan identitas proses secara read-only; jika terpakai/ambigu berhenti. Jangan kill atau reuse otomatis. Validasi 8081 hanya untuk mendeteksi kemungkinan backend legacy; port legacy tidak perlu dibuka agar demo bekerja.
4. Setelah preflight disetujui/lulus, jalankan hanya server HTTP Laravel dari backend dengan PHP/ini yang ditentukan, port 8000. Loopback laptop menjadi bind awal yang paling sempit untuk target emulator; keterjangkauan via emulator harus diuji kemudian. Jangan otomatis bind semua interface atau mengubah firewall.
5. Implementasi kelak dapat memakai serve Laravel dengan executable PHP eksplisit setelah izin menjalankan Artisan diberikan. Jangan menggantinya dengan PHP static server yang kehilangan routing Laravel. Audit ini tidak memanggil keduanya.
6. Jangan memakai composer setup/dev, npm, migration, seeder, queue worker atau scheduler. Server foreground memudahkan kendali pengguna; jika memakai helper background, gunakan hidden window, jangan mencatat env/secret, dan jangan menambahkan penghentian otomatis di luar persetujuan.
7. Startup health Laravel `/up` hanya bukti boot dasar; pemilihan schema/grants dan alur bisnis tetap harus diperiksa terpisah. Permintaan HTTP/runtime dapat menulis log/session/cache; karena itu start tidak termasuk audit read-only ini.

### 8.3 Start Flutter Android Emulator

1. Entry terpisah dari backend, root/frontend tepat. Pastikan Flutter/Dart/Java/SDK yang disetujui, dependency/cache build siap, serta satu device emulator dipilih eksplisit. Jangan mengambil perangkat pertama yang ambigu.
2. Backend preflight harus sudah lulus. Pastikan debug, CAMPNESIA_DEMO=false dan URL emulator port 8000. Jangan memanggil tiga script legacy atau menggunakan ADB reverse 8081.
3. Jangan otomatis membuat AVD, mengunduh SDK, mengaktifkan lisensi, mengambil dependency atau mengubah forwarding. Jika emulator belum tersedia, tampilkan langkah persiapan yang memerlukan izin.
4. Flutter start kelak memakai run tanpa pub get otomatis; perlu dijelaskan bahwa build Gradle masih dapat mengunduh dependency bila cache kosong. Prasyarat cache/offline policy perlu divalidasi terpisah; flag no-pub bukan jaminan bebas network/install pada seluruh toolchain.
5. Kegagalan build/perangkat/HTTP ditampilkan dengan pesan yang disanitasi. Jangan clear cache, delete file, kill proses, menjalankan Composer/npm atau provisioning sebagai recovery.

## 9. Risiko dan blocker

| ID | Bukti file/baris atau metadata | Dampak | Solusi disarankan | Risiko perubahan | Dependensi | Persetujuan dibutuhkan |
| --- | --- | --- | --- | --- | --- | --- |
| E01 | public/index.php:14; metadata vendor/autoload tidak ada | Laravel tidak dapat bootstrap | Siapkan dependency sesuai lock di fase tersendiri dan review hook | Eksekusi third-party/hook, penulisan vendor/cache/aset | PHP/extension dan secret design | Instalasi dependency dan kebijakan hook eksplisit |
| E02 | config/app.php:100; metadata .env absen | Environment/key belum tersedia; sesi/enkripsi gagal atau salah target | Pilih pasokan environment dan key unik secara aman | Kebocoran/rotasi key menginvalidasi data/sesi | Secret handling, exclusion source | Pembuatan environment/APP_KEY terpisah |
| E03 | Stage3E:36–37,58; Stage4A.3:403 | Schema/grants/data belum terbukti siap | Preflight terkini lalu provisioning terisolasi jika disetujui | Salah instance/schema; hak terlalu luas | Persetujuan schema/akun/grant | Koneksi baru dan provisioning bukan bagian audit |
| E04 | start-local-api.ps1:2–29; run-local.ps1:7–10; prepare-android.ps1:43–54 | Salah path/backend/port/perangkat dan efek pub get | Buat entry Laravel dan Flutter terpisah sesuai desain | Menjalankan child legacy tanpa sengaja | E01–03, SDK siap | Implementasi launcher; jangan menjalankannya sekarang |
| E05 | pubspec.lock:765–767; settings.gradle.kts:5–7; metadata local.properties absen | Android demo belum dapat dinyatakan bisa dibangun | Verifikasi versi/SDK/cache/AVD dan buat konfigurasi mesin pada tahap berizin | Download, perubahan SDK/cache, ketidakcocokan Java/AGP | Toolchain dan ruang disk | Verifikasi runtime/persiapan toolchain, build/run terpisah |
| E06 | database.php:20,49–55; phpunit.xml:26–27; TestCase.php:14–15 | SQLite fallback, DB_URL atau test dapat salah sasaran | Fail closed target mysql/demo; perbaiki target test serentak dengan guard/worker/fixture | Uji destruktif menyentuh schema existing | Akun/schema terpisah, review Stage4A.2 | Perubahan config/test serta izin eksekusi test terpisah |
| E07 | Stage3E:81–83; Stage4A.3:378–395 | Root atau migrator pada runtime memperluas kerusakan | Least privilege seluruh scope existing, akun terpisah | Grant terlalu sempit memutus lifecycle; terlalu luas membuka schema lain | Matriks final dan tabel siap | Akun/grants dan secret executor |
| E08 | session.php:21; cache.php:18; queue.php:16; Stage4A.2:99–100 | Driver default database tidak sesuai usulan privilege file/file/sync | Tetapkan driver efektif yang disetujui dan cek storage permission | Session/cookie berbeda; queue macet; rate limit gagal | Writable storage dan lifecycle sessions S/D | Perubahan environment/driver; worker tidak otomatis |
| E09 | Notification:27–31; filesystems.php:44; ProductResource.php:13 | Link reset dan foto katalog loopback gagal di emulator | Tentukan APP_URL terjangkau konsumen, verifikasi panel/gambar/reset | URL untuk laptop dan emulator berbeda; link salah konteks | Server bind, transport mail | Perubahan URL dan pengujian lintas konteks |
| E10 | mail.php:17; Stage4A.3:165–171,314–315 | Forgot/reset dan account lifecycle belum lengkap untuk demo penuh | Sepakati inbox lokal dan perbaikan integrasi existing sesuai Stage4A.3 | Reset token masuk log; sesi lama tidak tercabut/terpantul di UI | E08–09, alur auth dan grants | Konfigurasi mail dan perbaikan source terpisah |
| E11 | filesystems.php:35–46,77; PaymentService.php:52; PaymentController.php:26–28 | Foto publik tidak terlayani; proof dapat bocor jika link salah | Link hanya app/public kandidat, proof private, cek upload limits/permission tanpa membaca proof | Link ke root salah mengekspos file; write gagal | Storage terisolasi dan admin authorization | Pembuatan link/perubahan konfigurasi dan uji sintetis |
| E12 | composer.json:38–68; routes/console.php:8 | Start dapat mengubah schema/key/aset/order melalui hook atau scheduler | Startup-only dengan daftar perintah sempit; pisahkan persiapan | Bootstrap package bisa mempunyai efek yang belum diuji | E01 dan review dependency | Review hook/persiapan; scheduler memerlukan izin khusus |
| E13 | debug manifest:7; auth_network_security.xml:3–8; app build.gradle.kts:36 | HTTP membawa bearer/data tanpa enkripsi; pengecualian hanya debug | Demo debug lokal dengan data sintetis; review IP LAN lama; HTTPS untuk konteks lain | Memperluas cleartext atau bind membuka jaringan; release debug-signing tidak cocok distribusi | Emulator/network yang disetujui | Perubahan network/security dan uji jaringan |
| E14 | local-development.md:3; frontend/docs/laravel-integration.md:8–19 | Panduan mengacu task yang tidak tersedia | Selaraskan panduan dengan entry kandidat setelah implementasi | Pengguna menjalankan launcher lama | Launcher final | Perubahan dokumentasi/config IDE |
| E15 | Stage4A.3:313–355 | Blocker fitur demo penuh tetap ada meski server siap | Jadwalkan perbaikan existing: auth/401, lifecycle, harga nol, cancel, stok, refresh katalog, entry panel | Regresi bisnis/otorisasi; jangan mempersempit scope | Environment dan uji terisolasi | Persetujuan per kelompok perbaikan; bukan implementasi Stage4B.1 |

## 10. Prioritas P0–P3

| Prioritas | Temuan | Gerbang |
| --- | --- | --- |
| P0 — penghalang demo | E01 autoloader; E02 environment/key; E03 database/grants/data belum terbukti; E04 launcher salah; E05 kesiapan Android belum terbukti | Tidak menjalankan demo sampai prasyarat dipenuhi. E03/E05 adalah gerbang verifikasi, bukan klaim database/SDK pasti rusak |
| P1 — sebelum uji integrasi | E06 isolasi target/test; E07 privilege; E08 driver; E09 URL; E10 lifecycle/mail; E11 storage | Harus selaras sebelum pengujian terhubung dan klaim demo lengkap |
| P1 — kendali start | E12 hook/scheduler | Persiapan dan start harus dipisahkan; start tidak menjalankan provisioning |
| P1 — scope demo penuh | E15, mengikuti rincian Stage4A.3 | Kesiapan environment tidak menutup blocker fitur existing |
| P2 — sebelum rehearsal | E13 HTTP debug, bind dan bukti akses; E14 panduan/task | Scope jaringan jelas, perangkat tunggal, data sintetis dan panduan konsisten |
| P3 — opsional | Penyempurnaan pesan error, penamaan launch profile, ringkasan status nonrahasia | Tidak mengganti prasyarat P0/P1; semua penulisan tetap memerlukan tahap implementasi |

## 11. Urutan implementasi

Urutan berikut bukan izin eksekusi.

1. Tempatkan laporan di docs workspace integrasi melalui sesi dengan izin tulis yang tepat; jangan mengubah source.
2. Setujui target schema/akun, seluruh scope existing dan mekanisme secret; selesaikan blocker desain secret executor terdahulu.
3. Verifikasi toolchain/runtime yang dipilih dan kebutuhan aset/dependency. Setujui instalasi/persiapan secara terpisah, termasuk review Composer hook; jangan menjalankan setup massal.
4. Lakukan preflight MySQL baru hanya setelah izin koneksi; berhenti jika target sudah ada/ambigu. Provisioning, migration dan grant runtime masing-masing mengikuti persetujuan serta urutan tabel/grant yang benar.
5. Siapkan environment/APP_KEY, driver, APP_URL, mail, storage/link dan data demo sintetis pada fase berizin. Jangan menyalin credential atau proof dari sumber asli.
6. Perbaiki isolasi test dan alur fitur existing yang disetujui, dengan seluruh guard/worker/fixture konsisten. Akun test tidak dipakai server demo.
7. Implementasikan preflight dan dua entry start terpisah; review statis bahwa tidak ada provisioning, install, delete, kill atau cetak secret.
8. Setelah izin menjalankan aplikasi, start backend, verifikasi boot/koneksi/URL, kemudian Flutter emulator. Jalankan pengujian terisolasi yang disetujui dan rehearsal seluruh scope.

## 12. Daftar perubahan yang memerlukan persetujuan

- Penulisan launcher dan perubahan script/task/panduan kandidat.
- Pembuatan/perubahan environment, APP_KEY, APP_URL, driver, mail dan secret handling.
- Instalasi Composer/dependency/aset, npm bila memang diperlukan, serta keputusan hook.
- Koneksi MySQL baru; pembuatan schema/akun/grant; migration; data demo/seeder masing-masing bukan efek start.
- Pembuatan storage link dan perubahan permission/upload/security.
- Konfigurasi mesin Android, AVD, SDK/Gradle/dependency cache, build dan run Flutter.
- Start server PHP/Laravel dan pengujian HTTP/aplikasi; Artisan hanya setelah izin baru.
- Perbaikan source/target test dan setiap eksekusi test, terutama fresh/rollback/reset/destructive testing.
- Perubahan source fitur existing sesuai E15. Tidak termasuk pemindahan fitur panel atau modul baru.
- Firewall, bind LAN, penghentian proses dan penghapusan file tidak dimasukkan dalam rancangan launcher aman; jangan dianggap disetujui oleh izin launcher.

## 13. Hal yang belum terverifikasi

- Status MySQL sekarang, listener, instance/schema/grant/akun/data target, autentikasi dan isolasi efektif.
- Versi/ekstensi PHP kini, konfigurasi process environment, APP_KEY, secret store, konfigurasi cached lain dan PHP HTTP.
- Flutter/Dart/Java/Android SDK/AVD aktual, kompatibilitas plugin/Gradle, dependency/cache lengkap, lisensi, perangkat/emulator aktif dan build.
- Port 8000/8081 yang sedang digunakan dan identitas proses. Tidak menghentikan/mengubah proses mana pun.
- Route hasil bootstrap, paket vendor, aset Filament/Livewire, Vite yang benar-benar diperlukan dan render panel.
- Keterjangkauan HTTP/debug merged manifest, generated asset/reset URL, cookie/CSRF, mail delivery, permission storage dan batas upload.
- Payment proof authorization/streaming, transaksi/concurrency, hak per tabel, error sanitization, lifecycle dan seluruh skenario bisnis runtime.

### Verifikasi integritas dan batas audit

Baseline dibuat sebelum pembacaan mendalam, lalu pembandingan SHA-256 sebelum penyusunan laporan menghasilkan **550 file dan digest agregat sama**:

`58169E3297821C89A5B86463678DC9788C83B910CE28C4C20A638749658C384E`

Metode: urutkan path penuh, hash tiap file SHA-256, gabungkan `relative-path|hash` dengan newline LF lalu hash UTF-8 hasil gabungan. Traversal mencakup file kandidat yang lolos filter; mengecualikan .git, vendor, node_modules, build, .dart_tool, storage, uploads, .gradle; mengecualikan .env*, SQL, SQLite/DB, PNG/JPG/JPEG/WebP/PDF/ZIP serta key/certificate/keystore tertentu. Hash tidak dipakai untuk membaca atau membuktikan isi credential. Nomor file berbeda dari audit lama karena cakupan filter berbeda; digest tidak dibandingkan lintas metode.

Tidak ada source/config/script/dokumen lama yang ditulis oleh operasi audit. Cakupan hash bukan seluruh disk atau seluruh 812 file pada laporan terdahulu; file yang dikecualikan, perubahan bersamaan oleh proses lain, Git state, datadir MySQL dan sumber asli tidak dijamin oleh snapshot ini. Tidak melakukan operasi Git, termasuk status, sehingga tidak mengklaim status repository bersih.

Perintah yang digunakan hanya enumerasi metadata, pembacaan source/config nonrahasia/dokumen, pencarian teks, Get-Command dan Get-FileHash. rg tidak tersedia; pencarian memakai PowerShell. Tidak ada Composer/npm/Artisan/migration/seeder/test/Flutter build/run/pub get; tidak ada PHP runtime, Dart, Java, Gradle, ADB, database connection, HTTP probe, perubahan service/firewall/port atau credential retrieval. Wrapper dan script aplikasi hanya dibaca. Tidak membaca proof, log, SQL dump, credential tersimpan, isi .env* atau file data MySQL.

Satu-satunya file baru dari pekerjaan ini adalah laporan pada lokasi aktual yang dinyatakan di pembuka. Verifikasi setelah penulisan menemukan tepat 14 bagian utama, nol kecocokan pola assignment secret/URI bercredential/private key/token signature yang diperiksa, serta 550 file kandidat dengan digest agregat identik baseline di atas. Pemeriksaan pola merupakan pelengkap review isi, bukan pembuktian universal tidak adanya semua bentuk secret. Folder docs keluaran hanya memuat laporan ini; path laporan pada workspace integrasi masih tidak ada karena batas izin tulis. Tidak membuat snapshot/helper/script tambahan di disk. Laporan hanya memuat nama variabel rahasia, referensi kode dan desain nonrahasia; tidak memuat nilai password, token, APP_KEY, private key atau bukti pembayaran.

## 14. Kesimpulan dan gerbang persetujuan

Konfigurasi dasar Flutter–Laravel sudah searah target, namun environment kandidat dan launcher belum siap. Database integrasi tidak boleh diasumsikan sudah ada, root bukan akun aplikasi, SQLite bukan fallback demo, dan script legacy tidak boleh digunakan sebagai jalan pintas.

**Gerbang berikutnya adalah persetujuan eksplisit atas kelompok implementasi yang dipilih**, setelah laporan ditinjau: dependency/toolchain, secret/environment, database terisolasi, storage/URL/mail, perbaikan existing, dan launcher start-only. Persetujuan satu kelompok tidak otomatis mengizinkan kelompok lain, destructive testing atau perluasan jaringan.

Audit selesai pada penyusunan dan verifikasi laporan. **STOP: tidak membuat launcher, mengubah source/config/.env, memasang dependency, menjalankan aplikasi atau melakukan provisioning.**
