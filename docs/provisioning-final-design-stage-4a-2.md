# Campnesia UAS — Stage 4A.2: Final Runtime Privilege & Secret Executor Design

Tanggal: **23 November 2026**, Asia/Jakarta. Workspace: `C:/hehe/campnesia/integration-workspace`. Target desain: MySQL 8.0.30, TCP `127.0.0.1:3306`.

## 1. Putusan dan ruang lingkup

**Masih ada blocker sebelum provisioning awal boleh dijalankan.** Rancangan privilege dan spesifikasi executor di bawah cukup konkret untuk meminta keputusan desain serta persetujuan menyiapkan executor. Namun executor belum tersedia untuk direview, penyimpanan secret belum dibuktikan, jaminan tidak menimpa label mempunyai batas API, dan keamanan transport belum dipastikan. Jangan menganggap laporan ini sebagai izin provisioning.

| Bagian | Putusan |
|---|---|
| Runtime minimum | Cukup secara statis untuk skenario D0 yang didefinisikan di bawah; belum diuji runtime dan belum diberikan |
| Fitur tambahan | Paket terpisah; tidak semuanya diperlukan untuk demo rental |
| Migrator | Tetap terpisah, SELECT/INSERT/UPDATE/CREATE/ALTER/INDEX/REFERENCES pada schema demo literal; kesimpulan forward tanpa DROP dari Stage 4A.1 tetap berlaku |
| Testing | SELECT/INSERT/UPDATE **tidak cukup** bagi suite database existing; konfigurasi/guard/worker sekarang juga salah sasaran untuk desain baru |
| Secret executor | Spesifikasi saja, bukan implementasi executable atau bukti keberhasilan Credential Manager |

Laporan ini merevisi usulan, **tanpa mengedit Stage 4A, Stage 4A.1 atau Stage 3D**. Tidak membuka koneksi MySQL; tidak menjalankan SQL, Git, aplikasi, test, Composer, Artisan, migration atau seeder; tidak membaca credential `.env`; tidak menghasilkan password; tidak memanggil Credential Manager. Hanya laporan baru ini ditulis.

### Skenario D0 yang diusulkan, perlu keputusan pengguna

Registrasi, login, profil, katalog/detail/availability, checkout dan pembuatan order, upload bukti transfer, verifikasi pembayaran admin, perubahan status pickup/ongoing/completed, riwayat/detail order, informasi pickup, dan logout. Panel admin boleh melihat dashboard, daftar kategori/produk/stock dan order/payment, tetapi **bukan** membuat/menghapus katalog atau menggunakan modul workspace tambahan. Akun admin, katalog, dan business settings sudah disiapkan melalui tahap data demo yang mendapat izin terpisah; akun runtime minimum bukan alat provisioning data.

Forgot/reset password dan anonymization akun **tidak termasuk D0**. Begitu salah satunya dipilih, tambahkan paket A yang sesuai. Kontak, tugas, inbox dan aksi favorit juga tidak termasuk. Ini usulan batas demonstrasi, bukan keputusan tim yang diasumsikan sudah ada.

Tidak mendemonstrasikan suatu fitur **tidak menonaktifkan route, tombol, atau halaman**. Source tetap menyediakan aksi tersebut. Bila aksi di luar paket dipanggil, dapat terjadi penolakan privilege/error aplikasi. Jangan menggunakan error SQL sebagai mekanisme penonaktifan yang layak ditampilkan. Jika tim menghendaki seluruh UI bebas error ketika semua tombol diklik, pilih paket yang mencakup fitur itu atau setujui pembatasan UI pada tahap implementasi lain.

## 2. Dasar bukti

Dokumen Stage 4A, Stage 4A.1 dan Stage 3D dibaca kembali. File aplikasi terkait controller, services, models, policies, Filament resources/pages/views, dan konfigurasi nonrahasia dibandingkan dengan operasi yang sudah dilaporkan. Audit test membaca PHPUnit, TestCase, seluruh 32 file PHP dalam tests, 10 seeder, dan 12 factory secara statis. Tidak menjalankannya.

Lock kandidat menetapkan Laravel Framework **v13.40.0**, Sanctum **v4.3.3**, dan Filament **v5.11.2**. Kandidat belum memiliki vendor/autoload pada audit sebelumnya; tidak ada instalasi pada tahap ini. Source framework resmi versi yang sama dipakai untuk menjelaskan perilaku refresh database. Referensi `file:baris` berikut relatif terhadap `backend/`, kecuali disebutkan lain.

S/I/U/D berarti SELECT/INSERT/UPDATE/DELETE. Hak per tabel memungkinkan seluruh kolom/row tabel itu; policy aplikasi tetap wajib. Tidak ada pembatasan row atau kolom yang otomatis diperoleh hanya karena grant lebih sempit daripada schema-level.

## 3. Inventaris operasi dan keputusan per tabel

