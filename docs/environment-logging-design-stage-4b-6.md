# Campnesia UAS — Stage 4B.6: Environment & Logging Design

Tanggal: 23 November 2026, Asia/Jakarta. Workspace aktif: `C:\hehe\campnesia\integration-workspace`.

## 1. Ringkasan dan dasar bukti

**Desain demo yang direkomendasikan: `.env` lokal terlindungi, APP_DEBUG=false, MySQL dengan akun runtime khusus, session/cache file, queue sync, storage private, serta log lokal dengan metadata terbatas. Reset password menggunakan mail catcher lokal yang disetujui, bukan mailer log.** Semua ini rancangan; belum diterapkan atau dinyatakan aman secara runtime.

Stage 4B.3 dipakai untuk hasil ignore/tracking, fallback konfigurasi, config cache dan inventaris exception reporting. Stage 4B.4 dipakai untuk blocker ownership Git. Stage 4B.5 dipakai untuk risiko ACL parent dan desain akses minimum. Tidak mengulang audit Git, ACL, history atau pemindaian seluruh repository.

Pemeriksaan tambahan dibatasi pada template yang diizinkan, delapan file config Laravel, bootstrap exception formatting, notification/controller/view reset dan tiga halaman panel pelapor exception. Nilai sensitif template hanya diklasifikasikan kosong/nonkosong, tidak ditampilkan. Secret aktual, `.env`, log, session payload dan payment proof tidak dibaca.

Label dalam laporan:

- **TERVERIFIKASI STATIS:** source/template atau metadata dibaca pada tahap ini.
- **BUKTI TAHAP SEBELUMNYA:** hasil laporan yang dibaca kembali, tanpa pemeriksaan ulang langsung.
- **RANCANGAN:** rekomendasi yang belum diterapkan.
- **BELUM TERVERIFIKASI:** memerlukan akses/eksekusi di luar izin tahap ini.

Metadata terkini: `backend/.env`, `.env.testing`, `bootstrap/cache/config.php` dan `vendor/autoload.php` tidak ada. Laporan ini semula belum ada. Tidak membuat file environment atau dependency.

## 2. Inventaris pemeriksaan dan konfigurasi demo

| Sumber | Status dan temuan relevan |
|---|---|
| `backend/.env.example` | TERVERIFIKASI STATIS: field APP_KEY, DB_USERNAME, DB_PASSWORD, DB_URL masih placeholder kosong. Parameter nonrahasia dibandingkan dengan rancangan tanpa mencetak isi template |
| `backend/config/app.php` | APP_ENV, APP_DEBUG, APP_KEY dan APP_TIMEZONE memakai env; AES-256-CBC dan previous keys tersedia |
| `backend/config/database.php` | Default SQLite; MySQL mempunyai fallback username administratif, DB_URL dan DB_SOCKET |
| `backend/config/session.php` | Default database; driver file, lifetime, cookie, encryption dan lokasi session tersedia |
| `backend/config/cache.php` | CACHE_STORE default database; file data/locks tersedia |
| `backend/config/queue.php` | Default database; sync tersedia; batching dan failed-job storage tetap dikonfigurasi terpisah |
| `backend/config/filesystems.php` | Disk local private/public terpisah; public URL berasal dari APP_URL |
| `backend/config/logging.php` | Stack/single, daily, stderr dan channel eksternal tersedia; default level debug; replace_placeholders aktif pada beberapa handler |
| `backend/config/mail.php` | Default log; SMTP/MAIL_URL/host/port dan credential reference tersedia |
| `backend/bootstrap/app.php` | Pemilihan format JSON exception; tidak menjadi bukti redaction |
| Notification/controller/view reset dan halaman panel terkait | Jalur URL reset, email render, transport exception, response cache/referrer dan report() ditelusuri statis; tidak menggunakan token aktual |
| `backend/composer.json` dan lock | BUKTI TAHAP SEBELUMNYA: requirement Laravel ^13.17, lock Framework v13.40.0/phpdotenv v5.8.0; scripts setup/hook mempunyai efek samping. Tidak membaca ulang atau menjalankan Composer |

