# Campnesia UAS: MySQL Read-Only Metadata Audit

Stage 3C-3. Tanggal: 22 November 2026, Asia/Jakarta.

Workspace: C:/hehe/campnesia/integration-workspace. Target: Laragon MySQL pada 127.0.0.1:3306.

## 1. Kesimpulan

**Koneksi TCP lokal dan autentikasi berhasil.** MySQL 8.0.30 merespons query metadata. Schema campnesia dan campnesia_testing benar-benar terdaftar sebagai dua schema terpisah pada instance yang sama; masing-masing mempunyai 21 BASE TABLE InnoDB, 178 kolom, 57 index termasuk primary key, dan 14 foreign key.

Seluruh 15 nama migration kandidat tercatat pada kedua tabel migrations. Metadata kolom, index, dan foreign key yang diperiksa sama antara kedua schema. Tidak ditemukan perbedaan struktur terhadap hasil akhir 15 migration kandidat dalam aspek yang diperiksa.

campnesia_integration tidak terdapat pada daftar schema yang terlihat oleh akun audit. Tidak membuat database tersebut atau menghubungkan Laravel kandidat ke schema mana pun.

Hasil ini adalah bukti konektivitas dan metadata saat pemeriksaan, **bukan bukti fitur Laravel berjalan**, isi data demo benar, database sehat menyeluruh, atau test aman dijalankan.

## 2. Koneksi, autentikasi, dan identitas server

### Metode

Satu koneksi PDO MySQL melalui PHP Laragon CLI yang sudah tersedia, host 127.0.0.1 dan port 3306, timeout koneksi 3 detik. Tidak menjalankan aplikasi Laravel, vendor autoloader aplikasi, Artisan, atau executable server MySQL.

Credential dibaca dalam memori dari konfigurasi Laravel sumber lokal C:/laragon/www/campnesia/.env yang secara statis ditujukan untuk MySQL localhost/3306. File tidak disalin atau diubah. Tidak ada password literal dalam argumen command line, script audit, laporan, atau file baru. Nilai credential tidak dicetak. Tidak meminta password interaktif karena konfigurasi lokal sudah tersedia.

CURRENT_USER() mengembalikan root@localhost. Ini identitas akun autentikasi, bukan password. Hak akses rinci tidak di-query atau diubah; jangan menganggap audit terlindungi oleh akun dengan privilege read-only. Pembatasan audit dilaksanakan melalui daftar query SELECT/SHOW yang digunakan.

### Hasil server

| Metadata | Nilai yang dibaca |
|---|---|
| VERSION() | 8.0.30 |
| CURRENT_USER() | root@localhost |
| DATABASE() | NULL; tidak memilih default database dan tidak menjalankan USE |
| port | 3306 |
| hostname | LAPTOP-6V0EO0CS |
| datadir | C:/laragon/data/mysql-8/ |
| character_set_server | utf8mb4 |
| collation_server | utf8mb4_0900_ai_ci |

Identitas dan variabel di atas merupakan hasil query server pada tahap ini, menggantikan ketidakpastian metadata server dari tahap sebelumnya. Collation adalah default server; collation setiap tabel/kolom tidak termasuk query yang dilakukan.

### Hubungan dengan pemeriksaan listener sebelumnya

Pembacaan netstat pada awal tahap ini masih tidak memperlihatkan LISTENING 3306. Instruksi terbaru memerintahkan audit koneksi setelah TCP lokal berhasil dan tidak lagi menjadikan tampilan listener OS sebagai gerbang wajib. Koneksi yang dilakukan benar-benar berhasil ke 127.0.0.1:3306.

Dengan demikian, ketidakmunculan pada enumerasi OS tidak cukup untuk menyimpulkan MySQL tidak menerima koneksi. Penyebab tepat perbedaan tampilan tersebut tetap belum ditentukan; tidak mengubah firewall, bind, port, atau service untuk mengatasinya.

## 3. Daftar schema yang terlihat

information_schema.SCHEMATA mengembalikan 13 schema:

- Target audit: campnesia, campnesia_testing.
- Nama terkait Campnesia lain yang terlihat: campnesia-backend, campnesia_test. Tidak diaudit tabel atau datanya karena bukan tiga target tahap ini.
- Schema aplikasi lain yang hanya terlihat namanya: andika, asmaraloka_kaharsadb, futsal_booking, jelajah_jateng, dan satu schema bernama futsal_booking dengan satu spasi di awal.
- Empat schema sistem: information_schema, mysql, performance_schema, sys. Tidak membaca isi tabel sistem akun/privilege.

