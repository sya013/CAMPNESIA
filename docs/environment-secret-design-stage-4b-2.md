# Campnesia UAS — Stage 4B.2: Final Environment & Secret Handling Design Audit

Tanggal: 23 November 2026, Asia/Jakarta. Workspace: `C:\hehe\campnesia\integration-workspace`.

Audit statis. Izin tulis terbatas pada salinan laporan Stage 4B.1 dan laporan ini sebagaimana diminta pengguna. Tidak ada implementasi environment, helper, launcher, provisioning atau perubahan source.

## 1. Ringkasan hasil dan tingkat kepastian

**Putusan: desain final yang direkomendasikan sudah dapat direview; environment belum dinyatakan siap dijalankan.** Pilih penyimpanan secret DPAPI CurrentUser pada file lokal dengan atomic create-new, dikombinasikan dengan injection environment khusus child process. Ini rekomendasi desain yang masih memerlukan persetujuan sebelum implementasi, bukan secret store yang sudah aktif.

Seluruh lifestyle existing tetap dalam cakupan: katalog/rental, rekomendasi/checklist existing, cart/checkout, pembayaran/riwayat, profil/reset/anonymization pelanggan; dashboard, kategori/produk/stok, verifikasi pembayaran, favorit, tugas, kontak, inbox, pengguna dan pengaturan usaha pada panel Laravel. Pembagian Flutter pelanggan dan Laravel admin/staff dipertahankan. Tidak membuat modul baru atau memindahkan panel ke Flutter. Matriks runtime menggunakan keseluruhan Stage 4A.3, bukan D0 rental terbatas Stage 4A.2.

| Label | Arti dalam laporan |
|---|---|
| TERVERIFIKASI STATIS | Dibaca dari source/config/dokumen atau metadata filesystem pada sesi ini; bukan keberhasilan aplikasi |
| RANCANGAN | Pilihan dan kontrak implementasi yang direkomendasikan; belum dibuat/dijalankan |
| BELUM TERVERIFIKASI | Memerlukan eksekusi, koneksi database, pengujian keamanan atau pemeriksaan mesin yang tidak dilakukan |
| PERLU PERSETUJUAN | Tindakan tahap berikutnya yang belum diizinkan oleh audit ini |

### Workspace dan laporan sebelumnya

- TERVERIFIKASI STATIS: direktori aktif tepat sesuai workspace. Terminal dan pembacaan file berfungsi.
- Laporan `docs/environment-launcher-audit-stage-4b-1.md` semula belum ada. Sumber alternatif yang diberikan dapat dibaca dan disalin dengan `File.Copy(..., overwrite: false)`. Tidak menimpa laporan lama.
- Sumber: `C:\Users\maulv\Documents\Codex\2026-11-23\new-chat-4\docs\environment-launcher-audit-stage-4b-1.md`.
- SHA-256 sumber dan salinan sama: `767704c8a369f7f9954423b5d1a77d7a74df01ef3bc846836b3f06d09c243b15`. Tidak ada perbedaan isi. Pernyataan keterbatasan writable roots di dalam Stage 4B.1 adalah riwayat sesi sebelumnya; tidak mengedit isi tersebut untuk menyesuaikan sesi sekarang.
- `rg` tidak tersedia. Error terminal: `The term 'rg' is not recognized as a name of a cmdlet, function, script file, or executable program.` Dilanjutkan dengan cmdlet baca PowerShell; ini bukan kegagalan inisialisasi lingkungan dan tidak memerlukan perubahan izin.

### Dasar audit

Dokumen Stage 3D, 4A, 4A.1, 4A.2, 4A.3 dan 4B.1 dibaca pada bagian relevan. Kesimpulan audit migration/fitur terdahulu digunakan sebagai bukti dokumenter, bukan klaim seluruh source telah diaudit ulang. File yang diperiksa langsung mencakup seluruh sembilan file konfigurasi yang diminta, konfigurasi URL Flutter, launcher PowerShell existing, manifest/network XML debug, bootstrap/routes Laravel, notification/controller reset, payment controller/service, serta guard TestCase. Rujukan `path:baris` relatif terhadap workspace.

Metadata saat audit: `backend/.env`, `.env.testing`, `vendor/autoload.php`, `bootstrap/cache/config.php` dan `frontend/android/local.properties` tidak tersedia. Hanya metadata keberadaan diperiksa; tidak membaca `.env` atau file kredensial. Template `.env.example` boleh dibaca dan bukan konfigurasi efektif.

## 2. Environment variable matrix

Semua nilai di bawah adalah **RANCANGAN**, sedangkan kolom bukti menyatakan konfigurasi source yang **TERVERIFIKASI STATIS**. Tidak ada secret aktual dibuat, dibaca atau disertakan.