Nama konfigurasi di bawah didukung source kandidat. Versi lock tidak membuktikan dependency terpasang; vendor belum tersedia. Kolom rancangan bukan isi `.env` aktual.

| Variable | Rancangan demo | Temuan/risiko |
|---|---|---|
| APP_ENV | local | Template sesuai; bukan jaminan APP_DEBUG aman |
| APP_DEBUG | false | Template belum sesuai. app.php:42 membacanya; jangan menyalakan detail exception saat presentasi |
| APP_KEY | Stabil per environment, disimpan privat di `.env` lokal | Placeholder kosong; tidak dibuat/dicetak. Jangan regenerasi setiap start; rotasi perlu penilaian sesi/enkripsi dan persetujuan |
| APP_TIMEZONE | Asia/Jakarta | app.php:68 dan template sesuai. Timestamp log harus mempunyai offset/zone yang jelas |
| APP_URL | `http://10.0.2.2:8000` untuk URL gambar/reset yang dibuka emulator | Canonical URL berbeda dari akses panel laptop `http://127.0.0.1:8000/admin`. Generated URL panel/Livewire dan browser pembuka email masih perlu verifikasi |
| DB_CONNECTION | mysql | Template sesuai; fallback source SQLite tetap ada |
| DB_HOST / DB_PORT | 127.0.0.1 / 3306 | Template sesuai. Bukan host emulator dan bukan bukti MySQL aktif |
| DB_DATABASE | campnesia_integration | Template sesuai rancangan; bukan izin membuat database |
| DB_USERNAME | campnesia_app | Template belum menetapkan akun khusus ini; jangan memakai fallback root |
| DB_PASSWORD | Hanya di `.env` lokal yang terlindungi; tidak di template/source/argv/log | Tidak membuat atau membaca nilai aktual |
| DB_URL / DB_SOCKET | Kosong/tidak dipakai | URL/socket dapat mengalihkan koneksi. Jangan menggunakan URI bercredential atau fallback alternatif saat gagal |
| DB_CHARSET / DB_COLLATION | utf8mb4 / utf8mb4_unicode_ci | Nama tersedia di database.php:56-57; tidak mengubah server/schema pada audit |
| SESSION_DRIVER | file | Template sesuai; path framework/sessions perlu ACL dan write access terkontrol |
| SESSION_LIFETIME / ENCRYPT | 120 / false sesuai template untuk awal demo | File sesi tetap sensitif. Enkripsi sesi bila nanti dipilih tidak menggantikan ACL dan membutuhkan key stabil |
| SESSION_DOMAIN / PATH | Domain tidak diset/host-only; `/` | Hindari cookie domain emulator dipaksakan ke panel laptop |
| SESSION_SECURE_COOKIE / HTTP_ONLY / SAME_SITE | false untuk HTTP lokal; true; lax | Batas demo lokal, bukan kebijakan deployment internet. Tidak mematikan CSRF |
| CACHE_STORE | file | Nama yang benar pada source ini; template sesuai. Data/lock cache bukan data publik |
| QUEUE_CONNECTION | sync | Template sesuai; jangan menyalakan worker/scheduler otomatis |
| FILESYSTEM_DISK | local | Template sesuai; root disk local app/private. Gambar produk public tetap disk terpisah |
| APP_MAINTENANCE_DRIVER | file | Pertahankan agar tidak tergantung cache database |
| LOG_CHANNEL / LOG_LEVEL | daily / warning | Rekomendasi memakai channel yang sudah ada; template saat ini belum sesuai. Ini pembatas volume, bukan redaction |
| LOG_DAILY_DAYS | 3 sebagai usulan retensi log demo | Config daily mendukungnya, default source 14. Perilaku rotasi/pembersihan perlu diuji; tidak menjamin semua arsip/backup terhapus setelah tiga hari |
| MAIL_MAILER | smtp ke catcher lokal khusus demo | Template belum sesuai; port/UI/service harus disepakati. Jangan fallback ke log atau SMTP produksi |