campnesia_integration tidak terlihat. Kesimpulan ini berdasarkan daftar schema untuk akun yang terautentikasi; audit tidak membaca tabel privilege untuk membuktikan hak visibilitas global secara terpisah.

## 4. Perbandingan database target

| Aspek | campnesia | campnesia_testing | campnesia_integration |
|---|---|---|---|
| Terlihat sebagai schema logis | Ya | Ya, schema terpisah | Tidak terlihat |
| Tabel | 21 BASE TABLE | 21 BASE TABLE | Tidak diperiksa |
| Engine | Semua InnoDB | Semua InnoDB | Tidak diperiksa |
| Jumlah kolom total | 178 | 178 | Tidak diperiksa |
| Index unik berdasarkan nama per tabel, termasuk primary | 57 | 57 | Tidak diperiksa |
| Foreign key | 14 | 14 | Tidak diperiksa |
| migrations tersedia | Ya | Ya | Tidak diperiksa |
| Catatan migration | 15 | 15 | Tidak diperiksa |
| Batch maksimum | 9 | 1 | Tidak diperiksa |
| Migration terakhir menurut urutan batch/nama | 2026_11_22_163659_add_recommended_for_to_products_table | Nama sama | Tidak diperiksa |

Nama tabel pada kedua schema identik. campnesia_testing **terpisah secara schema pada instance yang sama**, bukan server yang terisolasi. Tidak memeriksa grant lintas schema, isi data, atau apakah schema testing boleh dihapus/dibangun ulang. Tidak ada test dijalankan.

## 5. Ringkasan tabel, kolom, primary key, dan index

Daftar berikut berlaku untuk kedua schema karena hasil metadata yang diambil identik. Semua tabel menggunakan InnoDB.

| Tabel | Kolom | Primary key | Index total |
|---|---:|---|---:|
| business_settings | 16 | id | 1 |
| cache | 3 | key | 2 |
| cache_locks | 3 | key | 2 |
| categories | 7 | id | 3 |
| contacts | 10 | id | 2 |
| failed_jobs | 7 | id | 3 |
| favorites | 5 | id | 3 |
| internal_messages | 7 | id | 3 |
| job_batches | 10 | id | 1 |
| jobs | 7 | id | 2 |
| mailbox_entries | 9 | id | 4 |
| migrations | 3 | id | 1 |
| order_items | 11 | id | 3 |
| orders | 14 | id | 6 |
| password_reset_tokens | 3 | email | 1 |
| payments | 15 | id | 4 |
| personal_access_tokens | 10 | id | 4 |
| products | 12 | id | 4 |
| sessions | 6 | id | 3 |
| tasks | 8 | id | 2 |
| users | 12 | id | 3 |

### Nama kolom, tipe, dan nullable

Notasi: ? berarti nullable; tanpa ? berarti NOT NULL. Semua timestamp created_at/updated_at yang ditampilkan mengikuti metadata aktual. Nama kolom password/token/proof_path di bawah hanyalah nama schema, bukan isi atau nilai credential/bukti.