| Variable/kontrak | Demo lokal yang direkomendasikan | Sumber dan implikasi |
|---|---|---|
| APP_ENV | `local` | Template:3; app.php:29 default production. Set eksplisit pada proses PHP |
| APP_DEBUG | `false` untuk rehearsal/presentasi | Template:5 masih true, app.php:42 membacanya. Debug error berisiko memaparkan konfigurasi; true hanya sesi debugging yang disetujui terpisah |
| APP_KEY | Secret stabil milik instance demo, DPAPI lalu injection | Template:4 kosong; app.php:98-105 AES-256-CBC/key/previous keys. Format Laravel yang cocok dengan 32-byte key; jangan menghasilkan setiap start atau menggantinya otomatis. Pembuatan/rotasi perlu izin |
| APP_URL | `http://10.0.2.2:8000` | Template:6 memakai 127.0.0.1; app.php:55, filesystems.php:44 dan ResetCustomerPassword.php:27-31 memakainya. Pilihan mengutamakan gambar/link yang dibuka emulator |
| URL panel di laptop | `http://127.0.0.1:8000/admin` | Alamat akses browser laptop berbeda dari canonical APP_URL. URL absolut panel/Livewire yang dihasilkan perlu diuji; jangan anggap 10.0.2.2 dapat dipakai browser laptop |
| APP_TIMEZONE/locale | `Asia/Jakarta`, `id` | app.php:68,81; template:7-9 |
| APP_MAINTENANCE_DRIVER | `file` | Template:11, app.php:122; jangan jatuh ke cache database |
| DB_CONNECTION | `mysql` | database.php:20 default sqlite; template:12 sudah mysql |
| DB_HOST / DB_PORT | `127.0.0.1` / `3306`, TCP dari PHP laptop | database.php:50-51; bukan IP emulator |
| DB_DATABASE | `campnesia_integration` | Template:15; hanya test terisolasi boleh memilih `campnesia_integration_testing` |
| DB_URL | Tidak diisi; tolak nilai nonkosong | database.php:49 menyediakan URL override; jangan biarkan mengalihkan target/credential |
| DB_SOCKET | Kosong/tidak digunakan | database.php:55; preflight harus menolak socket agar koneksi tetap TCP |
| DB_USERNAME | `campnesia_app` runtime, `campnesia_migrate` proses migration, `campnesia_test` test | Template:16 kosong; database.php:53 fallback root. Wajib eksplisit; tidak pernah fallback akun administratif |
| DB_PASSWORD | Secret berbeda per akun, hanya injection proses sesuai peran | Template:17 kosong; jangan menganggap kosong berarti benar/aman atau mencoba password lain |
| DB_CHARSET / DB_COLLATION | `utf8mb4` / `utf8mb4_unicode_ci` | database.php:56-57; tetapkan eksplisit juga pada schema baru, tanpa mengubah default server |
| MYSQL_ATTR_SSL_CA | Path CA nonrahasia bila TLS tervalidasi dipakai | database.php:62-64 hanya meneruskan SSL CA. Ini belum membuktikan mode dan verifikasi identitas PDO; wajib ditinjau sebelum koneksi |
| SESSION_DRIVER | `file` | Template:19; session.php:21 fallback database. Path framework/sessions pada :63 perlu writable. Tidak menghapus kebutuhan SQL cleanup sessions |
| SESSION_LIFETIME / ENCRYPT | `120` / `false` sesuai template | session.php:35,50. Payload sesi di disk tetap sensitif dan perlu akses terbatas; APP_KEY tetap diperlukan enkripsi cookie |
| SESSION_DOMAIN / PATH | Tidak diset/domain host-only; `/` | session.php:146,159. Jangan menetapkan domain 10.0.2.2 untuk panel yang dibuka melalui 127.0.0.1 |
| SESSION_SECURE_COOKIE / HTTP_ONLY / SAME_SITE | `false` untuk HTTP lokal; `true`; `lax` | session.php:172,185,202. HTTP adalah batas demo lokal, bukan desain deployment publik |
| CACHE_STORE | `file` | Template:24; cache.php:18 fallback database. Data/lock pada framework/cache/data dan framework/cache/locks (:52-53) perlu writable |
| QUEUE_CONNECTION | `sync` | Template:25; queue.php:16 fallback database. Tidak menyalakan worker, scheduler atau batching otomatis |
| QUEUE_FAILED_DRIVER | `null` sebagai nilai string driver yang dipreservasi injector | queue.php:124 default database-uuids. Pastikan konfigurasi efektif membaca nama driver yang dimaksud, bukan null akibat parsing template. Jalur failed-job/batching belum diuji; tidak memberi hak jobs sebagai jalan pintas |
| FILESYSTEM_DISK | `local` | filesystems.php:16,35: storage/app/private. Bukti pembayaran eksplisit memilih disk local; mengubah default saja tidak mengubah caller tersebut |
| MAIL_MAILER | `smtp` ke mail catcher lokal khusus demo, setelah disetujui | Template:28/default mail.php:17 log. Log tidak mengirim email dan dapat menulis link reset sensitif; tidak dipilih untuk demo reset |
| MAIL_HOST / PORT | `127.0.0.1` / port catcher yang disepakati | mail.php:44-45; default port 2525 bukan bukti service ada. Transport/UI catcher perlu disiapkan terpisah |
| MAIL_SCHEME / MAIL_URL | Scheme sesuai catcher, URL kosong | mail.php:42-43; tolak URL override tak disetujui. Jangan fallback SMTP produksi atau mailer log |
| MAIL_USERNAME / PASSWORD | Tidak diperlukan bila catcher lokal memang tanpa autentikasi | Bila SMTP berautentikasi dipilih, secret SMTP terpisah melalui store/injection; tidak meminjam password DB |
| MAIL_FROM_ADDRESS / NAME | Alamat sintetis example.test dan CAMPNESIA | Template:29-30; bukan inbox eksternal nyata |
| LOG_LEVEL | `warning` untuk presentasi; log harus disanitasi | Template:33 debug. Level saja tidak menjamin secret tak masuk exception/log akses; butuh review jalur logging |
| CAMPNESIA_API_BASE_URL | `http://10.0.2.2:8000/api/v1/` | frontend/lib/config/api_config.dart:5-28; nonsecret dart-define dengan trailing slash |
| CAMPNESIA_DEMO | `false` untuk integrasi nyata | main.dart:24-26 memilih repository; jangan mengklaim demo repository sebagai koneksi Laravel |