Database testing tetap direncanakan `campnesia_integration_testing` dengan identitas terpisah. Tidak membuat `.env.testing`, mengubah phpunit/worker atau menyatakan test sudah terisolasi. Cakupan lifecycle pelanggan dan semua fitur lifestyle panel tetap dipertahankan; meniadakan logging token bukan alasan membuang fitur reset password.

## 3. Pemuatan environment, fallback dan config cache

BUKTI TAHAP SEBELUMNYA: bootstrap konsisten dengan struktur Laravel, dan pencarian Stage 4B.3 pada 165 file PHP tidak menemukan akses env langsung di luar config pada area yang dipindai. Hasil itu tidak diperluas menjadi klaim seluruh vendor/generated code bebas akses environment. Tidak ada pemindaian ulang menyeluruh.

Konfigurasi efektif dapat berbeda dari template karena environment proses/server, file environment khusus, config cache atau koneksi eksplisit. Default MySQL dapat memakai akun administratif; default driver dapat jatuh ke SQLite. Rancangan preflight mendatang harus menolak driver/target/akun yang berbeda dari allowlist dan tidak mencoba root, database lama, URL atau socket alternatif. Audit tidak membaca environment Windows atau menjalankan bootstrap untuk memeriksa nilainya.

RANCANGAN: **jangan menggunakan config cache untuk demo lokal ini.** Config cache berisi hasil resolusi konfigurasi dan dapat menyimpan DB credential/APP_KEY; tidak cukup mengatakan secret hanya ada di `.env` bila cache itu kemudian dibuat. Default config.php belum ada, tetapi custom APP_CONFIG_CACHE atau file di luar path default belum diperiksa. Jika cache tak terencana ditemukan nanti, hentikan persiapan dan review; jangan membaca, menyalin atau menghapusnya otomatis.

Cache konfigurasi berbeda dari CACHE_STORE=file. Memilih cache file untuk rate limiter/data aplikasi tidak membuat config cache dan tidak menjamin data cache aman. Keduanya memerlukan aturan penyimpanan/backup sendiri. Kode aplikasi menggunakan config(), env() dibatasi di file config; konsistensi ini perlu dipertahankan pada perubahan berikutnya.

BUKTI TAHAP SEBELUMNYA: composer setup/hook dapat menyalin template, menghasilkan key, migration dan install/build. Jangan memakai setup/dev/test script umum sebagai cara sederhana menyiapkan environment atau log. Tidak ada script/hook dijalankan pada tahap ini.

## 4. Desain logging dan exception reporting

### Temuan statis

Logging config menyediakan log file lokal di storage/logs, beberapa handler dengan replace_placeholders, stderr/errorlog, serta Slack/Papertrail. **replace_placeholders melakukan substitusi context; bukan penyamaran secret.** Default level debug dan stack dapat memperluas data/tujuan output. Channel emergency/fallback juga perlu masuk review; memilih daily saja tidak membuktikan semua kegagalan memakai satu sink.

APP_DEBUG=false membatasi detail response, tetapi exception tetap dapat dilaporkan. Pemilihan JSON pada bootstrap:19 hanya menentukan format. Tidak ada bukti bahwa seluruh message, exception chain, SQL/bindings atau context request sudah disanitasi.

Jalur report() yang diperiksa ulang: Dashboard.php:46,53,104; PaymentSettings.php:54,69; WorkspaceTablePage.php:97,107; PasswordResetController.php:32. Dua call site tambahan dalam workspace.blade.php:43,203 berasal dari inventaris Stage 4B.3, tidak dibaca ulang pada tahap ini. Keberadaan report() adalah jalur risiko, bukan bukti credential telah masuk log. Pencarian terbatas pada file yang diperiksa tidak menemukan referensi getMessage() di sana; bukan jaminan seluruh response/UI/framework bebas exception mentah.

### Kontrak log yang direkomendasikan, belum diimplementasikan

