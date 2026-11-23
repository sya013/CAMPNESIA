# Campnesia UAS: Integration Database Planning Audit

Stage 3D, 22 November 2026, Asia/Jakarta.

Workspace: C:/hehe/campnesia/integration-workspace.

**Status: rencana read-only, belum diimplementasikan.** Hanya laporan ini dibuat. Tidak membuka koneksi database, membaca .env rahasia, atau menjalankan SQL, aplikasi, Artisan, migration, seeder, test, dependency installation, maupun operasi Git pada Stage 3D.

## 1. Ringkasan kondisi

Dasar bukti database adalah docs/mysql-metadata-audit-stage-3c-3.md, bukan koneksi baru:

- MySQL 8.0.30 lokal pada 127.0.0.1:3306 telah menerima koneksi dan autentikasi.
- campnesia dan campnesia_testing merupakan schema terpisah pada instance yang sama. Masing-masing memiliki 21 tabel InnoDB dan mencatat seluruh 15 migration kandidat.
- Struktur kolom/index/foreign key yang diperiksa pada kedua schema sama. Batch maksimum berbeda: 9 pada campnesia dan 1 pada campnesia_testing.
- campnesia_integration belum terlihat pada daftar schema saat Stage 3C-3; statusnya belum diperiksa ulang hari ini.
- backend/.env, backend/.env.testing, dan backend/vendor/autoload.php tidak tersedia pada kandidat saat pemeriksaan statis Stage 3D. backend/bootstrap/cache hanya mempunyai penanda .gitignore.
- Template kandidat sudah merencanakan database integrasi, tetapi belum merupakan konfigurasi aktif.

Target demo tetap Android Emulator -> http://10.0.2.2:8000/api/v1/ -> Laravel laptop. **Host database Laravel tetap 127.0.0.1:3306.** Alamat emulator 10.0.2.2 bukan nama host akun MySQL yang perlu diberi akses; aplikasi Flutter tidak mengakses MySQL langsung.

Fakta source pada laporan ini telah dibaca statis. Privilege yang diusulkan adalah desain akses, bukan hasil SHOW GRANTS atau bukti akun tersebut telah ada. Tidak ada credential disalin dari audit sebelumnya.

## 2. Rekomendasi database target

| Pilihan | Manfaat | Risiko untuk UAS | Keputusan yang direkomendasikan |
|---|---|---|---|
| campnesia | Schema existing sudah sesuai pada aspek yang diaudit | Berbagi state dengan sumber/tim; login, order, stok, pembayaran, reset akun, scheduler, atau migration dapat mengubah data existing | Pertahankan sebagai sumber/acuan; jangan jadikan target aplikasi kandidat atau migration |
| campnesia_testing | Schema terpisah dan telah dipakai konfigurasi test existing | Isi dan pemilik data tidak diperiksa; refresh database/migration test dapat menghapus data; demo dan test akan saling mengubah state | Jangan dipakai sebagai database demo maupun target test kandidat tanpa keputusan baru |
| campnesia_integration | Nama sudah ada pada template; state demo dapat dipisahkan | Belum terlihat sebagai schema; memerlukan pembuatan database, akun, schema dan data demo dengan izin | **Pilihan utama untuk demo integrasi**, setelah provisioning yang disetujui |

Database terpisah melindungi state existing dari operasi normal aplikasi kandidat, membuat data demo dapat disiapkan secara terkendali, dan memungkinkan diagnosis tanpa menyentuh sumber. Isolasi schema saja belum cukup: akun, grant, konfigurasi efektif, worker, test, dan launcher harus konsisten.

Rekomendasi persiapan schema adalah **database baru kosong, lalu 15 migration kandidat**, setelah izin khusus. Jangan menyalin datadir/.ibd, menyalin isi schema lama, mengimpor transaksi/akun, atau mengisi tabel migrations secara manual untuk mengaku sudah termigrasi.

Untuk database baru, usulan charset utf8mb4 dan collation utf8mb4_unicode_ci mengikuti backend/config/database.php:56–57. Stage 3C-3 mencatat default server utf8mb4_0900_ai_ci; collation tabel existing tidak diaudit. Tim perlu menyetujui pilihan eksplisit ini sebelum pembuatan; jangan mengubah default global MySQL.