- **business_settings:** id bigint unsigned; name varchar(255); email varchar(255)?; phone varchar(30)?; address text?; invoice_footer text?; created_at timestamp?; updated_at timestamp?; bank_name varchar(255); bank_account varchar(255); bank_holder varchar(255); payment_demo tinyint(1); pickup_address text?; operating_hours text?; pickup_notes text?; admin_contact varchar(255)?.
- **cache:** key varchar(255); value mediumtext; expiration bigint.
- **cache_locks:** key varchar(255); owner varchar(255); expiration bigint.
- **categories:** id bigint unsigned; name varchar(255); slug varchar(255); description text?; is_active tinyint(1); created_at timestamp?; updated_at timestamp?.
- **contacts:** id bigint unsigned; name varchar(255); company varchar(255)?; email varchar(255)?; phone varchar(30)?; address text?; notes text?; created_by bigint unsigned?; created_at timestamp?; updated_at timestamp?.
- **failed_jobs:** id bigint unsigned; uuid varchar(255); connection varchar(255); queue varchar(255); payload longtext; exception longtext; failed_at timestamp.
- **favorites:** id bigint unsigned; user_id bigint unsigned; product_id bigint unsigned; created_at timestamp?; updated_at timestamp?.
- **internal_messages:** id bigint unsigned; sender_id bigint unsigned?; recipient_id bigint unsigned?; subject varchar(255); body text; created_at timestamp?; updated_at timestamp?.
- **job_batches:** id varchar(255); name varchar(255); total_jobs int; pending_jobs int; failed_jobs int; failed_job_ids longtext; options mediumtext?; cancelled_at int?; created_at int; finished_at int?.
- **jobs:** id bigint unsigned; queue varchar(255); payload longtext; attempts smallint unsigned; reserved_at int unsigned?; available_at int unsigned; created_at int unsigned.
- **mailbox_entries:** id bigint unsigned; user_id bigint unsigned; internal_message_id bigint unsigned; folder varchar(10); read_at timestamp?; is_starred tinyint(1); archived_at timestamp?; created_at timestamp?; updated_at timestamp?.
- **migrations:** id int unsigned; migration varchar(255); batch int.
- **order_items:** id bigint unsigned; order_id bigint unsigned; product_id bigint unsigned; product_name varchar(255); category_name varchar(255); quantity int unsigned; price bigint unsigned; rental_days int unsigned; subtotal bigint unsigned; created_at timestamp?; updated_at timestamp?.
- **orders:** id bigint unsigned; order_number varchar(255); user_id bigint unsigned; request_key varchar(80)?; start_date date; end_date date; total_price bigint unsigned; status enum('pending','confirmed','ongoing','completed','cancelled'); created_at timestamp?; updated_at timestamp?; notes text?; payment_due_at timestamp?; payment_option varchar(20)?; cancellation_reason text?.
- **password_reset_tokens:** email varchar(255); token varchar(255); created_at timestamp?.
- **payments:** id bigint unsigned; order_id bigint unsigned; request_key varchar(80); amount bigint unsigned; proof_path varchar(255); status varchar(255); bank_name varchar(255); bank_account varchar(255); bank_holder varchar(255); is_demo tinyint(1); review_note text?; reviewed_by bigint unsigned?; reviewed_at timestamp?; created_at timestamp?; updated_at timestamp?.
- **personal_access_tokens:** id bigint unsigned; tokenable_type varchar(255); tokenable_id bigint unsigned; name text; token varchar(64); abilities text?; last_used_at timestamp?; expires_at timestamp?; created_at timestamp?; updated_at timestamp?.
- **products:** id bigint unsigned; category_id bigint unsigned; name varchar(255); slug varchar(255); description text?; price_per_day bigint unsigned; stock int unsigned; image varchar(255)?; is_active tinyint(1); created_at timestamp?; updated_at timestamp?; recommended_for json?.
- **sessions:** id varchar(255); user_id bigint unsigned?; ip_address varchar(45)?; user_agent text?; payload longtext; last_activity int.
- **tasks:** id bigint unsigned; user_id bigint unsigned; title varchar(255); due_date date?; is_completed tinyint(1); is_starred tinyint(1); created_at timestamp?; updated_at timestamp?.
- **users:** id bigint unsigned; name varchar(255); email varchar(255); email_verified_at timestamp?; password varchar(255); remember_token varchar(100)?; created_at timestamp?; updated_at timestamp?; phone varchar(30)?; role enum('customer','staff','admin'); address text?; anonymized_at timestamp?.

### Index selain primary key

Seluruh index yang dikembalikan bertipe BTREE. U berarti UNIQUE; I berarti index non-unique. Index pendukung foreign key dapat menggunakan prefix index gabungan yang sudah ada; tidak wajib mempunyai index bernama persis seperti constraint.