| Tabel | S/I/U/D aktual dan lokasi pemanggil | D0 dan hak yang dapat dihilangkan | Risiko jika diberikan |
|---|---|---|---|
| password_reset_tokens | S melalui broker dan predicate; D di `app/Http/Controllers/Api/V1/AuthController.php:23`, `AccountController.php:30`, serta broker forgot/reset. I oleh database token broker saat membuat reset token. Tidak ditemukan U | **S,D wajib D0** karena register melakukan DELETE walau row belum ada. I hanya paket reset; U dihilangkan | S membaca token reset tersimpan; D dapat membatalkan reset, I dapat mengganti state token. Tidak memberi akses tabel users secara otomatis |
| sessions | D berdasarkan user_id di `PasswordResetController.php:58`, `AccountController.php:35`; S relevan untuk kolom predicate. Driver database, jika dipakai, juga S/I/U/D oleh session handler | Tidak diberi pada D0 dengan driver file. **S,D wajib** bila reset atau anonymization dipilih, meskipun sesi normal file. I/U hanya jika driver database disetujui tersendiri | D dapat mencabut sesi pengguna lain bila aplikasi disalahgunakan; file session sendiri tidak otomatis terhapus oleh DELETE row database |
| personal_access_tokens | S lookup bearer; I createToken di AuthController register/login; U last_used_at oleh Sanctum Guard; D logout `AuthController.php:43`, reset `PasswordResetController.php:57`, anonymize `AccountController.php:34` | **S,I,U,D wajib D0**; tidak dapat menghapus D sambil menjanjikan logout mencabut token | Akses ke hash token, penerbitan/pencabutan sesi dan perubahan metadata token |
| categories | S katalog/filter/relasi/dashboard; I/U create/edit resource; D `app/Filament/Resources/Categories/CategoryResource.php:63`, `app/Policies/CategoryPolicy.php:30` | D0 S saja; I/U/D paket B | I/U dapat mengubah katalog; D merusak katalog bila guard aplikasi gagal. Policy hanya admin dan kategori tanpa produk; FK products RESTRICT tetap berlaku |
| products | S katalog/stock/checkout; U edit stok `ProductResource.php:86–93`; S FOR UPDATE di `app/Services/OrderService.php:40`, `PaymentService.php:31,72`, `OrderStatusService.php:34`; I create resource; D `ProductResource.php:113`, ProductPolicy:30 | **S,U D0**. U tetap diperlukan untuk locking read, bukan hanya bila edit stok ditampilkan. I/D paket B | U table-level juga memungkinkan perubahan stok/harga/nama; D produk hanya admin tanpa order_items, FK riwayat RESTRICT. Penghapusan parent dapat cascade favorites |
| favorites | S ikon/label/aria pada `ProductResource.php:98–105`, juga `resources/views/filament/pages/workspace.blade.php:118`; I/D toggle pada ProductResource:107–109 dan WorkspacePage:158–167; tidak ada U | **S D0 pendukung daftar produk/stock**. I/D paket D; U dihilangkan | S membaca preferensi pengguna; D menghapus favorit. SELECT diperlukan walaupun tombol favorit tidak diklik |
| tasks | S rows WorkspacePage:130–133; I/U saveForm:215–217; U flags:238–243; D deleteRecord:247–252 | Seluruhnya hanya paket E. D dapat dihilangkan hanya jika aksi hapus tidak digunakan; bukan full CRUD | Mengubah/menghapus tugas. Scope pemilik bergantung guard aplikasi |
| contacts | S rows WorkspacePage:134; I/U saveForm:218–220; D deleteRecord:247–252 | Seluruhnya hanya paket E. Menghilangkan D berarti tidak mendemonstrasikan hapus | Kontak dapat dibaca/diubah/dihapus, termasuk data kontak bersama panel |
| users | S auth, validasi, owner order, panel; I AuthController:21; U ProfileController:24, password reset:56, AccountController:31–33, admin UserResource:77,97. Tidak ada hard D yang diizinkan UserPolicy:29–36 | **S,I,U D0**. Fitur manage user juga memakai hak yang sudah ada; tidak perlu grant baru. D selalu tidak diberikan | Table-level S mencakup hash password; I/U mencakup role dan data identitas. Pemisahan role admin/customer dilakukan policy, bukan oleh akun DB bersama |
| orders | S list/detail/reservasi; I OrderService:78; U pembayaran PaymentService:86–88 dan OrderStatusService:32–46; scheduler CancelUnpaidOrders:40 bila kelak diaktifkan. Tidak ada D runtime yang diperlukan | **S,I,U D0**. D tidak diberikan. Scheduler tidak otomatis diizinkan oleh grant | I/U memengaruhi reservasi, status dan nilai transaksi; akses lebih luas daripada kolom yang diubah service |
| order_items | S reservasi/history; I `OrderService.php:86` createMany; tidak ditemukan U/D langsung runtime | **S,I D0**; U/D tidak diberikan | Snapshot harga/nama/quantity dapat ditulis saat order dibuat. Dapat terhapus lewat FK CASCADE jika parent order dihapus; itulah sebabnya D orders tidak diberikan |
| payments | S histori/perhitungan; I `PaymentService.php:55`; U review:84; locking read:74; tidak ada SQL D. Storage::delete pada :60 adalah cleanup file gagal | **S,I,U D0**; D tidak diberikan | Status/amount/proof_path adalah data finansial. Hak SQL bukan izin membaca/menghapus file bukti secara langsung |
| business_settings | S bank PaymentService:18, pickup PickupInfoController:13, settings mount; I/U `WorkspacePage.php:223` upsert, `PaymentSettings.php:90` updateOrCreate; tidak ditemukan D | **S D0** dengan data siap sebelumnya. I/U paket C; D tidak diberikan | I/U dapat mengganti tujuan transfer, identitas usaha dan informasi pickup; wajib admin pada UI |
| internal_messages | S message.sender/recipient di WorkspacePage rows:136 dan selectedMessage:288; I send:226; tidak ditemukan U/D | S/I paket F; tidak diberikan di D0 | Membaca pesan dan mengirim pesan internal; tidak perlu hak hapus/edit untuk perilaku existing |
| mailbox_entries | S rows:136–140 dan openMessage:261; I send:227–228; U read/star/archive di :263,274–278; tidak ditemukan D | S/I/U paket F; tidak diberikan di D0. Archive adalah UPDATE | Mengubah keterbacaan/arsip/flag pesan dan mailbox penerima; tidak menghapus pesan |