Konfigurasi nonrahasia dapat kelak ditempatkan dalam manifest launcher yang direview. Desain utama tidak memerlukan secret di `.env`; environment child PHP memasoknya. Keberadaan `.env` atau config cache yang tak direncanakan di masa depan harus menghentikan preflight, bukan dibaca/dihapus otomatis. Config cache dapat menyimpan nilai hasil resolusi secret di disk; launcher tidak menjalankan config:cache atau config:clear. Tidak ada klaim precedence dotenv/framework sudah diuji tanpa dependency.

### URL, file pembayaran dan reset password

- APP_URL bukan alamat bind server. Bind Laravel direkomendasikan loopback `127.0.0.1:8000`; emulator mengakses melalui alias 10.0.2.2. Keterjangkauan aktual belum diuji. Jika bind loopback tidak bekerja pada emulator ini, berhenti untuk keputusan exposure; jangan otomatis pindah ke 0.0.0.0 atau mengubah firewall.
- Public disk adalah `storage/app/public`, URL berasal dari APP_URL. Link yang boleh direncanakan hanya `public/storage` menuju public disk (filesystems.php:77); pembuatannya tahap terpisah. Jangan menautkan seluruh storage atau private payment-proofs.
- PaymentService.php:52 menyimpan ke `payment-proofs` pada disk local/private. PaymentController.php:24-28 mensyaratkan admin, response private/no-store/nosniff; route web memakai auth. Hak baca bukti oleh staff tidak diasumsikan. Config local `serve=true` juga perlu diverifikasi terhadap route/framework efektif agar tidak menjadi jalur bypass; belum ada pengujian akses.
- Notification reset membangun URL web dari APP_URL; endpoint API forgot/reset sudah ada. Reset controller:35 mengembalikan 202 generik bahkan saat transport gagal, sehingga 202 bukan bukti email diterima. Controller:56-58 memperbarui password dan mencabut token/row sessions.
- Rekomendasi reset demo: catcher hanya menerima email sintetis; buka email/link di browser emulator agar 10.0.2.2 sesuai. Cara membuka UI catcher dari emulator perlu ditetapkan. Jangan menyalin token/link ke laporan, terminal atau log untuk workaround. Jika link harus dibuka laptop, pilihan canonical URL lintas perangkat perlu review; tidak mengganti URL diam-diam. Koneksi UI forgot/reset Flutter yang belum lengkap pada Stage 4A.3 tetap blocker fitur.

## 3. Final secret handling design

**RANCANGAN TERPILIH: DPAPI CurrentUser + file create-new + child-process environment injection.** Ini merevisi pilihan Credential Manager sebagai default Stage 4A.2 untuk memenuhi kebutuhan no-overwrite yang lebih jelas. Laporan lama tidak diubah. Perubahan pilihan memerlukan persetujuan pengguna.

### Identitas, lokasi dan pemisahan peran