- **business_settings:** hanya primary key.
- **cache:** I cache_expiration_index(expiration).
- **cache_locks:** I cache_locks_expiration_index(expiration).
- **categories:** I categories_is_active_index(is_active); U categories_slug_unique(slug).
- **contacts:** I contacts_created_by_foreign(created_by).
- **failed_jobs:** I failed_jobs_connection_queue_failed_at_index(connection, queue, failed_at); U failed_jobs_uuid_unique(uuid).
- **favorites:** I favorites_product_id_foreign(product_id); U favorites_user_id_product_id_unique(user_id, product_id).
- **internal_messages:** I internal_messages_recipient_id_foreign(recipient_id); I internal_messages_sender_id_foreign(sender_id).
- **job_batches:** hanya primary key.
- **jobs:** I jobs_queue_index(queue).
- **mailbox_entries:** I mailbox_entries_internal_message_id_foreign(internal_message_id); I mailbox_entries_user_id_folder_archived_at_index(user_id, folder, archived_at); U mailbox_entries_user_id_internal_message_id_unique(user_id, internal_message_id).
- **migrations:** hanya primary key.
- **order_items:** U order_items_order_id_product_id_unique(order_id, product_id); I order_items_product_id_foreign(product_id).
- **orders:** U orders_order_number_unique(order_number); I orders_payment_due_at_index(payment_due_at); I orders_start_date_end_date_index(start_date, end_date); I orders_status_index(status); U orders_user_id_request_key_unique(user_id, request_key).
- **password_reset_tokens:** hanya primary key.
- **payments:** U payments_order_id_request_key_unique(order_id, request_key); I payments_reviewed_by_foreign(reviewed_by); I payments_status_index(status).
- **personal_access_tokens:** I personal_access_tokens_expires_at_index(expires_at); U personal_access_tokens_token_unique(token); I personal_access_tokens_tokenable_type_tokenable_id_index(tokenable_type, tokenable_id).
- **products:** I products_category_id_foreign(category_id); I products_is_active_index(is_active); U products_slug_unique(slug).
- **sessions:** I sessions_last_activity_index(last_activity); I sessions_user_id_index(user_id).
- **tasks:** I tasks_user_id_is_completed_index(user_id, is_completed).
- **users:** U users_email_unique(email); I users_role_index(role).

Default penting yang diperiksa cocok dengan source: users.role=customer, status order/payment=pending, boolean aktif/payment_demo=1, boolean task/star=0, failed_jobs.failed_at=CURRENT_TIMESTAMP. users.phone nullable dengan default NULL. Default bank snapshot pada business_settings sesuai literal migration; nilainya tidak disalin ke laporan. Tidak membaca nilai bank/akun/transaksi dari data aplikasi.

Kolom id numerik menggunakan auto_increment; id string pada tabel session/cache/job_batches dan primary email password_reset_tokens tidak memakai auto_increment. migrations.id adalah int unsigned; kebanyakan id domain adalah bigint unsigned. Ini sesuai pemetaan source/framework yang diharapkan.

## 6. Foreign key dan relasi

Semua foreign key yang dibaca mengarah ke id tabel referensi. UPDATE_RULE yang dikembalikan adalah NO ACTION. Ringkasan DELETE_RULE:

| Tabel.kolom | Mengacu ke | ON DELETE |
|---|---|---|
| contacts.created_by | users.id | SET NULL |
| favorites.product_id | products.id | CASCADE |
| favorites.user_id | users.id | CASCADE |
| internal_messages.recipient_id | users.id | SET NULL |
| internal_messages.sender_id | users.id | SET NULL |
| mailbox_entries.internal_message_id | internal_messages.id | CASCADE |
| mailbox_entries.user_id | users.id | CASCADE |
| order_items.order_id | orders.id | CASCADE |
| order_items.product_id | products.id | RESTRICT |
| orders.user_id | users.id | RESTRICT |
| payments.order_id | orders.id | RESTRICT |
| payments.reviewed_by | users.id | RESTRICT |
| products.category_id | categories.id | RESTRICT |
| tasks.user_id | users.id | CASCADE |

sessions.user_id hanya mempunyai index, bukan FK, sesuai migration awal yang menggunakan foreignId()->nullable()->index() tanpa constrained(). personal_access_tokens memakai relasi polymorphic tokenable_type/tokenable_id dan index gabungan, bukan FK users. Keduanya tidak dilaporkan sebagai FK yang hilang.

## 7. Status 15 migration

Nama di bawah dibandingkan dengan basename 15 file pada backend/database/migrations/. Semua ada dalam catatan migrations kedua schema. Tidak ada nama migration kandidat yang belum tercatat dan tidak ada nama tambahan pada hasil yang dibaca.