Rujukan broker/Sanctum pada Stage 4A.1 tetap berlaku: DatabaseTokenRepository membuat token melalui DELETE+INSERT; Sanctum memperbarui last_used_at. Tidak ditemukan dasar UPDATE password_reset_tokens. Untuk DELETE bersyarat, kolom predicate dapat membutuhkan SELECT: [MySQL DELETE](https://dev.mysql.com/doc/refman/8.0/en/delete.html). Untuk FOR UPDATE, SELECT bersama UPDATE sudah memenuhi kebutuhan tanpa menambah LOCK TABLES: [MySQL locking reads](https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html).

### 3.1 Runtime minimum demo D0

| Tabel | Grant final D0 | Alasan tidak bisa dikurangi dalam D0 |
|---|---|---|
| users | S,I,U | Register, auth/profil, owner lock dan auth web |
| password_reset_tokens | S,D | Cleanup reset token saat register; D tidak berarti fitur reset ikut dipilih |
| personal_access_tokens | S,I,U,D | Terbit, lookup, last_used_at, pencabutan logout |
| categories | S | Katalog, relasi produk dan dashboard |
| products | S,U | Katalog/stock dan locking checkout/payment/status |
| favorites | S | Rendering ikon produk admin dan halaman stock/pricing yang membaca favorites |
| orders | S,I,U | Checkout, riwayat, verifikasi dan lifecycle rental |
| order_items | S,I | Snapshot rental dan perhitungan availability |
| payments | S,I,U | Upload record dan verifikasi |
| business_settings | S | Data transfer/pickup yang sudah disiapkan |

DashboardReport memakai orders/order_items/products/categories/users, bukan tasks/contacts/inbox. Tidak ditemukan query modul tugas/kontak/pesan yang wajib pada dashboard. Namun dependency dinamis pihak ketiga dan rendering nyata belum diuji. Listing produk adalah alasan spesifik SELECT favorites tetap masuk D0; bila tim memilih demo tanpa listing/stock admin sama sekali, hak pendukung itu dapat ditinjau ulang.

### 3.2 Runtime fitur tambahan, sebagai penambahan terhadap D0

| Paket | Tambahan hak | Syarat dan konsekuensi bila tidak dipilih |
|---|---|---|
| A1 forgot + reset password | I password_reset_tokens; S,D sessions | D reset-token dan D access-token sudah D0. Tanpa ini broker/reset dapat gagal; layanan email dan URL reset tetap perlu audit konfigurasi terpisah |
| A2 anonymization akun | S,D sessions | Tidak perlu I reset-token hanya untuk anonymization. Users U serta token D sudah D0. Tidak memberi D users. Menyimpan riwayat order/payment dengan identitas anonim |
| B katalog create/edit/delete | I,U,D categories; I,D products | Products U sudah D0. D hanya untuk aksi hapus yang diizinkan policy/FK; jika hanya create/edit, D dapat tidak dipilih dengan konsekuensi aksi hapus tidak digunakan |
| C pengaturan usaha/pembayaran/pickup | I,U business_settings | Menyimpan settings, termasuk membuat row jika belum ada; tanpa paket ini hanya melihat data siap pakai |
| D favorit | I,D favorites | Toggle menghapus row yang sudah ada, bukan UPDATE. Tanpa D tidak dapat mendemonstrasikan unfavorite |
| E1 tugas | S,I,U,D tasks | Paket CRUD penuh; boleh hanya S atau S/I/U jika skenario benar-benar hanya baca atau tambah/edit |
| E2 kontak | S,I,U,D contacts | Sama: hapus merupakan hak/aksi terpisah, bukan kebutuhan otomatis untuk baca |
| F inbox internal | S,I internal_messages; S,I,U mailbox_entries | Mengirim dua mailbox dan read/star/archive; tidak memerlukan D pada kedua tabel |
| G manage users | Tidak ada grant baru | D0 sudah S/I/U users. Tetap wajib policy/admin; account hard delete tetap dilarang |

Hak D pada categories/products tidak memerlukan D favorites hanya untuk cascade engine. Hak D favorites tetap dibutuhkan oleh toggle langsung aplikasi. Mengizinkan akun DB bersama bukan berarti setiap role aplikasi boleh memakai operasi yang sama.

### 3.3 Tidak diberikan

| Hak/objek | Alasan |
|---|---|
| UPDATE password_reset_tokens | Tidak ada kebutuhan aktual yang terbukti |
| DELETE users, orders, order_items, payments | Anonymization memakai UPDATE; riwayat rental/pembayaran dipertahankan |
| UPDATE/DELETE internal_messages; DELETE mailbox_entries | Tidak ada caller existing; archive memakai UPDATE |
| UPDATE favorites | Toggle adalah INSERT/DELETE |
| Runtime access migrations | Hanya migrator yang mencatat migration |
| Runtime access cache/cache_locks/jobs/job_batches/failed_jobs | D0 memakai file/file/sync; jalur database queue/batch/failed-job perlu review terpisah sebelum dipakai |
| Runtime I/U sessions | D0 file session. S,D paket A hanya untuk cleanup lifecycle |
| Hak DDL termasuk CREATE/ALTER/INDEX/REFERENCES/DROP, hak global, GRANT OPTION, role | Tidak dibutuhkan runtime; migrator terpisah. Tidak ada scope ke schema testing/existing |

Tidak ada REVOKE yang diusulkan terhadap akun existing. Ini desain akun baru, bukan instruksi menyunting grant lama. Table-level S/I/U yang tetap diberikan memang memungkinkan tindakan lebih luas daripada caller tertentu; pengetatan per kolom bukan bagian desain ini.

## 4. Revisi SQL usulan runtime — tidak dieksekusi

Host akun sementara tetap `'campnesia_app'@'localhost'` berdasarkan rancangan Stage 4A dan bukti tahap sebelumnya; koneksi tetap TCP 127.0.0.1. Belum diverifikasi ulang. Tidak membuat akun host kedua atau wildcard. **Jangan menjalankan grant sebelum tabel ada**, identitas dan grant awal bersih terverifikasi, dan persetujuan migration serta grant runtime diperoleh. Akun app pada provisioning database kosong tetap USAGE saja; jangan memberinya CREATE untuk memaksa grant tabel yang belum ada.

Qualifier database di grant **table-level** adalah nama literal biasa, tanpa escape underscore. Escape `\_` pada pola **database-level** migrator/testing di Stage 4A tidak diubah. Semantik scope: [MySQL GRANT](https://dev.mysql.com/doc/refman/8.0/en/grant.html).

### D0: sepuluh grant minimum

```sql
GRANT SELECT, INSERT, UPDATE ON `campnesia_integration`.`users`
TO 'campnesia_app'@'localhost';
GRANT SELECT, DELETE ON `campnesia_integration`.`password_reset_tokens`
TO 'campnesia_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON `campnesia_integration`.`personal_access_tokens`
TO 'campnesia_app'@'localhost';
GRANT SELECT ON `campnesia_integration`.`categories`
TO 'campnesia_app'@'localhost';
GRANT SELECT, UPDATE ON `campnesia_integration`.`products`
TO 'campnesia_app'@'localhost';
GRANT SELECT ON `campnesia_integration`.`favorites`
TO 'campnesia_app'@'localhost';
GRANT SELECT, INSERT, UPDATE ON `campnesia_integration`.`orders`
TO 'campnesia_app'@'localhost';
GRANT SELECT, INSERT ON `campnesia_integration`.`order_items`
TO 'campnesia_app'@'localhost';
GRANT SELECT, INSERT, UPDATE ON `campnesia_integration`.`payments`
TO 'campnesia_app'@'localhost';
GRANT SELECT ON `campnesia_integration`.`business_settings`
TO 'campnesia_app'@'localhost';
```

### Tambahan: hanya paket yang disetujui

Blok berikut adalah menu paket, **bukan satu batch untuk seluruhnya**. Jika A1 dan A2 dipilih bersama, grant sessions cukup satu kali.

```sql
-- A1: forgot/reset; bukan kebutuhan anonymization saja.
GRANT INSERT ON `campnesia_integration`.`password_reset_tokens`
TO 'campnesia_app'@'localhost';
-- A1 atau A2: cleanup sessions.
GRANT SELECT, DELETE ON `campnesia_integration`.`sessions`
TO 'campnesia_app'@'localhost';

-- B: katalog penuh; DELETE dapat dikeluarkan dari paket jika hapus tidak dipilih.
GRANT INSERT, UPDATE, DELETE ON `campnesia_integration`.`categories`
TO 'campnesia_app'@'localhost';
GRANT INSERT, DELETE ON `campnesia_integration`.`products`
TO 'campnesia_app'@'localhost';

-- C: settings.
GRANT INSERT, UPDATE ON `campnesia_integration`.`business_settings`
TO 'campnesia_app'@'localhost';

-- D: toggle favorit.
GRANT INSERT, DELETE ON `campnesia_integration`.`favorites`
TO 'campnesia_app'@'localhost';

-- E1: tugas CRUD.
GRANT SELECT, INSERT, UPDATE, DELETE ON `campnesia_integration`.`tasks`
TO 'campnesia_app'@'localhost';
-- E2: kontak CRUD.
GRANT SELECT, INSERT, UPDATE, DELETE ON `campnesia_integration`.`contacts`
TO 'campnesia_app'@'localhost';

-- F: kirim/baca/arsip pesan.
GRANT SELECT, INSERT ON `campnesia_integration`.`internal_messages`
TO 'campnesia_app'@'localhost';
GRANT SELECT, INSERT, UPDATE ON `campnesia_integration`.`mailbox_entries`
TO 'campnesia_app'@'localhost';
```

Tidak ada DROP/global/role/grant option, hak migrations, atau DELETE histori pada SQL runtime di atas. Berbeda dari Stage 4A, D reset-token/access-token merupakan kebutuhan eksplisit D0; delapan DELETE tidak lagi dipaketkan seolah semuanya wajib. Grant users U bukan izin menjalankan anonymization tanpa memilih A2 dan menyetujui skenarionya.

## 5. Strategi testing: tahan eksekusi sampai isolasi selesai

### 5.1 Fakta yang diverifikasi dari source

Terdapat **27 file *Test.php**: 25 Feature, 1 Unit dan 1 Integration. Sebanyak **22** memakai LazilyRefreshDatabase, dan **2** memakai DatabaseMigrations. Unit ExampleTest hanya assert true, bukan pemeriksaan database. Dua file Feature lain tidak memakai trait refresh; itu tidak membuktikan bebas akses DB karena bootstrap/route dapat memakai aplikasi.

| Lokasi | Kondisi sekarang dan akibat |
|---|---|
| `phpunit.xml:26–33` | Memaksa mysql, database **campnesia_testing**, host/port lokal, username administratif, dan DB_URL kosong. Bukan target baru |
| `tests/TestCase.php:11–17` | Guard hanya memeriksa driver dan nama **campnesia_testing**, sesudah parent createApplication. Tidak memeriksa akun/instance/host/URL/socket/role dan justru menolak target baru |
| `tests/Feature/ConcurrentApiOrderTest.php:15,28–36` | DatabaseMigrations; child environment mengunci nama lama dan akun administratif. Token bearer test diteruskan lewat argv; jangan gunakan pola argv itu untuk secret DB/executor |
| `tests/Integration/ConcurrentOrderTest.php:13,19–22,39–43` | DatabaseMigrations dan dua worker; environment target lama ditulis ulang. Folder Integration belum tercantum dalam testsuites PHPUnit; tidak otomatis termasuk suite default |
| `tests/Fixtures/concurrent-order.php:11–12`, `concurrent-api-order.php:10–11` | Guard worker mengizinkan nama lama; tidak cukup mengganti phpunit.xml saja |
| `tests/Fixtures/flutter-browser.php:12–13`, `dashboard-browser.php:19–24` | Bootstrap aplikasi lalu guard nama lama/testing; fixture membuat user/katalog/order/pesan dan membutuhkan target kosong. Nilai autentikasi uji yang tertanam tidak disalin ke laporan atau dipakai untuk provisioning |
| Feature PasswordRecovery, AccountLifecycle, Workspace, ResourceTables | Factory/fixture DML dan panggilan lifecycle/delete panel. Suite tidak sebatas SELECT atau rollback transaksi |
| Seeder/factory tests | Menulis dan memperbarui data katalog. Tidak ditemukan explicit TRUNCATE dalam source test/seeder yang diperiksa |

Pada Laravel v13.40.0, [LazilyRefreshDatabase](https://raw.githubusercontent.com/laravel/framework/v13.40.0/src/Illuminate/Foundation/Testing/LazilyRefreshDatabase.php) menunda pemanggilan RefreshDatabase sampai query/transaksi pertama; tidak menghilangkan DDL. [RefreshDatabase](https://raw.githubusercontent.com/laravel/framework/v13.40.0/src/Illuminate/Foundation/Testing/RefreshDatabase.php) dapat menjalankan migrate:fresh lalu transaksi. [DatabaseMigrations](https://raw.githubusercontent.com/laravel/framework/v13.40.0/src/Illuminate/Foundation/Testing/DatabaseMigrations.php) menjalankan migrate:fresh sebelum dan migrate:rollback saat teardown. Semuanya hanya dibaca, tidak dijalankan.

### 5.2 Hak testing yang direkomendasikan

| Jenis pengujian | SELECT/INSERT/UPDATE awal cukup? | Kebutuhan dan keputusan |
|---|---|---|
| Unit murni tanpa bootstrap/database | Bukan prasyarat | Tidak perlu koneksi/credential DB; belum dijalankan pada audit |
| Feature DML pada schema siap, tanpa trait refresh | Tidak untuk seluruh fitur | D diperlukan untuk auth token/reset/session dan CRUD hapus. Membutuhkan skenario/cleanup baru yang direview; bukan suite existing tanpa perubahan |
| 22 kelas lazy refresh | **Tidak** | DDL forward CREATE/ALTER/REFERENCES dan index, DROP untuk pembongkaran tabel migrate:fresh, DML termasuk DELETE. Transaksi tidak menghilangkan fresh awal |
| Dua kelas DatabaseMigrations/concurrency | **Tidak** | Fresh membuat ulang schema; rollback menjalankan down/drop tabel/kolom dan DELETE log migrations. Worker sendiri memakai DML, bukan izin migrasi mandiri |

Untuk menjalankan suite database existing setelah perbaikan isolasi, usulan hak praktis akun `campnesia_test@localhost` adalah **SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX, REFERENCES**, serta **DROP yang memerlukan justifikasi/persetujuan destruktif tersendiri**, hanya pada `campnesia_integration_testing`. DROP dibutuhkan agar mekanisme fresh/rollback existing berfungsi; jangan memberikan otomatis atau menyertakannya pada runtime/migrator demo. Tidak ada kebutuhan terverifikasi bagi CREATE USER, grant option, role, FILE, hak administrasi global, akses schema demo/existing, atau TRUNCATE eksplisit baru.

DROP pada schema test dapat menghapus tabel dan schema test itu sendiri; CREATE/ALTER juga berdaya destruktif. Hanya data sintetis disposable boleh ada. Alternatif tanpa DROP memerlukan perubahan strategi test dan kontrol cleanup yang direncanakan/direview tersendiri; tidak cukup menganggap trait existing akan melewati fresh.

Tidak menyertakan SQL grant testing siap-eksekusi dalam laporan ini. Desain awal SELECT/INSERT/UPDATE boleh tetap pasif, tetapi **bukan akun siap suite**.

### 5.3 Guard yang harus disiapkan sebelum test apa pun

1. **Allowlist identitas lengkap**, bukan sekadar nama mengandung `testing`: APP_ENV=testing, driver mysql, TCP 127.0.0.1:3306, database persis `campnesia_integration_testing`, akun campnesia_test dengan host efektif yang disetujui. Tolak secara eksplisit campnesia_integration, campnesia, campnesia_testing, akun administratif/migrator/runtime dan koneksi alternatif.
2. Perbarui sebagai satu kelompok phpunit.xml, TestCase, kedua file concurrency, empat fixture, launcher/worker terkait dan konfigurasi efektif. Jangan menjalankan di tengah perubahan parsial. DB_URL/DB_SOCKET/read-write connections/connection overrides dan config cache harus tidak mengalihkan target. Guard awal sebelum bootstrap/pemicu query dan guard konfigurasi efektif sebelum traits/DDL sama-sama diperlukan; guard setelah bootstrap saja terlambat untuk dependency/provider yang dapat membuka koneksi.
3. Pemeriksaan metadata read-only mendatang sebelum DDL: server/port, DATABASE(), CURRENT_USER(), role dan grant efektif harus cocok, tidak memiliki akses ke schema terlindungi. Jangan menaruh kredensial administratif dalam proses test. Bila metadata tidak dapat diverifikasi, berhenti. Tidak melakukan pemeriksaan tersebut pada audit ini.
4. Constraint privilege menjadi lapisan utama: campnesia_test tidak mempunyai grant global, role/proxy yang memperluas hak, ataupun hak pada demo/existing. Salah sasaran harus gagal sebelum mutation. Pernyataan “tidak pernah menyentuh” tidak boleh bergantung hanya pada string guard PHP.
5. Satu sesi suite yang memegang lock eksklusif database test. **Jangan memakai runner parallel otomatis atau membuat schema suffix worker** pada desain dua-database ini. Dua worker concurrency internal memakai schema test yang sama hanya dalam satu test yang disiapkan parent; tidak menjalankan migrate:fresh secara bersamaan atau paralel dengan suite/fixture lain. Tunggu semua child selesai sebelum cleanup/rollback.
6. Child menerima konfigurasi yang sudah divalidasi dan hanya credential testing melalui jalur in-memory/process environment terkontrol yang mendapat izin; jangan lewat argv, output fixture, exception dump atau env dump. Lingkungan child bukan penyimpanan secret yang kuat. Token bearer test di argv existing perlu diperbaiki sebelum pola concurrency dianggap aman; data sintetis saja tidak membuat argv cocok untuk secret.
7. Cache/session test array, mail array dan queue sync; storage fake/kandidat sementara terisolasi untuk payment proof, bukan file sumber/demo. Fixture/seeder tertentu memerlukan izin tulis selain izin menjalankan PHPUnit. Integrasi di luar suite default harus ditambahkan/dipanggil hanya setelah isolasi sama berlaku.

Semua butir adalah rekomendasi implementasi tahap lain. **Tidak ada guard atau konfigurasi test yang diubah sekarang.** Blocker testing tidak otomatis melarang provisioning schema kosong, tetapi melarang klaim “environment siap test” atau eksekusi test setelah provisioning awal.

## 6. Spesifikasi secret executor

### 6.1 Teknologi dan status ketersediaan

Usulan: **utilitas desktop C# .NET 10, WinExe, satu proses pendek**, memakai **MySqlConnector 2.5.0** untuk protocol/result set MySQL dan P/Invoke Unicode API Windows (`CredReadW`, `CredWriteW`, `CredFree`) tanpa paket vault tambahan. Bentuk WinExe tidak membuat console output secret dan tidak memerlukan script PowerShell berisi secret. UI status hanya label/status nonrahasia. Tidak menambahkan dependency ke Laravel/Flutter.

Versi 2.5.0 adalah usulan pin yang tercantum pada [panduan resmi instalasi MySqlConnector](https://mysqlconnector.net/overview/installing/), bukan klaim package telah terpasang. Persetujuan dependency, restore/build helper dan review versi/API tetap diperlukan. Audit hanya menemukan folder SDK .NET **10.0.404**, runtime .NET dan WindowsDesktop **10.0.15** pada Program Files; tidak menjalankan dotnet, restore, build atau helper. Folder tidak membuktikan toolchain sukses dipakai.

Executor belum ditemukan pada source kandidat. Tidak ada implementasi executable dibuat pada tahap ini. Menentukan WinExe tidak membuktikan kerahasiaan dengan sendirinya; jalur exception/logging/library tetap harus diaudit.

### 6.2 Identitas, label dan credential

Gunakan **identitas Windows interaktif pemilik demo**, SID yang disetujui dan dicatat hanya sebagai metadata pada tahap implementasi, bukan SYSTEM/service identity/akun Windows lain. Tidak menaikkan privilege Windows. Identitas Windows pemilik vault berbeda dari akun MySQL yang sedang dibuat. Laravel kelak perlu launcher pembaca label yang berjalan dengan SID tersebut; tidak otomatis dapat membaca vault dari PHP dan tidak boleh menganggap penyimpanan ini sudah mengonfigurasi `.env`.

| Akun MySQL usulan | Label nonrahasia usulan |
|---|---|
| campnesia_app@localhost | `Campnesia/UAS/integration/127.0.0.1:3306/campnesia_app@localhost/v1` |
| campnesia_migrate@localhost | `Campnesia/UAS/integration/127.0.0.1:3306/campnesia_migrate@localhost/v1` |
| campnesia_test@localhost | `Campnesia/UAS/integration/127.0.0.1:3306/campnesia_test@localhost/v1` |

Jenis **CRED_TYPE_GENERIC**, persistence **CRED_PERSIST_LOCAL_MACHINE**: bertahan pada mesin ini untuk pengguna yang sama; bukan akses semua user dan tidak memilih enterprise roaming. Blob menyimpan password saja dengan encoding UTF-16LE serta panjang byte eksplisit; UserName menyimpan nama akun nonrahasia; label menyimpan endpoint. Jangan menambahkan password, hash password, token atau connection string ke nama/comment/atribut. Definisi persistence dan generic credential: [Microsoft CREDENTIALW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/ns-wincred-credentialw).

Label/host/instance tidak boleh diturunkan dari input bebas lalu disisipkan ke SQL. Gunakan allowlist tiga akun dan dua database yang disetujui. Versi label bukan nomor yang dinaikkan otomatis ketika konflik; konflik menghentikan proses sampai keputusan pengguna.

### 6.3 Sumber autentikasi administrator dan transport

Executor tidak membaca `.env` sumber/kandidat atau mencoba password alternatif. Untuk implementasi mendatang, autentikasi administratif dapat dimasukkan melalui dialog native **CredUIPromptForCredentialsW** dengan generic credentials, always-show UI, DO_NOT_PERSIST, tanpa save checkbox, tanpa prefill password dan tanpa pencetakan nilai. Ini input bertopeng ke memory proses, bukan password dalam teks prompt/chat/argumen shell. Pilihan dialog tersebut memerlukan persetujuan metode autentikasi; tidak dipanggil pada audit. [Dokumentasi CredUI](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-creduipromptforcredentialsw).

Identitas administratif yang dimasukkan harus sesuai metode/akun yang disetujui sebelumnya. Dialog batal atau login gagal berarti berhenti; tidak menyimpan admin credential ke vault, tidak mencoba username/host/password lain. Jangan memakai login Windows sebagai bukti autentikasi MySQL.

Connection builder hanya ada di memory, endpoint loopback tunggal, no redirection/failover, no default database saat pemeriksaan awal, **Pooling=false**, **PersistSecurityInfo=false**, tanpa logger/trace/debug/result dump. Rancangan default transport **SslMode=VerifyFull**, dengan chain kepercayaan dan identitas sertifikat yang cocok untuk 127.0.0.1. Ketersediaan TLS/certifikat MySQL saat ini **belum diverifikasi**. Bila gagal, jangan downgrade ke plaintext atau menerima sertifikat apa pun secara otomatis. Penggunaan koneksi loopback tanpa TLS memerlukan keputusan risiko eksplisit terpisah; audit tidak mengubah konfigurasi TLS. Opsi connector dirujuk pada [MySqlConnector connection options](https://mysqlconnector.net/connection-options/).

### 6.4 Urutan API dan deteksi konflik

Semua langkah berikut **desain masa depan**, bukan tindakan audit:

1. Validasi approval manifest nonrahasia: SID, endpoint/versi/identitas instance yang diharapkan, tiga account-host, dua database, label, charset/collation dan daftar grant terpilih. Helper tidak memuat file SQL bebas atau mengakses remote.
2. Pegang named mutex dengan scope SID+instance dan ACL pemilik; gagal/abandoned mutex berarti berhenti dan rekonsiliasi state. Ini menghindari dua executor yang kooperatif berjalan bersamaan.
3. Sebelum mutation database/akun, untuk **ketiga label exact** panggil CredReadW(CRED_TYPE_GENERIC, Flags=0). Hanya ERROR_NOT_FOUND berarti tidak ada label. Bila ditemukan, jangan membaca/menampilkan isi blob; zero buffer secret yang diterima lalu CredFree dan berhenti. Error logon/access/parameter bukan “not found”. Tidak melakukan CredEnumerate atau membaca vault umum. [Microsoft CredReadW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credreadw).
4. Preflight MySQL metadata yang mendapat izin harus membuktikan instance, ketiadaan target akun pada seluruh host relevan, ketiadaan database target, grant/role yang tidak melebar dan transport yang disetujui. Setiap konflik berarti berhenti sebelum mutation. Database kosong dibuat oleh tahap provisioning eksplisit, bukan API vault.
5. Tepat sebelum menulis masing-masing credential, ulang pemeriksaan label tidak ada saat mutex masih dipegang. **CredWrite tidak memiliki opsi atomic create-if-absent yang didokumentasikan.** Ia dapat memperbarui pasangan TargetName+Type yang sama. Mutex tidak melindungi aplikasi lain dengan SID yang sama yang tidak mengikuti mutex. Jika syarat pengguna menuntut jaminan no-overwrite terhadap writer nonkooperatif, mekanisme ini belum dapat memenuhi jaminan tersebut; perlu keputusan desain lain. Jangan menyamarkan check-then-write sebagai operasi atomik. [Microsoft CredWriteW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credwritew).
6. Setelah preflight lolos dan izin provisioning ada, jalankan **satu** CREATE USER RANDOM PASSWORD dari allowlist, tanpa IF NOT EXISTS dan tanpa SQL literal password. Baca result set melalui reader internal; validasi tepat satu hasil akun/host sesuai dan password nonkosong. Tutup/dispose reader sebelum mengirim statement berikutnya pada koneksi tersebut. Jangan dump semua kolom, serialisasi reader, atau memasukkannya ke output. Schema hasil/error tidak sesuai berarti berhenti; akun mungkin sudah tercipta. Perilaku hasil didokumentasikan pada [MySQL CREATE USER](https://dev.mysql.com/doc/refman/8.0/en/create-user.html).
7. Bandingkan secret baru dengan secret akun yang sudah dibuat dalam run ini memakai buffer di memory; bila sama, berhenti tanpa membuat ulang/mengganti password. Simpan buffer pembanding hanya sampai tiga akun terverifikasi, lalu bersihkan. Tidak menyimpan hash pembanding ke disk.
8. CredWriteW credential baru, Flags=0; jangan gunakan CRED_PRESERVE_CREDENTIAL_BLOB sebagai trik no-overwrite. Validasi return/error code saja. Setelah sukses, CredReadW label exact, cocokkan username/type/persistence/panjang dan blob dengan secret di memory, lalu bersihkan buffer dan CredFree. Tidak mengirim secret ke console/clipboard/file.
9. Uji login akun baru menggunakan secret yang **dibaca kembali** ke memory, tanpa default schema sebelum hak schema tersedia. Pada akun USAGE, verifikasi login dan CURRENT_USER/identitas server melalui metadata; jangan memaksa USE database yang belum boleh diakses atau memberi privilege ekstra hanya untuk verifikasi. Setelah grant yang disetujui, validasi scope/role secara read-only. Tidak memakai INSERT/DROP pada schema terlindungi untuk “menguji isolasi”.
10. Grant yang dipilih diberikan pada fase terpisah setelah penyimpanan dan login terverifikasi. D0 runtime table-level tetap setelah migration terpisah; bukan dilakukan saat database kosong. Bersihkan seluruh buffer/koneksi dan tampilkan status nonrahasia; release mutex.

CredRead/CredWrite/CredFree di atas **tidak dipanggil pada Stage 4A.2**. Tidak ada credential uji dibuat atau isi vault diakses.

### 6.5 Pseudocode non-executable

Blok ini sengaja berupa spesifikasi, bukan C#/PowerShell yang dapat dijalankan.

```text
REQUIRE explicit phase approval, approved SID, fixed endpoint and manifest
ACQUIRE exclusive cooperative lock; STOP on conflict or abandoned lock
FOR every planned label:
    REQUIRE exact credential lookup says NOT_FOUND; otherwise STOP
OBTAIN approved administrator authentication through masked, nonpersistent UI
VERIFY server identity, secure transport, object absence, grant/role scope
PERFORM only the provisioning object steps explicitly approved for this phase
FOR each allowlisted account, sequentially:
    MARK state = CREATE_NOT_SENT
    EXECUTE one server-generated-random-password account creation
    MARK state = CREATE_SENT_OUTCOME_POSSIBLY_UNKNOWN
    CAPTURE and validate result internally; no printing or raw serialization
    MARK state = ACCOUNT_CREATED_SECRET_IN_MEMORY
    REQUIRE password distinct from earlier accounts in this run
    REQUIRE label still absent while lock held
    WRITE generic local-machine credential
    MARK state = VAULT_WRITE_CONFIRMED
    READ exact credential, compare privately, verify login without DML
    MARK state = LOGIN_VERIFIED
    APPLY only approved grants for this phase; verify metadata
ON any error or cancellation:
    SHOW only fixed stage/account/status/error-code identifiers
    STOP; no automatic retry, revoke, drop, password rotation or credential deletion
FINALLY:
    WIPE owned mutable secret buffers; free native credential buffers
    DISPOSE readers, commands, connections and authentication buffers
    RELEASE lock; close process
```

### 6.6 Buffer, exception dan logging

Buffer milik executor harus mutable, sesingkat mungkin masa hidupnya. Clear byte/char buffers memakai **CryptographicOperations.ZeroMemory** dan zero area blob native yang dimiliki sebelum CredFree; memakai allocator/free yang sesuai untuk buffer dialog. CredFree hanya untuk alokasi yang dikembalikan API credential, bukan untuk pointer sembarang. [ZeroMemory .NET](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.cryptographicoperations.zeromemory?view=net-10.0), [CredFree](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credfree).

Provider dapat membuat immutable strings untuk hasil random password/autentikasi. Membuang reference atau Dispose **tidak menjamin** salinan itu terhapus, juga tidak membersihkan buffer internal provider/OS. Tidak menjanjikan zeroization penuh .NET. Jangan membuat tambahan copy melalui interpolation, JSON, DataTable debug view, ToString credential, exception.ToString, stack dump, connection-string logging atau variable watch. Aplikasi pendek tanpa pooling memperkecil masa hidup, bukan bukti seluruh copy lenyap.

Exception dipetakan ke kode/status tetap dan nama akun/label nonrahasia; jangan menampilkan Message/InnerException/stack/query/result mentah. Tangani top-level exception dan error asynchronous tanpa fallback dialog berisi exception detail. Tidak ada console logging, SQL client batch, PowerShell transcript interaktif berisi nilai, history bercredential, clipboard, temporary SQL/script secret, automatic telemetry atau file log. Peluncuran helper hanya path/opsi nonrahasia. Kebijakan debugger/crash dump, instrumentasi dan logging MySQL perlu diperiksa sebelum run; jangan mematikan konfigurasi global mesin/server diam-diam.

### 6.7 Kegagalan parsial dan batas keamanan

| Keadaan | Tindakan yang harus dilakukan |
|---|---|
| Label/database/account sudah ada sebelum mulai | Berhenti; tidak menimpa, mengambil alih, IF NOT EXISTS, atau menaikkan versi label otomatis |
| Network timeout setelah CREATE dikirim, hasil tidak diketahui | Berhenti; anggap outcome ambigu. Tidak mengirim ulang CREATE atau membuat password alternatif |
| Akun tercipta tetapi result set tidak valid/secret hilang sebelum simpan | Akun mungkin ada tanpa secret yang dapat dipakai. Berhenti dengan status objek saja; reset/drop membutuhkan persetujuan baru |
| CredWrite gagal atau proses berhenti sebelum readback | Berhenti; outcome vault dapat perlu pemeriksaan khusus. Tidak menghapus credential maupun akun otomatis |
| Readback/login gagal | Tidak memberi grant tambahan; tidak mencoba host/plugin/password lain; simpan status nonrahasia untuk keputusan pemulihan |
| Akun pertama selesai lalu akun kedua gagal | Jangan menganggap seluruh provisioning rollback. Pertahankan objek sukses dan hentikan; pemulihan ditentukan pengguna |
| Grant gagal setelah sebagian berhasil | Catat hanya grant/object/status nonrahasia; tidak REVOKE/drop/ulang batch otomatis |

Windows Credential Manager bukan pertahanan terhadap seluruh proses ber-SID sama, administrator OS, malware/keylogger, debugger, dump/pagefile/hibernation, atau kebocoran server. Secret store dan MySQL bukan satu transaksi atomik. Fresh label + mutex + recheck mengatasi konflik yang terlihat dan executor kooperatif, **bukan jaminan bebas race universal**. Tidak ada verifikasi storage nyata pada tahap ini; secret handling masih mempunyai blocker operasional.

## 7. Keputusan dan kondisi berhenti sebelum provisioning

### Keputusan yang masih membutuhkan persetujuan eksplisit

1. Setujui D0 atau tentukan paket A–G yang akan didemonstrasikan, khususnya apakah fitur reset/anonymization/hapus katalog/tugas/kontak masuk scope. Pilihan tersebut menentukan grant final, bukan asumsi semua fitur aktif.
2. Setujui DELETE minimum pada reset-token/access-token dan DELETE tambahan yang benar-benar dipilih, tanpa UPDATE reset-token maupun DELETE histori.
3. Setujui implementasi/review executor .NET terisolasi, versi MySqlConnector, proses restore/build, identitas Windows, label/persistence, metode admin input dan cara launcher runtime kelak membaca secret. Belum ada izin menginstal package atau menulis helper.
4. Putuskan penerimaan batas no-overwrite terhadap proses nonkooperatif. Jika jaminan atomik absolut diwajibkan, proposal CredWrite ini belum memenuhi; jangan provisioning dengan klaim jaminan tersebut.
5. Putuskan dan verifikasi transport autentikasi yang aman; TLS endpoint 127.0.0.1 belum terbukti. Tidak ada fallback plaintext otomatis.
6. Berikan izin terpisah untuk validasi vault terkontrol yang benar-benar menulis/membaca credential. Mock/pemeriksaan statis helper dapat direview tanpa secret nyata, tetapi tidak membuktikan round-trip store.
7. Provisioning database/akun/grant awal, migration, grant runtime setelah tabel ada, environment/APP_KEY, data demo, aplikasi, perubahan test dan setiap test tetap fase berizin tersendiri. DROP testing hanya melalui persetujuan destruktif khusus; tidak termasuk provisioning awal minimum.

### Blocker saat ini

- **BLOCKER provisioning secret:** belum ada executor konkret untuk direview dan belum ada bukti penyimpanan/readback/login aman. Desain saja bukan kesiapan eksekusi.
- **BLOCKER keputusan:** scope demo/paket final, SID/method input, batas race credential dan kebijakan transport belum disetujui.
- **BLOCKER preflight terkini:** keberadaan objek, grant/roles, identitas server dan label saat provisioning belum diperiksa ulang. Audit ini memang dilarang mengaksesnya.
- **BLOCKER testing, terpisah dari pembuatan schema kosong:** nama/akun database lama masih dipaksa di beberapa jalur; hak DDL/DELETE/DROP dan guard baru belum disiapkan.

Hentikan sebelum mutation jika approval tidak spesifik, objek/label sudah ada, instance/SID/transport berbeda, grant tidak dapat diverifikasi atau melebar, dependency/executor tidak sesuai review, konflik/no-overwrite tidak dapat dipenuhi sesuai keputusan, atau ada error yang membutuhkan tindakan pemulihan. Jangan melakukan provisioning sambil “mencoba dulu”.

**Rekomendasi berikutnya:** minta keputusan desain D0/paket tambahan dan persetujuan menyiapkan executor untuk review. Belum merekomendasikan persetujuan eksekusi provisioning awal tanpa menyelesaikan blocker di atas.

## 8. Integritas file dan batas akhir

Snapshot awal **811 file kandidat sebelumnya**, mengecualikan `.git` dan path laporan baru ini, menggunakan gabungan path relatif serta SHA-256 isi. Digest:

`f71c5353dfa2d05f23d68dd2b6bb6452f33be5ba7f6aa6dc980bd872bc60b2af`

Pembandingan akhir berhasil: **811 file kandidat sebelumnya tetap mempunyai digest yang identik** dengan snapshot awal. Hanya laporan baru ini ditambahkan. Pemeriksaan statis atas dua blok SQL menemukan 20 grant table-level (10 D0 dan 10 tambahan), seluruhnya akun app lokal dan schema demo, tanpa hak DDL/global, tabel migrations, UPDATE reset-token atau DELETE histori. Pemeriksaan teks tidak menemukan assignment credential, URI bercredential atau private key; tidak ada nilai autentikasi nyata yang disalin ke laporan. Tidak ada source/config/migration/test/report lama, sumber asli, atau backup yang ditulis. SQL di atas hanya teks usulan; pseudocode bukan implementasi executable. Tidak ada koneksi atau perubahan database dan tidak ada API Credential Manager yang dipanggil.

Belum diperiksa secara runtime: fitur aplikasi, grant/server/objek terkini, TLS, vault, hasil restore/build executor, perilaku logging dan isolasi test setelah perubahan. **Status akhir: hanya laporan baru ditambahkan; berhenti dan menunggu persetujuan pengguna.**