Helper desktop berumur pendek dijalankan sebagai akun Windows interaktif pemilik demo yang disetujui, tanpa elevasi atau identitas SYSTEM. Rekomendasi lokasi di luar repository dan folder tersinkron: `%LOCALAPPDATA%\Campnesia\UAS\integration\secrets\v1\`. Lokasi ini belum dibuat dan aksesnya belum diverifikasi; persetujuan dan izin tulis tahap implementasi tetap diperlukan. Jangan memindahkan ke workspace hanya untuk melewati sandbox.

| Objek konseptual | Isi rahasia dan pembaca yang diizinkan dalam desain |
|---|---|
| runtime.dpapi | Password campnesia_app; hanya helper start runtime |
| migrator.dpapi | Password campnesia_migrate; hanya helper migration terpisah |
| testing.dpapi | Password campnesia_test; hanya helper test terisolasi |
| app-key.dpapi | APP_KEY stabil demo; hanya proses Laravel demo yang memerlukan |

Nama akun/host/schema/endpoint/versi format adalah metadata nonrahasia, terikat juga di dalam payload terenkripsi agar mismatch ditolak. APP_KEY testing dipisah dari demo jika nanti dibutuhkan. Tidak membuat file kosong, credential uji atau APP_KEY pada audit ini. Ketiga akun DB memakai secret berbeda; identitas Windows yang sama tetap dapat mengakses ketiganya, sehingga pemisahan file bukan isolasi kuat dari proses jahat ber-SID sama.

### Kontrak create-new dan crash safety

1. Pada tahap implementasi berizin, validasi lokasi final lokal, parent directory, owner/ACL terbatas, dan penolakan junction/symlink/reparse yang tidak disetujui. Jangan percaya path dari input bebas. Scope DPAPI adalah CurrentUser, bukan LocalMachine.
2. Bentuk envelope berversi dan encrypt seluruh payload di memory. Description/metadata tidak berisi password/token. Tidak membuat plaintext temp file, shell argument secret, clipboard atau string log berisi nilai.
3. Buka **path final** dengan `CreateFileW(CREATE_NEW)` atau padanan .NET `FileMode.CreateNew`, sharing none, handle tidak diwariskan dan security descriptor yang disetujui sejak penciptaan. Jangan gunakan check-exists lalu WriteAllBytes/Create/OPEN_ALWAYS. Existing file berarti fail; tidak truncate, replace atau memilih v2 otomatis.
4. Tulis ciphertext melalui handle tersebut, flush lalu close. Pembaca menolak file yang masih terkunci, envelope tidak lengkap, versi/identitas tidak cocok atau dekripsi gagal. Sesudah penulisan, readback/dekripsi dan pembandingan hanya di memory diperlukan pada tahap verifikasi berizin.
5. Atomic create-new menjamin tidak membuka/menimpa file yang sudah ada pada operasi penciptaan nama. **Ini bukan jaminan atomic seluruh penulisan, tahan power-loss, anti-deletion atau transaksi dengan MySQL.** Crash dapat meninggalkan file parsial; file itu harus menjadi blocker, bukan ditimpa/dihapus otomatis. Rekonsiliasi/rotasi memerlukan keputusan baru.

Operasi namespace atomik tidak melindungi dari penggantian parent path atau attacker yang dapat menghapus file. ACL, filesystem, reparse/handle validation dan uji konkurensi implementasi belum terbukti. DPAPI mengikat dekripsi pada konteks pengguna/mesin secara normal; profil roaming/recovery memiliki pengecualian. Jangan menjanjikan file dapat dipindah ke laptop/akun lain. Backup/recovery dan dampak hilangnya profil perlu diputuskan tanpa mengekspor plaintext.

### Jalur provisioning dan kegagalan parsial

Pertahankan prinsip executor Stage 4A.2: autentikasi administrator lewat UI bertopeng yang tidak menyimpan input, connector di memory, identitas instance allowlist, result server-generated password ditangkap internal jika metode itu disetujui. Tidak ada SQL executable/helper dibuat di sini. Versi .NET/connector pin lama bukan bukti availability atau pilihan dependency final yang telah diverifikasi ulang.

Periksa konflik ketiga account-host dan seluruh path store sebelum mutation. Setelah akun dibuat, persist ciphertext create-new dan verifikasi readback/login sebelum grant tahap berikutnya. Named mutex boleh mengatur helper yang kooperatif, tetapi bukan pengganti CREATE_NEW. Jika akun tercipta lalu penyimpanan gagal atau timeout membuat outcome ambigu, berhenti dan catat hanya tahap/objek/status. Tidak retry CREATE, reset password, drop akun/database atau menghapus file otomatis. MySQL dan file store tidak berada dalam satu transaksi. Hasil parsial memerlukan pemulihan yang disetujui.

### Injection environment

Helper membaca hanya secret peran yang diperlukan lalu membuat environment child dengan `ProcessStartInfo.Environment` dan `UseShellExecute=false`. Tidak mengubah environment global pengguna/mesin atau sesi terminal bersama. Runtime mendapat APP_KEY + campnesia_app; migrator hanya identitas migration pada proses terpisah; test hanya identitas testing. Flutter/emulator/mail catcher tidak menerima DB_PASSWORD atau APP_KEY. Bangun environment dari allowlist kebutuhan toolchain, buang override DB/URL/koneksi alternatif yang tidak disetujui; jangan menyalin seluruh parent secara membabi buta.

Jangan membawa secret lewat argv, dart-define, connection URI yang dicetak, JSON status, pid file, log atau dump environment. PHP child dapat mewariskan environment kepada descendant; hindari spawning proses tak perlu dan review proses server/worker turunannya. Hapus referensi sementara dan zero mutable buffers sejauh memungkinkan. Immutable strings .NET/provider, memori PHP, pagefile dan dump tidak dijamin terhapus. Environment injection adalah kanal pengiriman plaintext sementara, bukan vault dan bukan perlindungan dari debugger/admin/proses dengan hak baca memori. Tidak memodifikasi kebijakan dump/telemetry sistem pada audit ini.

## 4. Perbandingan alternatif penyimpanan secret

| Aspek | A. Windows Credential Manager | B. DPAPI file create-new | C. Process environment injection |
|---|---|---|---|
| Perlindungan | Store OS; generic credential di konteks pengguna | Ciphertext DPAPI CurrentUser + ACL file | Plaintext di environment/memory child |
| Persistence | Local-machine persistence untuk pengguna tersebut bila dipilih; bukan izin semua user | Bertahan selama file dan material profil DPAPI tersedia | Sampai proses/descendant berhenti; bukan persistence store |
| Identitas Windows | Credential set terkait token/logon; service/logon lain bisa berbeda | Konteks pengguna/profil dan umumnya mesin yang sama | Akun proses dan pihak yang mampu menginspeksi memori/environment |
| Risiko overwrite | CredWriteW mengganti TargetName+Type yang sudah ada | CREATE_NEW menolak existing final path; ACL/path integrity tetap wajib | Tidak menulis vault, tetapi inherited env/override dapat salah sasaran |
| Atomisitas | CredRead sebelum CredWrite + mutex hanya koordinasi kooperatif; tetap race terhadap writer lain | Atomic penciptaan nama; isi/durability/provisioning DB tidak atomik bersama | Pembentukan environment child terkontrol; tidak membuktikan konfigurasi Laravel efektif |
| Operasional | API native dan marshaling; lookup exact, zero/free buffer; tidak membaca vault umum | Helper format/readback/ACL/recovery sendiri; file rusak harus ditangani eksplisit | Mudah menghubungkan helper ke PHP; tidak pakai secret argv atau global env |
| Keterbatasan | CredFree membebaskan alokasi, bukan jaminan seluruh copy secret hilang; tidak ada create-if-absent yang didokumentasikan | Tidak melawan malware SID sama/admin, penghapusan file atau kehilangan profil | Bisa bocor lewat descendant/dump/debug/error; bukan alternatif tunggal untuk restart harian |
| Putusan | Alternatif bila residual race disetujui; bukan default no-overwrite | **Penyimpanan utama yang direkomendasikan** | **Pelengkap B sebagai kanal start**, bukan pengganti storage |

Untuk alternatif A, CredReadW hanya lookup exact dengan Flags=0; hasil harus dibersihkan sejauh dimiliki lalu CredFree pada alokasi API yang benar. CredWriteW Flags=0 tetap bisa replace; CRED_PRESERVE_CREDENTIAL_BLOB bukan create-new. Tidak ada API Credential Manager dipanggil dalam audit ini. Perbandingan didasarkan dokumentasi Microsoft [R1–R5], bukan eksperimen pada credential pengguna.

## 5. Database provisioning design

| Elemen | Target rancangan | Status |
|---|---|---|
| Server | MySQL 8.0.30, TCP 127.0.0.1:3306 | Target dan bukti historis, BELUM TERVERIFIKASI sekarang |
| Demo | campnesia_integration | Nama literal, tidak diambil dari default/root environment |
| Testing | campnesia_integration_testing | Terpisah dan disposable hanya setelah disetujui |
| Charset/collation | utf8mb4 / utf8mb4_unicode_ci | Explicit pada schema/koneksi; bukan default server baru |
| Dilindungi | campnesia dan campnesia_testing | Tidak dibaca/diubah/dipakai demo, migration atau test |
| Akun | campnesia_app, campnesia_migrate, campnesia_test | Tidak dibuat atau dibaca credential aktualnya |
| Account-host | Usulan @localhost berdasarkan Stage 4A; koneksi tetap TCP 127.0.0.1 | Host matching/skip_name_resolve/CURRENT_USER perlu verifikasi; jangan otomatis membuat @127.0.0.1 atau @% |

Urutan rancangan yang memerlukan persetujuan per fase:

1. Preflight metadata read-only berizin: identitas/versi instance, transport, konflik nama schema/akun pada seluruh host relevan, partial_revokes dan role/grant scope. Ketersediaan versi 8.0.30 tidak dibuktikan hanya dari executable path.
2. Administrator provisioning membuat dua database kosong dan tiga akun dengan secret terpisah melalui executor yang sudah direview. Jangan mengadopsi objek yang sudah ada atau memakai IF NOT EXISTS untuk menyembunyikan konflik. Tidak menyalin schema/data lama/datadir dan tidak mengimpor akun/transaksi/bukti asli.
3. Grant awal app hanya USAGE; migrator mendapat hak forward terbatas demo; test dapat tetap USAGE sampai kebutuhan tahap testing disetujui. Ini memperketat baseline S/I/U testing Stage 4A, bukan mengubah grant yang sudah ada. Jika baseline itu dipilih pengguna, tetap belum merupakan akun siap suite.
4. Migration forward melalui proses migrator terpisah pada demo baru. Stage 4A.1 memverifikasi statis 15 up(), 20 tabel + migrations framework, dua rename kolom dan backfill deadline. Inventaris 15 nama migration masih tersedia pada sesi ini; kecukupan privilege adalah kesimpulan Stage 4A.1, bukan eksekusi baru. Jangan menjalankan down/fresh/reset/rollback atau seeder otomatis.
5. Sesudah tabel tersedia, administrator menerapkan matriks runtime lengkap bagian 6, lalu verifikasi grant efektif. Jangan memberi CREATE kepada runtime untuk memasang grant tabel terlalu awal.
6. Data demo sintetis/admin/staff/katalog/settings dan gambar disiapkan terpisah setelah izin. Seeder dapat menulis/mengunduh aset; persetujuan migration bukan persetujuan seeder.

Underscore pada database-level grant MySQL harus ditangani sesuai semantik wildcard/partial_revokes; backtick saja bukan bukti literal. Table-level qualifier mengikuti semantik nama tabel biasa. Jangan mengubah partial_revokes global. Verifikasi scope efektif termasuk hak global, mandatory/default/active roles dan proxy/host matching; deklarasi grant yang direncanakan bukan bukti isolasi. Tidak melakukan uji INSERT/DROP pada schema lama sebagai cara membuktikan penolakan.

Transport executor Stage 4A.2 tetap merekomendasikan TLS VerifyFull dengan CA dan identitas sertifikat yang cocok. Dukungan TLS instance/connector/PDO belum terbukti; config PDO hanya CA tidak cukup menyatakan semua koneksi VerifyFull. Berhenti jika gagal; loopback tanpa TLS perlu persetujuan risiko eksplisit, bukan fallback otomatis. HTTP emulator juga hanya untuk demo lokal yang disepakati, tanpa membuka LAN.

Kegagalan DDL dapat meninggalkan keadaan parsial karena implicit commit [R7]. Tidak ada rollback lintas seluruh provisioning/migration yang dijamin; jangan drop/recreate otomatis atau menambah privilege ketika error. Backfill memperbarui order berdasarkan waktu eksekusi; jika target ternyata tidak kosong, hentikan untuk review dampaknya.

## 6. Runtime, migrator dan testing privilege boundary

### Runtime lengkap — campnesia_app, hanya campnesia_integration

Matriks final desain ini sama dengan Stage 4A.3 bagian 14, digabung dari kebutuhan Stage 4A.2 seluruh paket A–G. **Belum ada grant diterapkan atau dibuktikan efektif.**

| Tabel | Privilege yang direncanakan | Cakupan fitur/alasan |
|---|---|---|
| users | SELECT, INSERT, UPDATE | Register/profil/reset/anonymization/manajemen pengguna; tidak hard delete |
| orders | SELECT, INSERT, UPDATE | Checkout, reservasi, status/cancel dan histori |
| payments | SELECT, INSERT, UPDATE | Record bukti, verifikasi/status; file cleanup berbeda dari SQL DELETE |
| business_settings | SELECT, INSERT, UPDATE | Pengaturan usaha/bank/pickup dan upsert |
| password_reset_tokens | SELECT, INSERT, DELETE | Broker reset memakai delete+insert; register juga cleanup |
| personal_access_tokens | SELECT, INSERT, UPDATE, DELETE | Penerbitan/lookup/last_used_at/revoke/logout |
| sessions | SELECT, DELETE | Cleanup reset/anonymization meskipun driver file; bukan izin database-session I/U |
| categories | SELECT, INSERT, UPDATE, DELETE | CRUD sesuai policy/FK |
| products | SELECT, INSERT, UPDATE, DELETE | CRUD/stok/rekomendasi; UPDATE juga mendukung locking read |
| order_items | SELECT, INSERT | Snapshot item dan perhitungan availability/riwayat |
| favorites | SELECT, INSERT, DELETE | Favorit panel; toggle insert/delete |
| tasks | SELECT, INSERT, UPDATE, DELETE | CRUD/flags tugas |
| contacts | SELECT, INSERT, UPDATE, DELETE | CRUD kontak panel |
| internal_messages | SELECT, INSERT | Baca/kirim pesan; tidak edit/delete pesan |
| mailbox_entries | SELECT, INSERT, UPDATE | Inbox/read/star/archive; archive bukan delete |

Delapan tabel DELETE: reset-token, access-token, sessions, categories, products, favorites, tasks, contacts. Tidak memberikan UPDATE reset-token/favorites, DELETE users/orders/order_items/payments/internal_messages/mailbox_entries, atau akses migrations. Cache/cache_locks/jobs/job_batches/failed_jobs tidak diberi hak runtime dengan file/file/sync; jangan diam-diam memperluas hak jika driver salah. Pembacaan sessions tidak menjamin penghapusan file sesi; lifecycle panel aktual harus diuji.

Tidak ada DDL, DROP, TRUNCATE, global privilege, GRANT OPTION, FILE, PROCESS, SUPER, role/proxy privilege tambahan atau akses demo-ke-test/schema lama. Table-level privilege mencakup seluruh row/kolom tabel: role admin/staff/customer tetap ditegakkan policy aplikasi; grant tidak memberikan row isolation. Cascade FK dapat menghapus child secara tidak langsung ketika parent dihapus meski child tidak memiliki grant DELETE tersendiri. Perlindungan riwayat dan policy tetap wajib.

### Migrator — campnesia_migrate, hanya campnesia_integration

Gunakan SELECT, INSERT, UPDATE, CREATE, ALTER, INDEX, REFERENCES sesuai Stage 4A.1/4A.2. Tidak memberi DELETE/DROP atau hak pada testing/schema lama. Paket yang telah diaudit ini mencakup metadata migration/backfill/forward schema; bukan klaim tiap jenis hak mutlak diperlukan oleh tiap statement. INDEX dipertahankan sesuai paket terdahulu. Rename kolom MySQL 8.0.30 berbeda dari rename tabel; tidak ada alasan menambah DROP untuk dua rename kolom tersebut.

ALTER tetap berdaya destruktif terhadap kolom walau DROP privilege tidak ada. Gunakan allowlist migration dan jendela eksekusi yang disetujui, jangan meminjam identitas migrator untuk HTTP/worker. Kecocokan SQL hasil framework/dependency serta grant aktual masih BELUM TERVERIFIKASI.

### Testing — campnesia_test, hanya campnesia_integration_testing

phpunit.xml:26-32 saat ini **force** mysql/database lama/root/password template kosong. TestCase.php:13-17 baru memeriksa setelah bootstrap dan menerima database lama. Stage 4A.2 juga mencatat target lama dalam concurrency worker/fixture dan token pada argv. Menginjeksi campnesia_test saja tidak memperbaiki override force ini. Test apa pun tetap diblokir sampai semua jalur diperbaiki konsisten.

Desain suite existing setelah izin: S/I/U/D ditambah CREATE/ALTER/INDEX/REFERENCES dan **DROP khusus testing dengan persetujuan destruktif tersendiri** bila traits fresh/rollback dipertahankan. S/I/U awal tidak cukup. Tidak memberikan hak itu sekarang. Alternatif tanpa DROP memerlukan strategi test/cleanup berbeda yang direview, bukan berharap fresh otomatis dilewati.

Guard sebelum bootstrap dan sebelum DDL harus mengunci APP_ENV testing, mysql/TCP 127.0.0.1:3306, nama database exact, campnesia_test, dan konfigurasi efektif tanpa URL/socket/cache/connection override. Verifikasi identitas/grant memakai metadata setelah koneksi berizin. Kunci satu sesi suite; concurrency worker internal hanya schema test yang sama, tanpa parallel runner/suffix schema otomatis. Storage fake terpisah dari bukti demo, mail/session/cache array dan queue sync. Child hanya menerima secret testing; tidak ada token di argv atau output fixture. Tidak ada test dijalankan audit ini.

## 7. Launcher architecture

**RANCANGAN saja; tidak ada launcher dibuat atau dijalankan.** Pisahkan entry preflight DB, preflight Laravel, start API, start Flutter, health, dan stop. Provision/migrate/test mempunyai entry dan persetujuan terpisah; start tidak mengaktifkan semuanya.

| Tahap | Kontrak dan kondisi berhenti |
|---|---|
| 1. Preflight MySQL/target | Tidak menyalakan/restart service. Setelah izin koneksi: pastikan instance/versi/endpoint, akun app effective, database demo/schema/migration sesuai dan grants cukup. Akun app tidak dapat membaca migrations dalam desain; status migration diverifikasi terpisah oleh migrator/administrator, tidak dengan memberi runtime hak baru. Jika schema/secret tidak ada atau scope berbeda, berhenti |
| 2. Preflight Laravel | Validasi cwd/backend/public, executable/dependency terpin, writable storage/cache melalui pemeriksaan yang disetujui, nonsecret manifest, secret presence/decrypt tanpa output, DB_URL/DB_SOCKET kosong, no unapproved config cache/.env, APP_KEY valid secara private, file/file/sync dan mail catcher siap. Jangan install/config-clear/key-generate otomatis |
| 3. Start Laravel API | Proses PHP langsung pada sibling backend dan port 8000, environment runtime saja. Jangan memakai composer dev/setup yang dapat memicu efek tambahan. Pastikan 8000 bebas; port terpakai berarti stop, bukan kill/reuse. Bind loopback; perubahan bind/firewall butuh keputusan |
| 4. Start Flutter Android | Hanya setelah gate API health lulus, pilih satu AVD/device eksplisit yang disepakati; debug, CAMPNESIA_DEMO=false dan URL emulator. Tidak memilih Chrome/HP lain otomatis atau adb reverse 8081. Flutter dijalankan dengan environment toolchain bersih tanpa secret PHP. AVD/daemon yang sudah hidup dicatat sebagai external, bukan milik launcher |
| 5. Health berulang | Gate awal sesudah API start, kemudian pemeriksaan akhir sesudah Flutter. GET laptop `/up` timeout/retry terbatas; cek process ownership/listener dan respons yang diharapkan. Health emulator diuji lewat jalur emulator sesudah izin. `/up` hanya bootstrap/liveness; tidak menjamin DB/schema/grants/email/payment siap. Pemeriksaan read-only katalog dapat dilakukan sebagai uji terpisah berizin, bukan data mutation |
| 6. Stop | Graceful shutdown hanya proses yang dibuat run ini, dengan process handle + waktu mulai/executable/cwd/run ID dan tree ownership; PID saja tidak cukup karena bisa reuse. Jangan kill berdasarkan nama php/dart/java atau port. Jika ownership tak terbukti, berhenti dan laporkan. Jangan stop MySQL/ADB/emulator milik pengguna; emulator milik launcher hanya boleh dihentikan dengan kepemilikan terverifikasi dan kebijakan yang disetujui |

Startup gagal/time-out/cancel: stop hanya child milik run tersebut, jangan menghapus data/log/credential atau membatalkan objek database. Native job/process-tree containment dengan handle yang tidak diwariskan perlu direview di implementasi; bila proses child lepas dari tracking, jangan klaim cleanup lengkap. Server/Flutter start memang menulis runtime/build artifact pada tahap berizin; launcher bukan operasi read-only.

Log status launcher hanya tahap, timestamp, run ID/PID/path nonrahasia dan status tetap. Output PHP mentah berpotensi mengandung query/credential/link reset; jangan dialihkan ke file tanpa review redaction/access policy. HTTP access log juga dapat memuat token reset pada path/query, sehingga APP_DEBUG=false saja tidak cukup. Jangan memakai request reset sebagai health probe. Scheduler pembatalan unpaid/queue worker tidak dimulai otomatis; keduanya dapat menulis data.

Launcher existing **tidak cocok**: start-local-api.ps1:2-6 menghitung `frontend/backend` dan `/health` port 8081; :15-33 dapat membuat data, mengambil dependency Dart dan menulis log/PID. run-local.ps1:7-10 memanggilnya lalu Flutter Chrome. prepare-android.ps1 menggunakan API legacy dan adb reverse 8081. Tetap arsip; jangan dijalankan/diubah pada tahap ini. Konfigurasi Flutter aktif sudah default Android 10.0.2.2:8000; debug network XML mengizinkan host itu. Build profile/release belum dibuktikan mendukung HTTP yang sama.

## 8. Blocker dan risiko

| ID | Status | Blocker/risiko dan syarat penyelesaian |
|---|---|---|
| B01 | TERVERIFIKASI STATIS | vendor/autoload.php dan android/local.properties belum ada; toolchain/dependency belum terbukti runnable. Persiapan terpisah diperlukan |
| B02 | TERVERIFIKASI STATIS | Template APP_KEY kosong dan DB credential kosong; bukan environment aktif. Tidak membuat nilainya di audit |
| B03 | BELUM TERVERIFIKASI | Instance MySQL/schema/akun/host matching/TLS/grant efektif; bukti historis bukan preflight sekarang |
| B04 | RANCANGAN | Helper DPAPI/injection/launcher belum ada; ACL, path safety, concurrent create, readback, crash handling dan kerahasiaan output perlu review/uji berizin |
| B05 | TERVERIFIKASI STATIS | Test force database lama/root dan guard terlambat; jangan menjalankan suite/worker sebelum isolasi diperbaiki |
| B06 | TERVERIFIKASI STATIS + BELUM TERVERIFIKASI | APP_URL template loopback tidak cocok emulator untuk gambar/reset; pilihan 10.0.2.2 perlu validasi URL panel/Livewire dan browser pembuka email |
| B07 | TERVERIFIKASI STATIS | Mail log bukan delivery; dapat menyimpan reset token. Catcher/SMTP/URL/UI Flutter belum siap dibuktikan |
| B08 | RANCANGAN | Crash antara CREATE account dan simpan secret, file parsial, implicit commit dan grant parsial tidak dapat dibatalkan sebagai satu transaksi |
| B09 | BELUM TERVERIFIKASI | DPAPI/vault/env tidak melindungi dari malware SID sama/admin/debugger/dump; recovery profil dan exposure log perlu keputusan |
| B10 | BUKTI DOKUMENTER 4A.3 | Scope lifestyle masih punya blocker integrasi: forgot/anonymize UI, 401/logout, entry tugas/kontak/settings tersembunyi, checklist gate, harga nol/cancel, refresh katalog dan stock dashboard. Hak lengkap tidak menyelesaikan masalah UI/source tersebut |
| B11 | BELUM TERVERIFIKASI | Port 8000, emulator/AVD, API health, private proof routing/permissions, upload limits, aset public dan mail reset belum diuji |
| B12 | RANCANGAN | Session/cache/queue fallback database dapat memicu error tanpa hak infrastruktur; fail closed daripada menambah grants otomatis |

Tidak ada bukti baru yang menyatakan semua fitur lifestyle berhasil. Favorit pelanggan/sinkron dengan favorit panel tidak boleh diasumsikan tersedia; scope mempertahankan implementasi existing sesuai Stage 4A.3, bukan menambah modul.

## 9. Keputusan yang masih memerlukan persetujuan pengguna

1. Adopsi DPAPI CurrentUser + create-new sebagai pengganti default Credential Manager Stage 4A.2; identitas Windows, lokasi eksternal repository, ACL dan kebijakan recovery/rotasi. Tidak menyetujui residual race CredWrite secara diam-diam.
2. Implementasi/review helper dan dependency-nya, metode input administrator bertopeng serta sumber pembangkitan password/APP_KEY. Audit ini tidak memberi izin menghasilkan secret nyata atau menguji penyimpanan dengan credential aktual.
3. APP_DEBUG=false, APP_URL emulator dengan panel laptop, bind loopback/HTTP demo, pilihan catcher/port/UI dan transport MySQL. Downgrade TLS atau exposure LAN harus menjadi keputusan eksplisit tersendiri bila dibutuhkan.
4. Provision dua schema dan tiga akun terpisah, charset/collation, account-host setelah verifikasi, grant migrator forward dan matriks runtime lengkap termasuk delapan DELETE operasional. Scope lifestyle sudah ditetapkan; keputusan ini mengenai implementasi hak, bukan mengurangi scope ke rental.
5. Eksekusi migration forward/backfill terpisah dan bootstrap data/admin/staff/gambar sintetis; tidak otomatis mengizinkan seeder, scheduler atau worker.
6. Perbaikan isolasi test serta izin testing destructif DROP hanya schema disposable bila suite existing dipilih; tidak memberi DROP runtime/migrator.
7. Pembuatan/pengujian launcher, lifecycle proses miliknya dan rehearsal seluruh lifestyle setelah prasyarat lolos. Temuan source/UI Stage 4A.3 tetap membutuhkan kelompok implementasi yang direview.

Daftar ini bukan permintaan otorisasi eksekusi langsung. Pengguna dapat menilai desain konkret terlebih dahulu; tidak ada tindakan tergantung persetujuan yang dilanjutkan sekarang.

## 10. Urutan implementasi berikutnya yang direkomendasikan

1. Review dan setujui keputusan desain bagian 9, khususnya store/injection, URL/email, transport dan batas privilege seluruh lifestyle.
2. Implementasikan helper/manifest nonrahasia dan isolasi secret secara terpisah; review no-overwrite, path/ACL, failure state, process inheritance dan output. Lakukan verifikasi dengan data sintetis hanya setelah izin pengujian helper. Jangan mulai dengan credential produksi.
3. Persiapkan dependency/toolchain/aset dalam tahap berizin tanpa setup/hook yang otomatis melakukan key/migrate/seeder. Validasi dukungan PDO/TLS dan format efektif konfigurasi tanpa memaparkan secret.
4. Jalankan preflight database metadata setelah izin koneksi; baru provision objek kosong/akun dan secret dengan tindakan berizin yang terpisah, lalu verifikasi identitas/grant.
5. Jalankan forward migration sebagai migrator setelah izin; verifikasi schema, pasang runtime grants lengkap, lalu siapkan data demo sintetis yang disepakati.
6. Implementasikan launcher terpisah Laravel/Android dan email catcher, validasi health/URL/storage/payment/reset di bawah izin aplikasi. Jangan memakai launcher Dart/8081.
7. Selesaikan blocker lifecycle/rental/panel existing Stage 4A.3 tanpa menambah modul; pertahankan seluruh cakupan lifestyle selama rehearsal.
8. Perbaiki semua test guard/worker/fixture sebagai satu kelompok, setujui hak/destruksi testing secara khusus, baru jalankan suite terisolasi. Catat hasil runtime dengan label berbeda dari audit statis ini.

## 11. Referensi primer eksternal

Dokumentasi berikut dibaca/diperiksa melalui web untuk kontrak API. Dokumentasi tidak membuktikan API atau konfigurasi mesin pengguna sudah diuji.

- [R1 — Microsoft CredWriteW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credwritew): create/replace credential, bukan atomic create-if-absent.
- [R2 — Microsoft CredReadW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credreadw): konteks credential set dan alokasi yang dibebaskan dengan CredFree.
- [R3 — Microsoft CryptProtectData](https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata): binding pengguna/mesin dan perbedaan LocalMachine.
- [R4 — Microsoft CreateFileW](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-createfilew): CREATE_NEW gagal bila path file sudah ada; berbeda dari CREATE_ALWAYS/OPEN_ALWAYS.
- [R5 — Microsoft ProcessStartInfo.Environment](https://learn.microsoft.com/en-us/dotnet/api/system.diagnostics.processstartinfo.environment?view=net-10.0): environment child dan konfigurasi proses.
- [R6 — MySQL 8.0 GRANT](https://dev.mysql.com/doc/refman/8.0/en/grant.html): scope dan semantik grant database/tabel.
- [R7 — MySQL 8.0 Implicit Commit](https://dev.mysql.com/doc/refman/8.0/en/implicit-commit.html): batas transaksi operasi DDL/provisioning.

## 12. Batas tindakan dan penutupan

Tidak membuat/mengubah `.env`, menghasilkan APP_KEY/password, membuat akun/schema, menjalankan SQL atau koneksi database, membaca isi data/bukti/log kredensial, memanggil Credential Manager/DPAPI, atau menjalankan Composer/npm/Artisan/migration/seeder/test/aplikasi. Tidak mengubah source/config/Git/permission/firewall/port. Perintah hanya pembacaan/metadata, hashing dua laporan, salinan Stage 4B.1 tanpa overwrite, dan penulisan laporan ini. Tidak menginventaris atau mengakses Credential Manager.

**STOP — audit Stage 4B.2 selesai. Provisioning, helper, launcher dan implementasi berikutnya menunggu persetujuan eksplisit pengguna.**