**Pengujian mendatang:** untuk memenuhi syarat campnesia_testing tetap tidak tersentuh, usulkan database disposable baru campnesia_integration_testing. Nama ini hanya proposal, belum diperiksa keberadaannya atau dibuat. Jangan mengarahkan test ke campnesia_integration karena itu database demo yang berisi state UAS.

## 3. Evaluasi konfigurasi Laravel

### 3.1 Koneksi dan environment

| File/lokasi | Kondisi aktual | Implikasi/rencana |
|---|---|---|
| backend/.env.example:12–18 | Driver mysql, host 127.0.0.1, port 3306, nama campnesia_integration; field credential dan DB_URL kosong | Sesuai arah isolasi, tetapi template belum aktif. Tidak mengisinya pada audit |
| backend/config/database.php:20 | Default driver berasal dari environment dengan fallback sqlite | Harus memastikan driver efektif mysql sebelum aplikasi dijalankan; jangan membiarkan fallback menjadi keputusan database |
| database.php:35–44 | SQLite memakai DB_DATABASE atau database/database.sqlite | Jangan memakai SQLite sebagai substitusi diam-diam jika konfigurasi MySQL belum siap |
| database.php:47–64 | MySQL memakai DB_URL, DB_HOST/PORT/DATABASE, account fallback administratif, DB_SOCKET opsional, charset/collation | .env bukan satu-satunya sumber nilai. DB_URL, environment shell, cache dan socket override harus diperiksa tanpa membocorkan secret |
| backend/config/session.php | Default driver database, tetapi template memilih file; koneksi opsional SESSION_CONNECTION | File session kandidat harus lokal kandidat. Kode lifecycle tetap menghapus row sessions melalui koneksi DB default |
| backend/config/cache.php | Default database; template memilih file; ada DB_CACHE_CONNECTION dan DB_CACHE_LOCK_CONNECTION | Jangan memakai koneksi/cache sumber melalui override |
| backend/config/queue.php | Default database; template memilih sync; ada DB_QUEUE_CONNECTION serta konfigurasi batch/failed jobs | Worker/failed job/batch harus tetap di target integrasi jika dipakai; sync bukan jaminan tidak ada write DB dari job |

Pencarian pada app/config/routes/bootstrap tidak menemukan pemakaian DB::connection, Schema::connection, atau properti connection eksplisit yang menargetkan schema existing. Ini bukti dari source yang diperiksa, bukan jaminan seluruh dependency/plugin atau environment bebas jalur koneksi lain.

Target konfigurasi masa depan: backend kandidat sendiri, driver mysql, host/port lokal yang ditetapkan, database integrasi persis, DB_URL/DB_SOCKET tidak mengalihkan target, dan akun runtime khusus. Hindari mewarisi environment terminal sumber atau menunjuk ke source vendor/.env. Credential migrator tidak disimpan sebagai credential runtime aplikasi.

### 3.2 Test guard saat ini belum sesuai syarat perlindungan database testing lama

| File/lokasi | Bukti aktual |
|---|---|
| backend/phpunit.xml:26–32 | Memaksa mysql, campnesia_testing, host lokal, port 3306 dan DB_URL kosong; menetapkan akun administratif |
| backend/tests/TestCase.php:11–18 | Guard menerima hanya mysql + nama campnesia_testing; pemeriksaan dilakukan setelah parent createApplication |
| backend/tests/Feature/ConcurrentApiOrderTest.php:28–36 | Environment worker menetapkan target/akun testing existing secara hardcoded |
| backend/tests/Integration/ConcurrentOrderTest.php:19,39 | Kedua skenario worker juga menetapkan target testing existing |
| backend/tests/Fixtures/concurrent-order.php:8–12 dan concurrent-api-order.php:6–11 | Boot aplikasi terlebih dahulu, lalu memeriksa nama/driver testing existing |
| backend/tests/Fixtures/flutter-browser.php:12 dan dashboard-browser.php:19 | Guard fixture terkait nama testing existing; fixture dapat membuat data |

**Mengubah .env saja tidak aman dan tidak cukup.** phpunit.xml memakai force dan worker mempunyai environment sendiri. Mengganti nama database pada phpunit.xml saja juga tidak cukup karena TestCase dan fixture masih mengunci nama lama.

Sebelum izin test, usulkan perubahan terkoordinasi pada semua file di tabel ke satu target test baru yang disetujui, akun test terbatas, dan allowlist persis. Guard perlu memvalidasi identitas target sebelum operasi refresh/migration/data fixture, bukan hanya setelah aplikasi sudah diboot. Driver, host, port, database, DB_URL, credential role, cached config serta environment worker harus sesuai.

