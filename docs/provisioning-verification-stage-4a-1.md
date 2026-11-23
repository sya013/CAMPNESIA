# Campnesia UAS — Stage 4A.1: Migration Privilege & Secret Handling Verification

Tanggal: 22 November 2026, Asia/Jakarta. Workspace: `C:/hehe/campnesia/integration-workspace`.

Audit statis untuk demo lokal Flutter Android Emulator dan Laravel. Hanya laporan ini ditambahkan. Tidak membuka koneksi MySQL, menjalankan SQL, membaca credential `.env`, menghasilkan secret, memanggil API vault, atau menjalankan aplikasi, Artisan, Composer, migration, seeder, test maupun operasi Git.

## 1. Kesimpulan

| Aspek | Putusan | Batas pembuktian |
|---|---|---|
| Migrator Stage 4A | **CUKUP tanpa DROP untuk seluruh 15 `up()` forward yang diperiksa**, termasuk backfill dan pencatatan migration | Kecukupan statis berdasarkan source dan aturan MySQL 8.0.30; bukan hasil eksekusi atau verifikasi grant efektif |
| Runtime Stage 4A | **BELUM CUKUP untuk seluruh fitur existing** | Grant awal hanya USAGE. Bahkan paket table-level SELECT/INSERT/UPDATE tertunda belum mencakup DELETE wajib pada delapan tabel. Paket DELETE terpisah dalam Stage 4A belum boleh dianggap disetujui |
| Secret handling | **Siap diperiksa secara pasif; BELUM siap dinyatakan terverifikasi menyeluruh untuk provisioning** | Komponen Windows tersedia, tetapi executor, penangkapan result set, penulisan/pembacaan credential dan kerahasiaan log belum dibuktikan. Penyimpanan nyata tidak dapat dibuktikan tanpa tindakan tulis yang dilarang pada tahap ini |
| Escape underscore | **BENAR dalam file Stage 4A** | Dua scope database-level memuat tepat satu karakter backslash sebelum setiap underscore. Transport dan grant efektif belum diuji |

Tidak ditemukan migration forward yang memerlukan penambahan DROP. Tidak ada privilege baru diberikan atau perubahan pada rencana Stage 4A.

## 2. Bukti dan metode

Dokumen dasar dibaca: `docs/provisioning-plan-stage-4a.md` dan `docs/integration-database-plan-stage-3d.md`. Seluruh 15 file migration dibaca, termasuk isi lengkap setiap `up()`. `down()` dibedakan dari pekerjaan forward. Penelusuran runtime mencakup controller autentikasi/profil/akun, service rental/pembayaran/status/stok, model/policy, resource Filament, halaman workspace/settings dan konfigurasi nonrahasia.

`backend/composer.lock` menetapkan Laravel Framework **v13.40.0**, Sanctum **v4.3.3**, dan Filament **v5.11.2**. `backend/vendor/autoload.php` belum tersedia. Untuk memahami SQL/framework, audit juga membaca source vendor Laravel aktif di luar kandidat; metadata instalasinya menyatakan Framework v13.40.0 dan Sanctum v4.3.3, sesuai lock kandidat. Itu acuan tambahan, bukan bukti dependency kandidat sudah terpasang. Tidak menjalankan Composer untuk memeriksa versi.