| Migration tanpa ekstensi .php | Batch campnesia | Batch campnesia_testing |
|---|---:|---:|
| 0001_01_01_000000_create_users_table | 1 | 1 |
| 0001_01_01_000001_create_cache_table | 1 | 1 |
| 0001_01_01_000002_create_jobs_table | 1 | 1 |
| 2026_11_10_000001_add_profile_fields_to_users_table | 1 | 1 |
| 2026_11_10_000002_create_catalog_tables | 1 | 1 |
| 2026_11_10_000003_create_order_tables | 1 | 1 |
| 2026_11_10_135654_add_role_phone_address_to_users_table | 2 | 1 |
| 2026_11_10_140614_reconcile_campnesia_schema | 3 | 1 |
| 2026_11_10_195003_create_personal_access_tokens_table | 1 | 1 |
| 2026_11_11_095728_create_dashboard_workspace_tables | 4 | 1 |
| 2026_11_12_145500_add_transfer_payments | 5 | 1 |
| 2026_11_12_153347_backfill_unpaid_order_deadlines | 6 | 1 |
| 2026_11_13_211142_add_mobile_rental_fields | 7 | 1 |
| 2026_11_19_161436_add_account_anonymization_and_order_cancellation_reason | 8 | 1 |
| 2026_11_22_163659_add_recommended_for_to_products_table | 9 | 1 |

Batch yang berbeda mencerminkan metadata pengelompokan eksekusi yang berbeda. Itu bukan perbedaan schema atau bukti kerusakan. Tabel migrations tidak menyimpan checksum source, sehingga catatan nama tidak membuktikan isi file saat dijalankan dahulu identik byte demi byte dengan kandidat sekarang.

Migration backfill_unpaid_order_deadlines mengubah data order. Audit hanya mengonfirmasi nama/batch-nya tercatat; hasil backfill tidak diverifikasi karena isi order tidak dibaca.

## 8. Perbandingan struktur aktual dengan migration kandidat

Pemeriksaan membaca seluruh 15 file source tanpa mengeksekusinya dan membandingkan hasil akhirnya dengan COLUMNS, STATISTICS, dan foreign-key metadata.

| Pemeriksaan | Hasil pada campnesia dan campnesia_testing |
|---|---|
| 20 tabel aplikasi/infrastruktur + migrations | Semua ada; tidak ada tabel tambahan pada tiga-target scope yang tersedia |
| Nama/jumlah kolom | Sesuai hasil akhir source; tidak ditemukan kolom kurang/lebih |
| Tipe, unsigned, nullable dan default yang diperlukan | Tidak ditemukan perbedaan dalam metadata yang diperiksa |
| products.price_per_day | bigint unsigned, NOT NULL; nama lama rental_price tidak ada |
| order_items.price | bigint unsigned, NOT NULL; nama lama daily_rate tidak ada |
| users.phone | varchar(30), nullable, default NULL |
| users.role | Enum customer/staff/admin, NOT NULL, default customer, mempunyai index |
| users.anonymized_at | Timestamp nullable tersedia |
| orders.status | Enum pending/confirmed/ongoing/completed/cancelled, default pending |
| orders.notes/payment_due_at/payment_option/cancellation_reason | Tersedia dengan tipe dan nullable yang sesuai |
| products.recommended_for | JSON nullable tersedia |
| Payment/bank/pickup fields | Tersedia sesuai migration transfer/mobile |
| Primary/unique/index gabungan | Sesuai deklarasi yang diperiksa, termasuk key idempotency dan index tanggal |
| Foreign key dan delete rules | Sesuai 14 relasi pada source |
| Engine | Semua InnoDB; source tidak memaksakan engine khusus melalui migration |
| Perbedaan antara campnesia dan campnesia_testing | Hanya batch migration pada data yang diaudit; columns/indexes/FKs/tables yang diambil identik |

Perbandingan ini bukan rekonstruksi migration dengan database sementara. Tidak menjalankan create/alter, rollback atau migration untuk membuktikan hasilnya. Tidak memeriksa data row, trigger, routine, event, table/column collation, check constraints tambahan, atau runtime behavior Eloquent. Kesimpulan “tidak ditemukan perbedaan” dibatasi pada aspek yang diambil dan source yang dibaca.

## 9. Error dan keterbatasan