| Boleh dicatat | Tidak boleh dicatat |
|---|---|
| Timestamp dengan offset, level, component, event code tetap, outcome, correlation ID nonsecret | APP_KEY/previous key, password DB/SMTP/pengguna, token autentikasi/reset, cookie/authorization header |
| Kategori error seperti koneksi gagal atau pengiriman gagal, tanpa detail credential | Connection URI/string, konfigurasi/env dump, SQL bindings, raw request/response body |
| Nama route/pola tetap yang tidak memuat token, status HTTP | URL reset lengkap, query email/token, referrer sensitif, nama/path file unggahan pribadi |
| Metadata operasional minimum tanpa identitas pelanggan | Payload sesi/cache/job, isi email/inbox, proof pembayaran atau data pribadi |

Gunakan allowlist event/context sebagai aturan utama; regex redaction hanya lapisan tambahan. Hindari memasukkan exception object utuh ke logger lalu berasumsi key bernama password saja sudah cukup. String bebas, nested context, exception chain dan transport/SQL error bisa membawa data tanpa nama key yang mudah dikenali.

Pada implementasi berizin, review jalur report/render global dan caller terpilih sehingga exception sensitif menghasilkan event aman, tetap mempertahankan pemberitahuan kegagalan. Jangan mematikan semua pelaporan error sebagai solusi. Bentuk hook/processor Laravel/Monolog yang dipilih perlu dicocokkan dengan dependency terpasang dan diuji; tidak membuat processor, mengubah bootstrap atau mengganti report() sekarang.

Rancangan tujuan output: log lokal daily dengan ACL terbatas, level warning, retensi pendek yang disetujui. Jangan aktifkan sink eksternal, stdout/stderr mentah, query tracing atau telemetry untuk demo tanpa review. Log akses server, PHP error log, terminal launcher dan crash dump berada di luar jaminan LOG_CHANNEL; semuanya perlu pemeriksaan terpisah. Jangan menampilkan exception mentah untuk membantu diagnosis di depan pengguna.

## 5. Mailer dan jalur token reset

TERVERIFIKASI STATIS: notification membangun URL dari APP_URL dan route password.reset (ResetCustomerPassword.php:27-30); mail view merender URL itu (:8). Ini isi email yang memang perlu diterima pemilik akun sintetis, tetapi tidak boleh menjadi log/status umum. Tidak ada token nyata digunakan pada audit.

PasswordResetController menangkap transport exception lalu report() (:31-32), sementara respons forgot tetap 202 generik. Maka **202 bukan bukti email terkirim** dan report transport merupakan jalur yang perlu sanitasi. Response form/reset memasang Cache-Control dan Referrer-Policy (:43,70), tetapi header itu tidak menghapus token dari access log, inbox catcher atau browser history.

RANCANGAN demo:

1. Pilih catcher SMTP lokal yang hanya berisi email sintetis. Tetapkan host/port/UI yang disetujui, tanpa forwarding ke inbox nyata. Bila catcher tidak memakai autentikasi, jangan menambahkan SMTP secret yang tidak diperlukan; bila memerlukannya, perlakukan sebagai secret `.env` terpisah dari DB.
2. MAIL_URL tetap tidak dipakai agar tidak mengalihkan transport atau menyimpan credential dalam URL. Jangan memakai failover yang kembali ke log; transport gagal menghasilkan status operasional aman, bukan cetakan email/link.
3. Pastikan browser pembuka tautan cocok dengan APP_URL: 10.0.2.2 adalah pilihan untuk emulator, bukan alamat laptop universal. UI catcher/tautan pada laptop dan URL absolut panel masih memerlukan keputusan/validasi. Jangan menyelesaikannya dengan menyalin token ke terminal/chat.
4. Redaksi pola route reset pada access log dan review request/exception reporting sebelum jalur reset dijalankan. Jangan mencatat URL token atau query email. Browser history/catcher merupakan salinan sensitif yang perlu akses/retensi terkontrol, walaupun bukan Laravel log.
5. Rencanakan pembersihan email/session demo setelah rehearsal melalui tindakan terpisah yang berizin, bukan penghapusan otomatis pada audit/start. Tidak menjanjikan token lenyap dari semua salinan hanya karena sudah kedaluwarsa.