Grammar resmi [Laravel v13.40.0 MySqlGrammar](https://raw.githubusercontent.com/laravel/framework/v13.40.0/src/Illuminate/Database/Schema/Grammars/MySqlGrammar.php) membedakan server MySQL sebelum 8.0.3 dari server yang mendukung `RENAME COLUMN`. Pada target 8.0.30, `renameColumn` menggunakan bentuk native; `change()` menggunakan MODIFY untuk perubahan definisi tanpa rename. Index/unique dan foreign key dapat menghasilkan ALTER terpisah setelah CREATE. Tidak menjalankan kompilasi migration melalui aplikasi.

Status server, akun, database, `partial_revokes`, konfigurasi efektif dan grant aktual **tidak diperiksa ulang**. Angka versi server 8.0.30 adalah target yang diberikan, bukan hasil koneksi baru.

## 3. Pemetaan operasi ke privilege MySQL 8.0.30

Kode singkat pada inventaris:

| Kode | Operasi | Privilege yang relevan |
|---|---|---|
| C | CREATE TABLE, termasuk kolom, primary key dan definisi awal | CREATE pada tabel/schema target |
| A | ALTER TABLE ADD COLUMN, MODIFY COLUMN, RENAME COLUMN, ADD INDEX/UNIQUE/PRIMARY atau ADD FOREIGN KEY | ALTER, CREATE, INSERT pada tabel; FK juga membutuhkan R pada parent |
| R | REFERENCES ketika membuat foreign key | REFERENCES pada tabel parent |
| S | SELECT metadata migration, predicate dan subquery | SELECT pada objek/kolom yang dibaca; metadata information_schema tunduk visibilitas privilege |
| I | INSERT catatan ke tabel migrations | INSERT pada migrations |
| U | UPDATE backfill | UPDATE pada kolom yang diubah dan SELECT pada kolom/tabel yang dibaca |

Aturan ALTER berasal dari [manual ALTER TABLE MySQL 8.0](https://dev.mysql.com/doc/refman/8.0/en/alter-table.html). Kebutuhan REFERENCES parent dijelaskan pada [foreign key constraints](https://dev.mysql.com/doc/refman/8.0/en/create-table-foreign-keys.html). UPDATE hanya membutuhkan hak tulis pada kolom yang diperbarui, dengan SELECT untuk pembacaan lainnya: [manual UPDATE](https://dev.mysql.com/doc/refman/8.0/en/update.html).

Pemisahan penting untuk operasi yang diminta dalam audit:

| Operasi | Ditemukan di `up()`? | Makna privilege |
|---|---|---|
| CREATE TABLE | Ya, 20 tabel aplikasi/infrastruktur | C; constraint/index tambahan yang dikompilasi menjadi ALTER mengikuti A/R |
| ALTER / ADD COLUMN | Ya, 13 pemanggilan Schema::table; 17 kolom baru pada tabel existing | A. Jumlah pemanggilan source bukan jumlah statement SQL akhir |
| MODIFY COLUMN | Ya, users.phone | A; tidak otomatis membutuhkan DROP |
| RENAME COLUMN | Ya, dua kolom | A; berbeda dari rename tabel |
| ADD INDEX / UNIQUE / PRIMARY | Ya, pada tabel baru dan role/payment_due_at | C bila inline CREATE; A bila ALTER. INDEX adalah hak untuk perintah index mandiri; grant Stage 4A juga sudah menyediakannya |
| ADD FOREIGN KEY | Ya, 14 FK | C/A pada child dan R pada parent |
| DROP COLUMN | Tidak | Jika kelak dilakukan melalui ALTER, larangan DROP saja tidak mencegah penghapusan kolom oleh akun yang memiliki A |
| DROP INDEX / PRIMARY | Tidak | ALTER penghapusan index berbeda dari DROP TABLE; hak INDEX juga memungkinkan operasi index mandiri |
| DROP FOREIGN KEY | Tidak | ALTER, bukan alasan otomatis memberi DROP TABLE |
| RENAME TABLE | Tidak | Memerlukan DROP pada tabel lama selain hak rename terkait; tidak ada pemicu ini dalam 15 `up()` |
| DROP TABLE / DROP DATABASE | Tidak | Memerlukan DROP; di luar scope forward ini |
| TRUNCATE / DROP PARTITION | Tidak | Memerlukan DROP; tidak diperlukan di sini |
| INSERT | Tidak ada DML INSERT eksplisit dalam `up()` | Framework tetap INSERT ke migrations saat mencatat keberhasilan |
| UPDATE | Ya, satu backfill | U dan S |
| DELETE / REPLACE | Tidak | Tidak ada kebutuhan DELETE forward dari source yang diperiksa |
| Raw DDL, view, trigger, routine, event, import, tablespace, SET global, explicit LOCK TABLES | Tidak | Tidak ada dasar memberi privilege terkait |

Tidak menghitung string `ON DELETE CASCADE/RESTRICT/SET NULL` sebagai eksekusi DELETE. Itu definisi perilaku relasi. Efek cascade baru terjadi ketika parent dihapus di kemudian hari.

## 4. Inventaris seluruh `up()`

Seluruh path berikut relatif terhadap `backend/database/migrations/`. Nomor setelah nama file menunjuk awal method `up()`.

| # | File dan lokasi | Operasi lengkap menurut kelompok schema/data | Privilege |
|---|---|---|---|
| 1 | `0001_01_01_000000_create_users_table.php:12` | CREATE users: identitas, email unique, password, verification, remember token, timestamps. CREATE password_reset_tokens: email PK, token, created_at. CREATE sessions: id PK, user_id index, alamat/client metadata, payload, last_activity index. user_id sessions hanya index, tanpa FK | C; A untuk index tambahan |
| 2 | `0001_01_01_000001_create_cache_table.php:12` | CREATE cache: key PK, value, expiration index. CREATE cache_locks: key PK, owner, expiration index | C/A |
| 3 | `0001_01_01_000002_create_jobs_table.php:12` | CREATE jobs: queue index, payload, attempts dan timestamp integer. CREATE job_batches: id PK, nama, counter, daftar failed IDs, options, waktu lifecycle. CREATE failed_jobs: uuid unique, connection/queue/payload/exception/failed_at, composite index connection+queue+failed_at | C/A |
| 4 | `2026_11_10_000001_add_profile_fields_to_users_table.php:9` | ALTER users ADD phone varchar(30) non-null default string kosong; ADD role enum customer/staff/admin default customer, index role | A |
| 5 | `2026_11_10_000002_create_catalog_tables.php:9` | CREATE categories: nama, slug unique, description, is_active index, timestamps. CREATE products: category_id FK ke categories RESTRICT, nama/slug unique/description, rental_price, stock, image, is_active index, timestamps | C/A/R categories |
| 6 | `2026_11_10_000003_create_order_tables.php:9` | CREATE orders: nomor unique, user_id FK users RESTRICT, request_key, rentang tanggal, total, status enum/index, timestamps, unique user_id+request_key, index start_date+end_date. CREATE order_items: order_id FK orders CASCADE, product_id FK products RESTRICT, snapshot nama produk/kategori, quantity, daily_rate, rental_days, subtotal, timestamps, unique order_id+product_id | C/A/R users, orders, products |
| 7 | `2026_11_10_135654_add_role_phone_address_to_users_table.php:9` | ALTER users ADD address text nullable. Nama file menyebut role/phone, tetapi `up()` hanya menambah address | A |
| 8 | `2026_11_10_140614_reconcile_campnesia_schema.php:9` | ALTER products RENAME COLUMN rental_price menjadi price_per_day (baris 12); ALTER order_items RENAME COLUMN daily_rate menjadi price (13); ALTER orders ADD notes text nullable (14); ALTER users MODIFY phone varchar(30), nullable, default NULL (15) | A, tanpa DROP |
| 9 | `2026_11_10_195003_create_personal_access_tokens_table.php:12` | CREATE personal_access_tokens: id, polymorphic tokenable_type+tokenable_id beserta composite index, name, token unique, abilities, last_used_at, expires_at index, timestamps. morphs bukan FK ke users | C/A |
| 10 | `2026_11_11_095728_create_dashboard_workspace_tables.php:12` | CREATE favorites: FK users dan products CASCADE, unique user+product. CREATE tasks: FK users CASCADE, title/due_date/flags, index user+completion. CREATE contacts: data kontak dan created_by nullable FK users SET NULL. CREATE internal_messages: sender/recipient nullable FK users SET NULL, subject/body. CREATE mailbox_entries: FK users/internal_messages CASCADE, folder/read/star/archive fields, unique user+message, composite user+folder+archive index. CREATE business_settings: identitas usaha, kontak/alamat/footer. Semua memakai id dan timestamps | C/A/R users, products, internal_messages |
| 11 | `2026_11_12_145500_add_transfer_payments.php:12` | ALTER orders ADD payment_due_at timestamp nullable/index. ALTER business_settings ADD bank_name, bank_account, bank_holder dengan default demo dan payment_demo boolean default true. CREATE payments: order_id FK orders RESTRICT, request_key, amount, proof_path, status index, snapshot bank, is_demo, review_note, reviewed_by nullable FK users RESTRICT, reviewed_at, timestamps, unique order+request | C/A/R orders, users |
| 12 | `2026_11_12_153347_backfill_unpaid_order_deadlines.php:11` | UPDATE orders.payment_due_at menjadi waktu eksekusi +24 jam; hanya status pending, deadline NULL, dan NOT EXISTS payments dengan order_id sesuai orders.id (baris 13–15) | U orders.payment_due_at; S orders dan payments |
| 13 | `2026_11_13_211142_add_mobile_rental_fields.php:12` | ALTER orders ADD payment_option varchar(20) nullable. ALTER business_settings ADD pickup_address, operating_hours, pickup_notes text nullable, admin_contact varchar(255) nullable | A |
| 14 | `2026_11_19_161436_add_account_anonymization_and_order_cancellation_reason.php:12` | ALTER users ADD anonymized_at timestamp nullable. ALTER orders ADD cancellation_reason text nullable | A |
| 15 | `2026_11_22_163659_add_recommended_for_to_products_table.php:12` | ALTER products ADD recommended_for JSON nullable. Tidak mengisi rekomendasi/data produk | A |

Hasil: 20 CREATE tabel dari migration, 14 definisi FK, dua rename kolom, satu perubahan definisi kolom, satu UPDATE backfill. Tabel `migrations` dibuat/dikelola framework secara terpisah, sehingga ekspektasi schema lengkap adalah 21 tabel, bukan 21 CREATE eksplisit di file migration.

## 5. Putusan migrator tanpa DROP

Grant Stage 4A pada baris 159–161 mencakup SELECT, INSERT, UPDATE, CREATE, ALTER, INDEX, REFERENCES pada schema demo literal. Semua kebutuhan C/A/R/S/I/U di atas tercakup, termasuk CREATE tabel migrations, SELECT nama/batch migration dan INSERT catatan keberhasilan. Penghapusan catatan migration untuk rollback tidak termasuk forward.

Bukti khusus versi **8.0.30**: [Sql_cmd_alter_table::execute, sql_alter.cc](https://github.com/mysql/mysql-server/blob/mysql-8.0.30/sql/sql_alter.cc#L219-L250) menambahkan pemeriksaan DROP untuk flag ALTER_DROP_PARTITION atau ALTER_RENAME. [Parser rename kolom, parse_tree_nodes.h](https://github.com/mysql/mysql-server/blob/mysql-8.0.30/sql/parse_tree_nodes.h#L3774-L3782) menggunakan ALTER_CHANGE_COLUMN. Dengan demikian dua rename pada migration rekonsiliasi tidak termasuk rename tabel yang memicu DROP. Perubahan users.phone juga merupakan perubahan kolom.

**Tidak ada migration atau operasi forward penyebab kebutuhan DROP yang ditemukan.** Tidak mengusulkan penambahan DROP, DELETE, ALL, role, hak global atau akses schema lain. Kecukupan ini hanya untuk urutan forward yang diaudit pada schema integrasi baru yang sudah disetujui. Tidak berlaku bagi migrate:fresh, reset, refresh, rollback, schema dump lain atau migration baru.

Grant schema-level tetap lebih luas daripada izin untuk tepat 15 file. CREATE/ALTER/INDEX dapat dipakai di luar operasi yang disetujui; ALTER bahkan dapat menghapus kolom walau tanpa DROP. Pembatasan proses dan allowlist migration tetap diperlukan. INDEX tersedia dalam rencana, tetapi source migration tidak menggunakan CREATE INDEX/DROP INDEX mandiri; jangan menyimpulkan semua ALTER index membutuhkan privilege INDEX tambahan.

### Temuan perubahan data dan risiko

1. **HIGH — Backfill benar-benar menulis order.** File #12 baris 13–15 mengubah deadline berdasarkan waktu eksekusi. Pada schema benar-benar kosong tidak ada order yang terkena; kondisi kosong belum dibuktikan pada tahap ini. Bila schema sudah berisi data, jumlah/order terdampak tidak diketahui. `down()` tidak memulihkan deadline lama. Rekomendasi: persetujuan backfill eksplisit dan hentikan bila target tidak sesuai kondisi yang disepakati.
2. **MEDIUM — Forward DDL mengubah definisi serta nilai bawaan.** File #4/#11 menambah kolom dengan default; row yang sudah ada akan membaca/memperoleh default sesuai perilaku ALTER. File #8 mengganti nama dua kolom dan mengubah nullability/default phone; tidak ada konversi ke tipe lebih sempit yang tampak, tetapi consumer nama lama akan gagal. Persetujuan migration bukan sekadar persetujuan CREATE tabel.
3. **MEDIUM — Tidak ada penghapusan row/tabel eksplisit dalam `up()`, tetapi bukan berarti seluruh file aman untuk rollback.** `down()` memiliki drop tabel/kolom dan rename balik; backfill tidak dibalik. Perubahan DDL MySQL juga tidak membentuk satu transaksi lintas seluruh migration yang dapat di-rollback utuh. Pemulihan kegagalan perlu keputusan baru.

## 6. Runtime: grant per tabel versus aplikasi

S/I/U/D berarti SELECT/INSERT/UPDATE/DELETE. Kolom grant di bawah adalah **paket runtime tertunda Stage 4A bagian 7**, bukan grant efektif yang sudah ada. Pada provisioning awal akun app direncanakan hanya USAGE.

| Tabel | Grant dasar tertunda | Operasi aplikasi yang ditelusuri | Penilaian |
|---|---|---|---|
| users | S/I/U | AuthController:20–38 register/login; ProfileController:21–24 update; AccountController:18–35 anonymize; PasswordResetController:48–58 reset; UserResource admin create/save | Cukup untuk kelompok ini; hard DELETE user dilarang UserPolicy:29–36 |
| password_reset_tokens | S/I/U | AuthController:23 DELETE saat register; AccountController:30 DELETE; broker forgot/reset SELECT, DELETE token lama lalu INSERT token baru dan DELETE setelah konsumsi | **Kurang D; U berlebih untuk jalur yang ditelusuri** |
| sessions | S | AccountController:35 dan PasswordResetController:58 DELETE berdasarkan user_id, meski driver file | **Kurang D**. S tetap relevan untuk pembacaan predicate DELETE; tidak memerlukan I/U jika driver file |
| personal_access_tokens | S/I/U | createToken register/login INSERT, bearer lookup SELECT, Sanctum last_used_at UPDATE; AuthController:43 logout DELETE, reset/anonymize tokens DELETE | **Kurang D** |
| categories | S/I/U | Katalog/validasi SELECT, resource admin create/edit; CategoryResource:63 DeleteAction tunduk CategoryPolicy dan relasi produk | **Kurang D untuk aksi hapus yang diizinkan** |
| products | S/I/U | Katalog/availability SELECT, admin create/stock edit; OrderService:40 dan PaymentService:31/72 locking read; ProductResource:113 DeleteAction sesuai policy | **Kurang D untuk aksi hapus yang diizinkan**; U juga mendukung lockForUpdate |
| orders | S/I/U | OrderService:78 CREATE, list/detail; PaymentService:86–88 dan OrderStatusService:32–46 UPDATE; cancel-unpaid command UPDATE bila kelak diaktifkan | Cukup untuk operasi yang ditelusuri; tidak ada kebutuhan D |
| order_items | S/I | OrderService:86 createMany, pembacaan stok/riwayat dan snapshot | Cukup; tidak ditemukan UPDATE/DELETE runtime langsung |
| payments | S/I/U | PaymentService:55 INSERT, :74 locking read, :84 review UPDATE; perhitungan paidAmount SELECT | Cukup; Storage::delete pada :60 menghapus file saat gagal, bukan row payments dan bukan alasan memberi D SQL |
| business_settings | S/I/U | PaymentService bank SELECT; WorkspacePage:223 upsert; PaymentSettings:90 updateOrCreate | Cukup; upsert dapat INSERT atau UPDATE |
| favorites | S/I | WorkspacePage:158–167 dan ProductResource:107–109 firstOrCreate atau DELETE toggle | **Kurang D** |
| tasks | S/I/U | WorkspacePage:215–217 create/edit, :238–243 flags UPDATE, :247–252 DELETE | **Kurang D** |
| contacts | S/I/U | WorkspacePage:218–220 create/edit, :247–252 DELETE | **Kurang D** |
| internal_messages | S/I | WorkspacePage:226 create, relasi message.sender/recipient untuk baca | Cukup; tidak ditemukan edit/delete message |
| mailbox_entries | S/I/U | WorkspacePage:227–228 INSERT sent/received; :263 dan :274–278 UPDATE read/star/archive | Cukup; archive berupa UPDATE, bukan DELETE |
| migrations | Tidak ada | Hanya migrator; bukan runtime web | Tepat tidak diberi hak runtime |
| cache/cache_locks | Tidak ada | Template memilih file; default config tanpa override justru database | Cukup hanya bila driver file efektif; driver database memerlukan review privilege tersendiri |
| jobs/job_batches/failed_jobs | Tidak ada | Template queue sync; config tetap menyediakan database queue, batching dan failed-job storage | Belum dicakup bila jalur tersebut diaktifkan; tidak boleh menganggap sync menonaktifkan setiap kemungkinan write framework |

Vendor acuan untuk broker: `Illuminate/Auth/Passwords/DatabaseTokenRepository.php:36–60,142–156` memakai INSERT dan DELETE, bukan UPDATE token. Sanctum `src/Guard.php:167–171` memperbarui last_used_at. Ini dibaca dari vendor Laravel aktif versi yang sama dengan lock, bukan dipanggil oleh kandidat.

DELETE memakai hak DELETE pada tabel dan SELECT bagi kolom yang dibaca, termasuk predicate: [manual DELETE](https://dev.mysql.com/doc/refman/8.0/en/delete.html). Jadi SELECT sessions tidak dinyatakan berlebih hanya karena aplikasi tidak memuat sesi lewat SELECT eksplisit.

`SELECT ... FOR UPDATE` membutuhkan SELECT serta salah satu UPDATE/DELETE/LOCK TABLES. Jalur locking users/products/orders/payments sudah memiliki UPDATE dalam rencana: tidak ada alasan memberi LOCK TABLES global. [MySQL locking reads](https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html).

### Kekurangan dan kelebihan yang dapat dipastikan

4. **HIGH — Paket runtime dasar belum melayani lifecycle utama.** Register selalu mencoba DELETE reset token, sehingga dapat gagal dan transaksi pendaftaran dibatalkan walau belum ada token. Logout tidak dapat mencabut bearer token. Reset/anonymize juga membutuhkan DELETE sessions/tokens. Ini kebutuhan kode yang tersedia, bukan dugaan visual.
5. **MEDIUM — Aksi hapus panel existing belum tercakup.** Kekurangan D pada categories/products/favorites/tasks/contacts membuat aksi yang sudah ada gagal ketika diizinkan policy. Delapan tabel kurang D persis sesuai paket opsional Stage 4A: personal_access_tokens, password_reset_tokens, sessions, categories, products, favorites, tasks, contacts. Paket itu cukup secara statis untuk kekurangan D yang ditemukan, tetapi tetap memerlukan persetujuan terpisah dan bukan grant yang sudah berlaku.
6. **LOW — UPDATE password_reset_tokens belum mempunyai kebutuhan yang terbukti.** Broker yang ditelusuri mengganti token melalui DELETE+INSERT. Rekomendasi review penghilangan U dari rencana final; jangan menjalankan REVOKE atau mengedit laporan lama. Hak table-level lain lebih luas daripada pembatasan per kolom/row, tetapi sesuai operasi fitur existing yang diperiksa; tidak mengklaim telah membuktikan minimum per kolom bagi seluruh dependency.
7. **HIGH bersyarat — Driver efektif belum dikunci.** `.env.example:19,24–25` memilih file/file/sync, tetapi config/session.php:21, cache.php:18 dan queue.php:16 memiliki fallback database. Tanpa konfigurasi efektif yang benar, grant runtime tidak mencukupi untuk sesi/cache/queue database. Jangan menyelesaikannya dengan memperluas privilege secara otomatis.

Tidak mengusulkan DELETE users/orders/order_items/payments/internal_messages/mailbox_entries. Cascade FK saat penghapusan parent harus tetap dipahami dalam persetujuan aksi terkait; hak akses tidak menggantikan policy dan perlindungan riwayat.

## 7. Windows Credential Manager: apa yang dapat dibuktikan sekarang

Pemeriksaan pasif pada sesi audit menemukan:

- Service Windows `VaultSvc`: **Running**, StartType **Manual**. Tidak di-start/restart atau diubah.
- `C:/Windows/System32/advapi32.dll` tersedia, FileVersion **10.0.26100.3624 (WinBuild.160101.0800)**. Hanya metadata file diperiksa, bukan pemanggilan ekspor API.
- Pencarian source kandidat di luar laporan tidak menemukan implementasi executor CredWrite/CredRead/Credential Manager. Usulan Stage 4A masih prosedur, bukan helper yang sudah dapat direview dan dinyatakan siap.

Menurut [Microsoft CredWriteW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credwritew), pemanggilan tersebut membuat atau memperbarui credential dan terkait logon session token saat ini. Maka memanggilnya dengan password kosong/dummy sekalipun tetap operasi tulis. Keberadaan DLL dan service berjalan tidak membuktikan logon session executor memiliki credential set atau operasi akan berhasil.

Pilihan jenis credential, nama target, persistence dan identitas proses belum ditetapkan dalam implementasi. [Microsoft CREDENTIALW](https://learn.microsoft.com/en-us/windows/win32/api/wincred/ns-wincred-credentialw) membedakan credential generic serta persistence per sesi, mesin, atau enterprise. Untuk rancangan lokal, generic dan persistence lokal dapat direview; LOCAL_MACHINE bukan berarti dapat dibaca semua user. Scope tetap identitas Windows yang menyimpan. Jangan memperlakukan vault sebagai isolasi dari seluruh proses yang berjalan dengan identitas pengguna yang sama.

| Pemeriksaan | Dapat dilakukan tanpa secret/account/write? | Status |
|---|---|---|
| Baca dokumentasi API, metadata DLL, status service | Ya | Selesai secara pasif |
| Review source executor untuk capture result set, exception sanitization, larangan stdout/log/clipboard/tempfile | Ya, bila source tersedia | Belum tersedia pada kandidat; belum terverifikasi |
| Menentukan label nonrahasia per instance/account, identitas Windows, persistence, kebijakan tidak menimpa credential lama | Dapat direncanakan/review tanpa tulis | Belum diimplementasikan; jangan menyimpulkan label bebas konflik tanpa pemeriksaan yang diizinkan |
| Membuktikan CredWrite sukses, kemudian CredRead mengembalikan nilai sama dan dapat dipakai proses Laravel | Tidak dapat dibuktikan dengan inspeksi pasif saja | Belum terverifikasi; memerlukan persetujuan tindakan tulis/baca terkontrol pada tahap lain |
| Membuktikan tiga password berbeda serta login MySQL | Tidak dalam batas tahap ini | Tidak dilakukan |
| Membuktikan tidak ada secret bocor ke transcript/logger/client/exception/server audit | Desain dapat direview; perilaku nyata belum dapat dibuktikan sekarang | Belum terverifikasi |

Tidak menjalankan cmdkey, tidak menginventarisasi/membaca credential yang tersimpan, tidak memanggil CredWrite/CredRead/CredDelete, dan tidak membuat nilai uji. Tidak ada password, verifier atau hash password yang dicatat.

8. **HIGH — Gate penyimpanan Stage 4A belum mempunyai bukti menyeluruh.** Persyaratan “buktikan penyimpanan aman sebelum membuat akun” harus dibedakan menjadi review pasif dan bukti operasi tulis-baca. Rekomendasi: review executor konkret serta cara menjalankannya tanpa output secret terlebih dahulu. Validasi penyimpanan yang menulis credential memerlukan persetujuan baru; tidak dilakukan sebagai jalan pintas audit. CredWrite dapat memperbarui target existing, sehingga mekanisme kelak harus berhenti pada konflik, bukan menimpa credential.

CREATE USER RANDOM PASSWORD mengembalikan secret melalui result set, bukan sekadar status sukses; jalur capture ke vault belum tersedia. [MySQL CREATE USER](https://dev.mysql.com/doc/refman/8.0/en/create-user.html). Bila akun telanjur dibuat lalu penyimpanan gagal, hentikan dan catat hanya identitas objek/status; pemulihan tidak boleh otomatis reset password, drop/recreate atau mencetak secret.

## 8. Verifikasi karakter escape Stage 4A

Pemeriksaan membaca teks UTF-8 file laporan dan menghitung karakter sebenarnya, bukan representasi JSON terminal atau tampilan Markdown.

| Lokasi Stage 4A | Scope SQL tersimpan | Jumlah backslash | Panjang run sebelum setiap underscore | Hasil |
|---|---|---|---|---|
| Baris 160 | `campnesia\_integration` diikuti `.*` | 1 | [1] | Benar |
| Baris 164 | `campnesia\_integration\_testing` diikuti `.*` | 2 | [1, 1] | Benar |

Setiap escape adalah karakter U+005C diikuti underscore U+005F. Tidak ditemukan underscore bebas atau backslash ganda pada dua scope database-level tersebut. Grant per tabel memakai qualifier literal `campnesia_integration` dengan nama tabel eksplisit; tidak ditambahkan backslash pada qualifier table-level itu.

Dengan asumsi `partial_revokes=OFF` seperti bukti tahap sebelumnya, pola database-level ter-escape sesuai [semantik GRANT MySQL](https://dev.mysql.com/doc/refman/8.0/en/grant.html). Audit hanya membuktikan byte/karakter file dan aturan statis. Tidak membuktikan transport SQL mempertahankannya, setting server masih sama, atau grant efektif benar; semua itu belum boleh diuji dengan koneksi pada tahap ini. Tidak ada perbaikan escape yang diperlukan pada laporan lama.

## 9. Persetujuan berikutnya dan kondisi berhenti

Urutan yang direkomendasikan, belum dieksekusi:

1. Terima hasil review statis: forward migrator cukup tanpa DROP; runtime belum lengkap; verifikasi secret masih mempunyai gate.
2. Putuskan paket DELETE runtime delapan tabel dan pengurangan UPDATE reset-token dalam rencana final. Ini keputusan privilege terpisah, bukan izin mengubah database sekarang.
3. Setujui penyiapan/review executor konkret, identitas Windows, label vault, persistence, deteksi konflik dan penanganan error. Tidak boleh mengandalkan argumen command line atau pencetakan result set.
4. Bila dibutuhkan, minta izin eksplisit untuk verifikasi credential store yang melakukan penulisan/pembacaan terkontrol. Jangan menyebut inspeksi pasif sebagai pengganti bukti tersebut.
5. Provisioning, koneksi preflight ulang, perubahan environment dan migration masing-masing tetap memerlukan izin tahap berikutnya. Target harus schema integrasi literal; existing campnesia/campnesia_testing tetap dilindungi. Akun migrator tidak menjadi akun aplikasi.

Hentikan jika objek/credential target sudah ada dengan kepemilikan tidak jelas, instance/versi/partial_revokes berbeda, grant melebar, executor/logging tidak aman, penyimpanan gagal, atau SQL aktual keluar dari operasi yang direview. Jangan menambah privilege atau menjalankan pemulihan otomatis.

## 10. Integritas dan batas pemeriksaan

Snapshot awal mencakup **810 file kandidat sebelumnya**, mengecualikan `.git` dan path laporan baru ini. Digest gabungan path/SHA-256:

`d8611ea7992f90ec90492a4cb01a90dc9abae81cdbf8d22f4a6e9955d32d4e98`

Verifikasi akhir berhasil: jumlah 810 file kandidat sebelumnya dan digest gabungannya identik dengan snapshot awal. Hanya laporan baru ini ditambahkan. Pemeriksaan teks laporan tidak menemukan assignment credential, URI bercredential atau private key; laporan juga direview agar tidak memuat password/token autentikasi nyata. Tidak ada file sumber F/L/G, backup, migration, konfigurasi atau dokumen lama yang ditulis. Pembacaan vendor Laravel aktif hanya untuk acuan versi/implementasi. Tidak ada SQL, provisioning, secret storage atau pengujian runtime yang dilakukan.

Belum diperiksa: grant efektif terkini, isi schema target, SQL hasil eksekusi Laravel kandidat, perilaku dependency setelah instalasi, identitas logon executor, keberhasilan vault dan kerahasiaan logging nyata. Kesesuaian statis tidak menyatakan fitur berjalan.

**Status akhir: audit read-only terhadap sistem; hanya laporan baru ditambahkan. Berhenti dan menunggu persetujuan pengguna.**