APP_ENV=testing hanya label, bukan batas hak akses database. Jangan memberi akun test akses ke campnesia, campnesia_testing atau campnesia_integration. Tidak ada file test diubah sekarang.

### 3.3 Migration dan jalur otomatis

15 migration mendefinisikan schema yang telah dirangkum Stage 3C-3: 20 tabel aplikasi/infrastruktur ditambah tabel metadata migrations Laravel. Ada rename harga rental_price -> price_per_day dan daily_rate -> price, penambahan payment/lifecycle/pickup/recommendation fields, FK dan index.

2026_11_12_153347_backfill_unpaid_order_deadlines.php:13–15 melakukan UPDATE data order. Persetujuan migration berarti perlu memahami bahwa bukan semua file hanya DDL, walaupun target baru yang kosong belum mempunyai order.

Risiko otomatis yang harus tetap dinonaktifkan:

- composer.json:38–44, script setup: install, pembuatan environment/key, migrate --force dan instalasi/build npm.
- composer.json:54–58, post-autoload-dump: package discovery dan filament upgrade menjalankan Artisan.
- composer.json:65–69, post-create-project-cmd: key, file SQLite dan migration.
- composer.json:50–53, script test: config clear dan test.
- routes/console.php:8 mendaftarkan pembatalan order terjadwal; menjalankan scheduler merupakan aktivitas tulis aplikasi.
- Test refresh/migration/fixture dapat mengubah atau membangun ulang tabel.

Instalasi berikutnya, jika disetujui, harus terpisah dari hook aplikasi dan memakai kontrol scripts/plugins nonaktif. Jangan menjalankan setup/create-project atau menganggap izin install adalah izin migration/seeder/test. Tidak mengedit composer.json pada audit.

## 4. Rekomendasi akun dan privilege

### 4.1 Pemisahan peran

| Peran yang diusulkan | Cakupan | Privilege minimum yang direncanakan | Larangan akses |
|---|---|---|---|
| Runtime aplikasi demo | Tabel aplikasi yang diperlukan dalam campnesia_integration saja | SELECT, INSERT, UPDATE, DELETE sesuai operasi fitur; tanpa hak mengelola schema |
| Migrator | campnesia_integration saja, dipakai manual pada jendela migration yang disetujui | SELECT, INSERT, UPDATE untuk metadata migration/backfill; CREATE, ALTER, INDEX dan REFERENCES untuk schema; kebutuhan final diperiksa terhadap SQL yang akan dihasilkan |
| Pengujian disposable | Hanya database test baru yang disetujui | DML dan DDL yang dibutuhkan test refresh/migration, termasuk DROP jika memang disetujui; tidak menjadi akun runtime |
| Administrator provisioning | Tindakan membuat schema/akun dan memberi/mencabut hak yang secara eksplisit disetujui | Dilaksanakan terpisah oleh pihak berwenang; tidak ditaruh pada environment runtime | Tidak dipakai aplikasi/web/worker sebagai identitas sehari-hari |