Pemilihan SMTP saja tidak menyelesaikan integrasi UI forgot/reset Flutter yang dicatat tahap terdahulu. Fitur tetap dalam scope, tetapi keberhasilan flow end-to-end belum diverifikasi.

## 6. SESSION, CACHE, QUEUE dan FILESYSTEM

Session file memerlukan akses tulis terkontrol pada framework/sessions. Payload tetap sensitif walaupun SESSION_ENCRYPT=false sesuai template. Enkripsi cookie dan layanan enkripsi membutuhkan APP_KEY stabil; jangan menganggap pemilihan file menghilangkan kebutuhan key atau cleanup lifecycle database yang sudah ditemukan tahap terdahulu.

Cache file memakai framework/cache/data dan locks. Jangan menyimpan secret/reset token secara sengaja di cache sebagai workaround konfigurasi. Rancangan privilege runtime tidak otomatis memerlukan tabel cache ketika driver file benar-benar efektif.

Queue sync menghindari kebutuhan worker/database queue untuk alur demo yang dipilih. Namun queue.php masih menyediakan job_batches dan failed_jobs dengan default penyimpanan database. Karena jalur itu belum diuji, jangan mengklaim sync menonaktifkan semua write/log job. Batch/worker/failed-job path yang belum direview tidak diaktifkan dan tidak dijadikan alasan menambah privilege runtime. Pemilihan QUEUE_FAILED_DRIVER alternatif harus direview terhadap parsing dotenv/framework; tidak mengasumsikan menulis kata null selalu menghasilkan nama driver string yang dimaksud.

Disk local berakar di storage/app/private; public disk di storage/app/public. Bukti pembayaran private dan public image tidak boleh disatukan. `.env`, backup config dan log tidak boleh diletakkan pada disk public atau private upload; root backend adalah lokasi file environment. Web root yang direncanakan hanya backend/public. Ignore maupun ACL tidak membuktikan private-file route atau document root aktual aman; belum ada request HTTP dilakukan.

## 7. Backup, public dan artefak build

| Permukaan | Kebijakan rancangan dan batas verifikasi |
|---|---|
| `.env` / backup editor | Stage 4B.3 menemukan ignore backup nama bebas belum menyeluruh. Hindari temp/backup plaintext di repo. Tidak mengubah ignore atau membaca file backup |
| Permission lokal | Stage 4B.5 menemukan akses parent luas. Implementasi ACL terkontrol diperlukan sebelum secret diisi; identitas runtime/Codex sama tidak dapat diisolasi hanya dengan ACL |
| Backup source | Kecualikan environment, cache konfigurasi, log, sesi, email demo dan private uploads. Jangan membuat ZIP backend yang membawa semua file tersembunyi |
| Backup secret bila diperlukan | Terpisah, terenkripsi dengan mekanisme yang disetujui, akses/retensi/pemulihan terbatas. Tidak menghidupkan kembali DPAPI/Credential Manager yang tidak dipilih |
| Public/static serving | Jangan sajikan workspace/backend root atau symlink ke secret. Bukti path `.env` tidak ada sebelumnya bukan bukti server menolak akses |
| Vite/frontend | Jangan memasukkan secret ke VITE_* atau dart-define, source Flutter, asset, HTML, sourcemap atau bundle. Variable publik seperti nama aplikasi/API URL boleh nonsecret saja |
| Build/generated output | Stage 4B.3 tidak melakukan content scan seluruh bundle/archive/generated; keberadaan ignore build tidak mencegah secret terpaket. Manifest asset yang diperiksa saat itu tidak mendeklarasikan `.env`, tetapi artefak aktual belum dibuktikan aman |
| CI/cloud/editor sync | Tidak diperiksa. Jangan mengunggah log/config cache/environment ke layanan eksternal sebagai attachment debugging |