- Satu upaya koneksi berhasil; tidak ada pergantian credential, retry autentikasi, port lain atau host remote.
- Seluruh 13 query metadata berhasil; tidak ada error SQL yang dilaporkan.
- Konteks netstat tetap tidak menampilkan listener, sedangkan koneksi aktual berhasil. Root cause perbedaan observasi belum diteliti lebih lanjut dan tidak diubah.
- Tidak membaca isi users, token, session payload, order, payment, proof, customer, bank settings, atau tabel aplikasi lain.
- Satu-satunya isi tabel yang dibaca adalah migration dan batch dari migrations pada dua schema, sesuai izin.
- Akun root terautentikasi; privilege rinci dan pembatasan akun khusus aplikasi belum diperiksa. Tidak ada pembuatan akun atau perubahan grant.
- Tidak memakai transaksi read-only/SET session variables; sifat read-only dipastikan dari statement SELECT/SHOW yang dijalankan. Snapshot metadata tidak dijamin atomik terhadap perubahan oleh proses lain.
- Koneksi berhasil bukan bukti integrasi Laravel kandidat berhasil. Tidak memulai Laravel atau mengubah konfigurasi kandidat.

## 10. Rekomendasi

MySQL lokal kini terbukti dapat melayani koneksi metadata dari PHP CLI. Struktur campnesia dapat menjadi acuan schema existing; **jangan menjadikannya target migration kandidat secara otomatis**.

campnesia_testing terbukti schema terpisah, tetapi keamanan pemakaiannya untuk test tetap memerlukan keputusan kepemilikan/data disposable dan akun yang tepat. Audit ini tidak menyatakan database tersebut kosong atau memberi izin menjalankan test.

campnesia_integration tetap calon nama pemisahan yang sesuai rencana sebelumnya, tetapi belum terlihat sebagai schema. Pembuatan schema/akun, konfigurasi .env/APP_KEY dan pengisian data hanya dapat dilakukan pada tahap yang disetujui terpisah. Tidak diperlukan tindakan perubahan database untuk menyelesaikan audit ini.

## 11. Jejak operasi read-only dan integritas

Jumlah koneksi: 1. Jumlah query metadata: 13, terdiri dari:

1. Satu SELECT VERSION(), CURRENT_USER(), DATABASE().
2. Satu SHOW VARIABLES untuk lima nama variabel yang diminta.
3. Satu SELECT information_schema.SCHEMATA.
4. Untuk masing-masing dua schema yang terlihat: SELECT TABLES, COLUMNS, STATISTICS, metadata foreign key, dan SELECT migration/batch dari migrations.

Statement berparameter dibatasi nama schema target yang ditemukan. Tidak memilih default database, tidak mengakses tabel aplikasi di schema lain. Tidak menjalankan SET, USE, DDL, DML, GRANT/REVOKE, migration, seeder, test, install, Artisan, atau operasi Git.

**Tidak ada perubahan data aplikasi, struktur, akun, atau privilege database yang dilakukan audit.** Aktivitas koneksi dan SELECT dapat dicatat server atau memperbarui statistik internal; laporan tidak mengklaim seluruh byte datadir/log tetap sama. Tidak membuka file data MySQL untuk pembacaan/verifikasi isi.

Credential hanya berada dalam memori koneksi. Laporan memuat nama akun hasil CURRENT_USER sesuai permintaan, tetapi tidak memuat password, token, connection string bercredential, isi .env, atau data pribadi. Script audit tidak ditulis sebagai file; hanya laporan ini yang dibuat.

Snapshot awal 806 file kandidat, mengecualikan .git dan laporan baru, memiliki digest gabungan path/SHA-256:

d6656b5813b89d2d6522d40f4058f630cd0fda027fd371e9f8c29fc480a636c2.

Verifikasi akhir berhasil: seluruh 806 file kandidat sebelumnya tetap memiliki digest gabungan yang sama. Hanya laporan baru ini ditambahkan. Pemeriksaan laporan tidak menemukan signature private key, service token, connection URI berkredensial, atau assignment password. Source Flutter/Laravel asli, repository pembanding dan backup tidak ditulis.

**Status akhir:** audit metadata selesai. Tidak melakukan integrasi Laravel–MySQL, perubahan environment, pembuatan database, atau perbaikan otomatis. Berhenti dan tunggu persetujuan tahap selanjutnya.