SELECT/INSERT/UPDATE/DELETE merupakan minimum jenis operasi praktis runtime untuk fitur existing yang membaca dan menulis data. Itu bukan alasan memberi seluruh hak pada server. Jika pembatasan per tabel diterapkan, sesuaikan kebutuhan aktual dan jangan memberi runtime hak tulis pada tabel migrations. Table-level grants lebih ketat daripada CRUD seluruh schema, khususnya untuk tabel infrastruktur yang tidak dipakai oleh driver file/sync. Jenis privilege MySQL dirujuk pada [MySQL 8.0: Privileges Provided](https://dev.mysql.com/doc/refman/8.0/en/privileges-provided.html).

Runtime memerlukan INSERT untuk akun/token/order/item/payment, UPDATE untuk profil/status/stok, dan DELETE untuk token/session/reset token serta operasi admin/lifecycle yang diizinkan. SELECT diperlukan untuk autentikasi, katalog, histori dan validasi. Scope tabel akhir mengikuti fitur yang benar-benar diaktifkan; jangan mencabut operasi wajib tanpa memeriksa caller.

Runtime tidak memerlukan CREATE, ALTER, DROP, INDEX, REFERENCES, CREATE USER, GRANT OPTION, FILE, PROCESS, SUPER atau hak administrasi global untuk alur existing. Jangan menambahkan hak tersebut untuk mengatasi error aplikasi tanpa diagnosis.

Migrator memerlukan REFERENCES pada parent table untuk membuat foreign key. ALTER TABLE juga membutuhkan CREATE dan INSERT pada tabel, bukan ALTER saja. DROP/DELETE diperlukan jika pekerjaan yang disetujui mencakup down/rollback atau pembongkaran schema; **jangan berikan otomatis untuk alur forward-only**. SQL aktual dan privilege final perlu ditinjau sebelum pelaksanaan. Rujukan: [MySQL 8.0: Privileges Provided](https://dev.mysql.com/doc/refman/8.0/en/privileges-provided.html), [ALTER TABLE](https://dev.mysql.com/doc/refman/8.0/en/alter-table.html).

Pembuatan database dilakukan administrator provisioning, bukan tanggung jawab aplikasi. Schema-scoped CREATE juga memiliki daya perubahan dalam namespace schema yang diberi izin; karena itu tidak diberikan pada runtime. Pembatasan privilege bukan pengganti persetujuan operasi.

### 4.2 Batas schema dan host harus literal

Semua akun baru yang diusulkan dibatasi ke akses lokal yang benar-benar cocok dengan koneksi 127.0.0.1. Host matching localhost versus 127.0.0.1 perlu diverifikasi melalui metadata akun yang disetujui; jangan otomatis membuat beberapa akun host atau memakai host wildcard.

Nama schema mengandung underscore. Pada MySQL 8.0, underscore/persen dalam grant tingkat database dapat diperlakukan sebagai wildcard tergantung konteks/partial_revokes. Saat provisioning kelak, pastikan nama target diperlakukan literal dan verifikasi grant efektif; backtick saja jangan dianggap cukup. Jangan mengubah partial_revokes global sebagai jalan pintas. Rujukan: [MySQL 8.0: GRANT, wildcard database](https://dev.mysql.com/doc/refman/8.0/en/grant.html).

Tidak memberi privilege global, wildcard schema, grant melalui role yang melebar, atau hak pada mysql.*. Akun runtime/migrator/test tidak boleh mempunyai akses ke campnesia dan campnesia_testing, termasuk melalui role atau grant global yang diwarisi. Audit grant pada tahap berikutnya harus mencakup jalur akses tersebut.

### 4.3 Mengapa root tidak ideal

Aplikasi hanya memerlukan operasi data pada satu target. Memakai identitas administratif memperbesar dampak salah konfigurasi, SQL yang keliru, test destruktif, atau kesalahan dependency. Pemisahan akun membuat salah sasaran ke schema existing ditolak oleh server.

Pemisahan ini rencana baru; Stage 3D tidak membaca credential, memeriksa password, membuat akun, mengganti password, mengubah plugin, atau menjalankan grant/revoke. Identitas akun konkret dan secret akan ditetapkan secara aman pada tahap yang disetujui, tanpa dimasukkan ke laporan.

## 5. Rencana isolasi database

| Sasaran | Pengendalian yang direncanakan | Bukti yang diperlukan sebelum penggunaan |
|---|---|---|
| Kandidat hanya memakai database integrasi | Environment kandidat sendiri + akun runtime tanpa hak di luar target | Verifikasi koneksi efektif, DATABASE(), identitas akun dan grant pada tahap yang diizinkan |
| campnesia tidak tersentuh | Tidak menjadi default/secondary connection, tidak diimpor/di-clone, tidak di-grant ke akun baru | Review config/grant/command scope; tidak memakai aplikasi sumber sebagai launcher |
| campnesia_testing tidak tersentuh | Tetap di luar scope grant dan test baru; test existing tetap ditahan | Semua hardcoded target test/worker/fixture sudah diselaraskan dan ditinjau sebelum test |
| Demo tidak rusak oleh test | Database test disposable yang berbeda dari database demo, dengan akun sendiri | Nama target test tidak sama dengan database demo atau kedua schema existing |
| Tidak ada mutation otomatis | Tidak menjalankan setup, install hooks aktif, test, scheduler atau startup migrasi | Review scripts, launcher dan daftar command yang akan dijalankan satu per satu |
| Cache/session/queue tidak mengarah ke sumber | Pertahankan driver awal file/file/sync bila disetujui dan gunakan path kandidat | Periksa override koneksi session/cache/queue, failed jobs, konfigurasi cache dan working directory |

Sebelum proses yang bisa menulis, lakukan preflight read-only yang disetujui untuk memastikan driver mysql, endpoint lokal, nama target literal, role akun dan schema efektif. Bila nilai kosong/berbeda atau target telah mempunyai data yang belum dikenal, hentikan; jangan fallback ke sumber, SQLite, atau akun administratif.

Untuk runtime, akun tidak mempunyai hak di luar target menjadi pengaman utama meskipun konfigurasi salah. Untuk migrator/test, target harus diperiksa **sebelum** bootstrap/command yang dapat menulis. Guard di aplikasi setelah bootstrap saja tidak cukup untuk mencegah efek provider/hook.

Cache konfigurasi dapat membuat perubahan environment tidak efektif. Saat ini cache kandidat hanya penanda, tetapi setelah instalasi harus ditinjau ulang. Pembersihan/pembuatan cache lewat Artisan pun merupakan eksekusi aplikasi yang memerlukan izin tahap terkait; tidak dilakukan sekarang.

Tidak membuktikan isolasi dengan mencoba INSERT/DELETE pada database lama. Verifikasi grant dan identitas dilakukan read-only pada tahap yang diizinkan. Tidak ada koneksi database dilakukan di audit rencana ini.

## 6. Risiko yang belum terselesaikan

1. Schema kandidat dan akun khusus belum dibuat; privilege nyata belum diaudit. Pemisahan yang direncanakan belum aktif.
2. campnesia_testing sudah ada dan mempunyai schema. Kepemilikan, isi dan kebijakan disposable-nya tidak diketahui; tidak boleh dianggap aman di-reset.
3. Nama target test baru, host akun, collation dan cakupan per-table grants belum diputuskan tim.
4. phpunit.xml, TestCase, concurrency worker dan fixture masih menargetkan testing existing. Ini penghambat izin test kandidat.
5. Fallback SQLite, DB_URL, environment warisan, cached config dan koneksi infrastruktur dapat menimbulkan salah target jika hanya mengandalkan satu nilai .env.
6. Dependency kandidat belum terpasang; SQL yang dihasilkan migration dan seluruh perilaku provider belum dibuktikan pada workspace baru.
7. DDL MySQL dapat melakukan implicit commit; kegagalan rangkaian migration tidak boleh diasumsikan dapat dibatalkan sebagai satu transaksi. Jika gagal, berhenti, catat keadaan schema baru dan minta keputusan pemulihan; jangan otomatis drop/recreate. Rujukan: [MySQL 8.0: Implicit Commit](https://dev.mysql.com/doc/refman/8.0/en/implicit-commit.html).
8. Database kosong belum cukup untuk demo: admin, katalog/stok, rekening simulasi dan pickup setting perlu rencana data nonpribadi. DatabaseSeeder saat ini hanya membuat user contoh, bukan seluruh kebutuhan demo.
9. Beberapa seeder katalog dapat memperbarui produk dan mengunduh foto. Menyetujui migration tidak berarti menyetujui semua seeder atau sumber data baru.
10. Backup folder project bukan backup MySQL terverifikasi. Bila perlu backup database existing, akses/export tersebut harus disetujui tersendiri; bukan alasan menyalin datadir aktif.

Tidak ada rekomendasi mengubah server global, membuka akses MySQL ke emulator/LAN, upgrade versi, atau menyalin transaksi/akun tim.

## 7. Urutan implementasi yang disarankan

Setiap langkah berikut merupakan usulan pekerjaan terpisah. Persetujuan satu langkah tidak otomatis mengizinkan langkah selanjutnya.

| Urutan | Hasil konkret yang dituju | Titik persetujuan dan batas |
|---|---|---|
| 1 | Tetapkan nama demo/test baru, charset/collation, role akun, host lokal dan scope grant | Persetujuan desain. Belum membuat apa pun |
| 2 | Preflight metadata terbaru: target belum dipakai, instance benar, grant rencana tidak melebar | Izin koneksi/query read-only bila diperlukan. Jika schema sudah ada dan tidak dikenal, berhenti |
| 3 | Provision database demo kosong dan akun runtime/migrator terpisah | **Izin eksplisit CREATE database/account dan grant yang terinci**; hanya target baru, tanpa mengganti password/grant akun lama |
| 4 | Siapkan dependency kandidat dari lock, tanpa hooks/plugins otomatis | **Izin instalasi dependency** tersendiri; bukan izin Artisan, migration, npm tambahan atau upgrade |
| 5 | Siapkan environment kandidat dan key baru secara aman; validasi target tanpa mutation aplikasi | **Izin perubahan .env/APP_KEY dan command validasi yang diperlukan**; tidak menyalin .env sumber |
| 6 | Jalankan tepat 15 migration forward pada schema demo yang telah dikonfirmasi kosong | **Izin migration** tersendiri; migrator dipakai hanya pada proses ini, tanpa fresh/reset/rollback/seed otomatis |
| 7 | Audit metadata pascamigration; target 21 tabel termasuk migrations, FK/index/kolom sesuai | Izin metadata read-only; jika berbeda atau gagal, berhenti dan laporkan |
| 8 | Siapkan data demo minimum yang disetujui, memakai fitur/katalog existing dan data sintetis | **Izin write/seeder tertentu**. Jangan mengimpor data pribadi atau transaksi sumber |
| 9 | Jalankan backend kandidat dengan akun runtime pada port HTTP 8000; Flutter tetap URL emulator yang disepakati | **Izin menjalankan aplikasi/demo**. Scheduler/job tidak otomatis diaktifkan |
| 10 | Rancang akun/schema testing disposable baru serta perbarui seluruh konfigurasi/guard/worker/fixture | **Izin provisioning test dan perubahan file test** terpisah; tidak menyentuh testing existing |
| 11 | Verifikasi isolasi target test, lalu test paling sempit yang disetujui | **Izin test** setelah semua gate lolos; demo dan schema existing tetap di luar scope |

Peralihan migrator -> runtime dilakukan dengan menjalankan proses migration memakai identitas khusus, bukan meninggalkan credential migrator di environment web atau otomatis mengganti .env berulang kali. Cara injeksi secret proses harus disetujui dan tidak mengekspos password melalui argumen/log.

Jika pengujian menjadi prasyarat sebelum demo, langkah 10–11 dijalankan sebelum langkah 9. Tidak ada alasan menjalankan test lama terlebih dahulu untuk “mencoba” database.

## 8. Tindakan yang membutuhkan persetujuan

- Nama schema/akun konkret, privilege final dan collation.
- Pembuatan database demo dan, bila disetujui, database test baru.
- Pembuatan akun, pemberian/pencabutan privilege atau perubahan autentikasi. Tidak ada perubahan akun existing yang diusulkan tanpa permintaan baru.
- Instalasi dependency serta eksekusi hook yang telah direview.
- Pembuatan/perubahan environment kandidat dan APP_KEY; penanganan cache yang membutuhkan Artisan.
- Migration, rollback/drop/reset bila kelak diperlukan, dan setiap tindakan pemulihan.
- Seeder/import/penulisan data demo tertentu; backup/export database jika diperlukan.
- Perubahan phpunit.xml, TestCase, test concurrency dan seluruh fixture terkait.
- Menjalankan test, aplikasi, scheduler atau job.

Laporan ini tidak menyertakan SQL CREATE USER/GRANT siap eksekusi, username/password, connection string bercredential, maupun isi .env. Seluruh privilege di atas adalah nama hak yang diusulkan, bukan grant yang sudah diberikan.

### Verifikasi akhir dan status

Stage 3D tidak membuka koneksi MySQL atau membaca data akun/transaksi/payment proof. Tidak menjalankan perintah aplikasi atau operasi Git. Source F/L/G, backup, .env/.env.example, konfigurasi MySQL/Laragon, dan file project sebelumnya tidak ditulis.

Snapshot awal 807 file kandidat, mengecualikan .git dan laporan baru ini, mempunyai digest gabungan path/SHA-256:

4bcec3c225ffb4ebdd653d2962654d1cecc70b9a22fbc4950164ffc6066e034e.

Verifikasi akhir berhasil: seluruh 807 file kandidat sebelumnya tetap memiliki digest gabungan yang sama. Hanya laporan baru ini ditambahkan. Pemeriksaan laporan tidak menemukan assignment password, URI berkredensial, private key atau signature service token. Rujukan privilege eksternal menggunakan manual resmi MySQL 8.0; tidak ada SQL dari dokumentasi yang dieksekusi.

**Status akhir: tetap read-only. Rencana selesai; tidak ada implementasi. Berhenti dan tunggu persetujuan pengguna.**