Tidak membuka log/cache/bundle/archive untuk mencari secret. Tidak mengklaim semua output build atau backup bebas secret berdasarkan nama file dan aturan ignore saja.

## 8. Risiko belum terselesaikan dan prasyarat implementasi

| Prioritas | Risiko/status | Gerbang berikutnya |
|---|---|---|
| P0 | Tracking/history belum terverifikasi; Stage 4B.4 Git ditolak ownership | Selesaikan konteks ownership yang sah sesuai keputusan pengguna lalu ulang audit Git read-only; tanpa trust bypass otomatis |
| P0 | Permission parent luas; desain Stage 4B.5 belum diterapkan | Sepakati identitas, ACL dan recovery, lalu verifikasi sebelum pengisian secret |
| P1 | Template debug/account/log/mail belum sesuai rekomendasi | Perubahan konfigurasi hanya setelah persetujuan; tidak menyalin template dan langsung menjalankan setup |
| P1 | Log/exception/access log dapat menyimpan secret/reset URL | Review sanitasi global/caller/sink dan uji dengan data sintetis berizin sebelum runtime |
| P1 | Config cache/override dapat mengalihkan target atau menyalin secret | Kebijakan tanpa config cache lokal; preflight aman tanpa env dump; custom path belum diketahui |
| P1 | SMTP catcher/APP_URL/browser pembuka belum dipilih dan diuji | Sepakati transport/UI/URL, validasi delivery dan jalur token tanpa mencetak link |
| P1 | Queue auxiliary paths dan private storage runtime belum dibuktikan | Jangan aktifkan worker/batch/failed-job path atau membuka storage lebih luas sebagai workaround |
| P2 | Backup/build/generated/external sync belum diperiksa menyeluruh | Tetapkan exclusion/retensi dan review artefak nonsecret setelah izin, bukan menyatakan aman sekarang |

Belum terverifikasi: dependency yang terpasang, konfigurasi efektif/override proses, grant/identitas/instance MySQL, ACL effective access, HTTP/debug response nyata, email delivery, redaction exception, rotation/retention, backup/restore dan artefak build. Tidak ada bukti kebocoran aktual disimpulkan dari risiko ini; log dan secret tidak dibaca.

Urutan yang direkomendasikan: selesaikan keputusan Git/permission terdahulu; setujui konfigurasi nonrahasia dan kebijakan log/mail; review implementasi sanitasi beserta sink server/launcher; baru siapkan `.env` privat setelah izin; lakukan persiapan dependency/provisioning/runtime serta pengujian sintetis dalam tahap terpisah yang disetujui. Jangan menjalankan test lama atau memberi root hanya untuk mengatasi blocker.

## 9. Referensi dan penutupan

Laporan lokal yang dibaca: `docs/environment-local-env-security-audit-stage-4b-3.md` bagian pemuatan environment/risiko, `docs/git-ownership-audit-stage-4b-4.md` bagian hasil, `docs/local-folder-permission-design-stage-4b-5.md` bagian temuan/keterbatasan. Temuan historical tetap diberi label, tidak diperlakukan sebagai pengujian ulang berhasil.

Dokumentasi primer Laravel 13 yang diperiksa untuk konteks desain:

- [Configuration](https://laravel.com/framework/docs/13.x/configuration): sumber environment, override dan config cache.
- [Logging](https://laravel.com/framework/docs/13.x/logging): channel dan pilihan logging.
- [Error Handling](https://laravel.com/framework/docs/13.x/errors): pemisahan pelaporan dan rendering exception.

Dokumentasi bukan bukti implementasi/vendor lokal sudah diuji. Tidak ada source/config ditulis, `.env` aktual/secret dibaca, Git/ACL/owner/environment Windows diubah, atau Composer/Artisan/npm/aplikasi/database/test dijalankan. Hanya laporan ini dibuat sesuai izin.

**STOP — Stage 4B.6 selesai sebagai audit/desain statis. Risiko di atas masih terbuka; implementasi dan pengujian menunggu persetujuan eksplisit pengguna.**
