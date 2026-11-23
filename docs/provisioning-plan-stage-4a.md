# Campnesia UAS: Provisioning SQL Plan Review

Stage 4A, 22 November 2026, Asia/Jakarta.

Workspace: C:/hehe/campnesia/integration-workspace. Target server: 127.0.0.1:3306, MySQL 8.0.30.

**Rencana saja. Tidak ada koneksi MySQL, SQL, pembuatan akun/database/password, atau perubahan konfigurasi yang dijalankan.** Semua SQL pada laporan adalah usulan untuk persetujuan berikutnya.

## 1. Dasar review dan keputusan

Acuan dibaca: integration-database-plan-stage-3d.md, database-preflight-stage-3e.md, dan mysql-metadata-audit-stage-3c-3.md dalam docs/.

Objek yang disepakati:
- Demo: campnesia_integration.
- Testing baru: campnesia_integration_testing.
- Akun: campnesia_app, campnesia_migrate, campnesia_test.
- Charset utf8mb4; collation utf8mb4_unicode_ci.
- campnesia dan campnesia_testing harus tetap di luar scope.

Bukti historis Stage 3E: kedua target belum ada; hanya akun administratif dan tiga akun sistem ditemukan; role aktif/default/mandatory tidak ada; partial_revokes OFF. Itu bukan reservasi nama atau pemeriksaan ulang server pada Stage 4A.

**Pemisahan eksekusi yang direkomendasikan:**
1. Provision database kosong, tiga akun, dan grant awal yang disetujui.
2. Migration forward melalui akun migrator pada tahap migration tersendiri.
3. Grant runtime per tabel setelah tabel tersedia dan setelah daftar haknya disetujui.
4. Hak cleanup/DDL test destruktif hanya pada persetujuan testing tersendiri.

Akun aplikasi tetap tanpa hak data sampai fase 3. Ini disengaja: tabel belum ada pada fase database kosong, sedangkan aplikasi tidak boleh diberi CREATE hanya untuk memasang grant lebih awal.

## 2. Host akun: localhost, koneksi tetap TCP 127.0.0.1

Usulan tiga identitas:
- campnesia_app@localhost.
- campnesia_migrate@localhost.
- campnesia_test@localhost.

Dasarnya adalah koneksi TCP 127.0.0.1 pada Stage 3C-3 dan 3E yang benar-benar menghasilkan CURRENT_USER root@localhost; inventaris akun saat itu hanya mempunyai host localhost. Host akun dan alamat koneksi adalah konsep yang berbeda. Koneksi aplikasi nantinya tetap TCP ke 127.0.0.1, bukan diganti named pipe.

Ini pilihan berbasis bukti instance lokal tersebut, bukan klaim bahwa localhost selalu identik dengan TCP 127.0.0.1 pada semua konfigurasi MySQL. Sebelum provisioning, verifikasi ulang identitas instance, skip_name_resolve, akun bernama sama pada host mana pun, dan perilaku host matching. Setelah provisioning, verifikasi CURRENT_USER tiap akun melalui TCP yang sama. Jika mismatch/login gagal, berhenti; jangan otomatis membuat akun kedua @127.0.0.1 atau @%.

Tidak menggunakan host wildcard, akun untuk IP emulator, atau perubahan konfigurasi name resolution. [MySQL 8.0: Connection Verification](https://dev.mysql.com/doc/refman/8.0/en/connection-access.html), [TCP Connection Options](https://dev.mysql.com/doc/refman/8.0/en/connecting.html).

## 3. Rancangan privilege minimum

| Akun | Grant awal pada database kosong | Grant sesudah schema, jika disetujui | Tidak diberikan |
|---|---|---|---|
| campnesia_app@localhost | Tidak ada privilege data/DDL; USAGE implisit saja | SELECT/INSERT/UPDATE per tabel yang diperlukan; DELETE pada tabel tertentu hanya setelah persetujuan terpisah | Hak DDL, akses migrations, database testing, hak global/role/grant option |
| campnesia_migrate@localhost | SELECT, INSERT, UPDATE, CREATE, ALTER, INDEX, REFERENCES hanya schema demo | Tidak ditambah otomatis | DELETE, DROP, akses schema test/existing, hak administrasi global |
| campnesia_test@localhost | SELECT, INSERT, UPDATE hanya schema testing baru | DELETE/DDL test belum termasuk; perlu review dan izin baru | Akses demo, DROP, hak global/role/grant option |

Akun test awal **belum siap menjalankan suite Laravel existing**. LazilyRefreshDatabase/DatabaseMigrations dapat memerlukan pembongkaran schema. Audit tidak menyamarkan keterbatasan itu dengan memberi DROP.

### Alasan setiap jenis hak

- SELECT untuk membaca data/validasi; INSERT untuk akun/token/order/item/payment/fixture; UPDATE untuk profil/status, timestamp token, setting dan backfill.
- Migration forward membutuhkan CREATE/ALTER/index/FK. REFERENCES diperlukan pada parent FK; ALTER TABLE juga membutuhkan CREATE dan INSERT. Daftar awal migrator didasarkan pada 15 file kandidat; satu migration backfill memperbarui deadline order. Tidak ada DROP atau DELETE eksplisit pada up() yang dibaca.
- Down/rollback dan test refresh tidak termasuk forward-only. Jika suatu SQL hasil framework memerlukan hak tambahan, berhenti dan review, jangan menambah ALL atau DROP secara otomatis.
- DELETE adalah operasi data destruktif. Runtime memang membutuhkannya pada beberapa alur, tetapi grant tersebut ditandai sebagai paket persetujuan tersendiri, bukan terselip dalam baseline.
- Tidak ada grant untuk FILE, PROCESS, SUPER, CREATE USER, GRANT OPTION, role, global privilege, atau akses ke schema existing pada ketiga akun.

Rujukan: [MySQL 8.0: Privileges Provided](https://dev.mysql.com/doc/refman/8.0/en/privileges-provided.html), [ALTER TABLE](https://dev.mysql.com/doc/refman/8.0/en/alter-table.html).

### Scope runtime per tabel

Rencana memakai table-level grants agar aplikasi tidak dapat menulis migrations. Produk/kategori dan modul panel existing tetap dipertahankan sesuai hak operasi yang benar-benar dibutuhkan. Cache/session/queue awal mengikuti template file/file/sync; hak database tambahan untuk driver infrastruktur tidak diberikan diam-diam.

DELETE yang memerlukan persetujuan:
- personal_access_tokens: logout, pencabutan sesi/reset/deletion akun.
- password_reset_tokens: konsumsi/pembersihan reset token.
- sessions: pembersihan sesi oleh password reset/delete account, meskipun driver sesi normal file.
- categories dan products: penghapusan admin yang diizinkan policy/FK.
- favorites, tasks, contacts: penghapusan fitur panel existing.

Tidak memberikan DELETE pada users, orders, order_items atau payments. UserPolicy melarang hard delete user; account deletion melakukan anonymization. Histori rental/payment tidak dihapus sebagai cleanup otomatis.

Tanpa paket DELETE, beberapa alur lifecycle/admin belum dapat berfungsi penuh; jangan menjalankan demo seolah akun baseline sudah memenuhi seluruh fitur.

## 4. Semantik underscore: dua bentuk scope yang berbeda

Pada grant tingkat database di MySQL 8.0.30 dengan partial_revokes OFF, backtick saja tidak menghilangkan wildcard underscore. Setiap underscore harus di-escape pada pola nama database.

Bentuk yang dipakai pada SQL database-level di bawah adalah satu backslash sebelum setiap underscore. Backslash itu hanya untuk pencocokan grant, **bukan nama database yang dibuat**. Tidak ada persen atau underscore bebas pada pola grant.

Sebaliknya, pada grant per tabel, qualifier database diperlakukan sebagai nama literal. Gunakan nama database biasa tanpa escape wildcard pada qualifier tersebut. Jangan memakai pola database-level ber-backslash sebagai nama fisik tabel/schema.

Prasyarat: partial_revokes tetap OFF seperti Stage 3E dan parser/transport SQL mempertahankan backslash tepat. Jika setting atau perilaku berbeda, berhenti untuk review; jangan mengubah partial_revokes/sql_mode global. [MySQL 8.0: GRANT, object quoting dan wildcard](https://dev.mysql.com/doc/refman/8.0/en/grant.html).

## 5. SQL preflight usulan: belum dieksekusi

Jalankan kelak dengan identitas administrator yang disetujui, tanpa default database. Harus berhenti sebelum mutation jika identitas berbeda, nama target sudah ada, username sama ada pada host mana pun, role mandatory aktif, partial_revokes berubah, atau metadata tidak dapat diverifikasi.

```sql
SELECT VERSION() AS mysql_version, @@hostname AS hostname,
       @@port AS port, @@datadir AS datadir,
       CURRENT_USER() AS audit_account, CURRENT_ROLE() AS active_roles;

SHOW VARIABLES WHERE Variable_name IN (
  'partial_revokes', 'mandatory_roles', 'activate_all_roles_on_login',
  'skip_name_resolve', 'default_authentication_plugin', 'sql_mode'
);

SELECT SCHEMA_NAME, DEFAULT_CHARACTER_SET_NAME, DEFAULT_COLLATION_NAME
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME IN (
  'campnesia', 'campnesia_testing',
  'campnesia_integration', 'campnesia_integration_testing'
) ORDER BY SCHEMA_NAME;

SELECT User, Host, plugin, account_locked
FROM mysql.user
WHERE User IN ('campnesia_app', 'campnesia_migrate', 'campnesia_test')
ORDER BY User, Host;

SELECT User, Host, Db FROM mysql.db
WHERE User IN ('campnesia_app', 'campnesia_migrate', 'campnesia_test');

SELECT FROM_USER, FROM_HOST, TO_USER, TO_HOST, WITH_ADMIN_OPTION
FROM mysql.role_edges
WHERE FROM_USER IN ('campnesia_app', 'campnesia_migrate', 'campnesia_test')
   OR TO_USER IN ('campnesia_app', 'campnesia_migrate', 'campnesia_test');
```

Preflight juga harus memastikan tidak ada assignment yatim pada mysql.tables_priv, columns_priv, procs_priv, global_grants, default_roles dan proxies_priv untuk tiga username. Gunakan query verifikasi metadata pada bagian 9 dengan nama yang sama: sebelum provisioning seluruh hasil terkait akun baru harus kosong. Jangan membaca authentication_string atau SHOW CREATE USER.

## 6. SQL provisioning awal usulan: perlu persetujuan mutation

### 6.1 Dua database kosong

Tidak memakai IF NOT EXISTS. Jika sudah ada, jangan reuse, drop, overwrite, atau menganggapnya kosong. Jangan menyalin schema/data sumber.

```sql
CREATE DATABASE `campnesia_integration`
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE DATABASE `campnesia_integration_testing`
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

### 6.2 Tiga akun baru, satu statement per eksekusi aman

**Jangan tempel blok CREATE USER ini ke terminal SQL biasa.** RANDOM PASSWORD mengembalikan password plaintext sebagai result set. Executor kelak wajib menangkap result set dalam memori dan menyimpannya melalui mekanisme bagian 8, tanpa stdout/stderr, history atau transcript. Tidak ada secret dibuat pada Stage 4A.

```sql
CREATE USER 'campnesia_app'@'localhost'
  IDENTIFIED BY RANDOM PASSWORD;

CREATE USER 'campnesia_migrate'@'localhost'
  IDENTIFIED BY RANDOM PASSWORD;

CREATE USER 'campnesia_test'@'localhost'
  IDENTIFIED BY RANDOM PASSWORD;
```

Plugin default server digunakan untuk akun baru; tidak mengubah plugin akun existing atau konfigurasi server. Preflight harus memastikan default plugin menyimpan verifier secara internal dan didukung client PHP yang dipakai. Jika tidak, berhenti; jangan mengganti plugin atau password otomatis.

### 6.3 Grant awal

```sql
GRANT SELECT, INSERT, UPDATE, CREATE, ALTER, INDEX, REFERENCES
ON `campnesia\_integration`.*
TO 'campnesia_migrate'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia\_integration\_testing`.*
TO 'campnesia_test'@'localhost';
```

Tidak ada grant awal untuk campnesia_app karena table-level grants ditunda sampai tabel ada. MySQL mensyaratkan CREATE pada grant tabel yang belum ada; memberi CREATE ke runtime akan melanggar pemisahan tugas. Karena itu keseluruhan rencana ini **bukan satu batch yang boleh dijalankan sekaligus**.

Tidak menjalankan FLUSH PRIVILEGES, GRANT ALL, SET DEFAULT ROLE, global grant, atau REVOKE sebagai bagian provisioning ini. CREATE USER/GRANT resmi tidak membutuhkan pengeditan langsung grant table.

## 7. Grant runtime ditunda sampai schema tersedia

**Bukan bagian provisioning awal database kosong.** Memerlukan persetujuan tahap migration terlebih dahulu, keberadaan tabel diverifikasi, lalu persetujuan grant runtime berikut. Tidak menjalankan migration sebagai bagian SQL provisioning.

```sql
GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`users`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`password_reset_tokens`
TO 'campnesia_app'@'localhost';

GRANT SELECT
ON `campnesia_integration`.`sessions`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`personal_access_tokens`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`categories`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`products`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`orders`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT
ON `campnesia_integration`.`order_items`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`payments`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`business_settings`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT
ON `campnesia_integration`.`favorites`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`tasks`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`contacts`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT
ON `campnesia_integration`.`internal_messages`
TO 'campnesia_app'@'localhost';

GRANT SELECT, INSERT, UPDATE
ON `campnesia_integration`.`mailbox_entries`
TO 'campnesia_app'@'localhost';

```

Tidak ada grant runtime pada migrations, cache/cache_locks, jobs/job_batches/failed_jobs. Jika penggunaan driver database untuk session/cache/queue disetujui kelak, hak tabel terkait harus direview kembali. Kegagalan karena privilege bukan alasan otomatis memperluas grant.

### 7.1 Paket DELETE opsional: persetujuan eksplisit terpisah

Paket ini diperlukan sebelum menguji alur yang memanggil DELETE, termasuk registrasi yang membersihkan reset token. Tanpanya akun runtime belum siap untuk seluruh alur auth/rental/admin. Justifikasi tabel ada pada bagian 3. Jangan menjalankan blok ini hanya karena grant dasar disetujui.

```sql
GRANT DELETE ON `campnesia_integration`.`personal_access_tokens`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`password_reset_tokens`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`sessions`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`categories`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`products`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`favorites`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`tasks`
TO 'campnesia_app'@'localhost';
GRANT DELETE ON `campnesia_integration`.`contacts`
TO 'campnesia_app'@'localhost';
```

Tidak menyertakan SQL pemberian DROP untuk akun mana pun. Hak DELETE/CREATE/ALTER/DROP pada testing untuk refresh/migration suite juga belum masuk paket awal; perlu rencana dan persetujuan tersendiri. Jangan menjalankan test existing dengan akun awal lalu mencoba memperbaiki privilege sambil berjalan.

## 8. Mekanisme password: proposal, tidak menghasilkan secret sekarang

MySQL 8.0.30 mendukung RANDOM PASSWORD. Setiap CREATE USER membuat password acak tersendiri dan mengembalikannya dalam result set. Karena hasil ini mengandung secret, terminal SQL biasa, batch client yang mencetak hasil, transcript PowerShell dan logger debug tidak boleh dipakai untuk mengeksekusi blok akun. [MySQL CREATE USER](https://dev.mysql.com/doc/refman/8.0/en/create-user.html), [Random Password Generation](https://dev.mysql.com/doc/refman/8.0/en/password-management.html).

Prosedur executor yang harus disetujui sebelum provisioning:
1. Buktikan dahulu jalur penyimpanan secret aman tersedia, tanpa menghasilkan secret pada tahap review ini. Usulan: Windows Credential Manager milik pengguna lokal, dengan label per akun dan instance; alternatif memerlukan keputusan baru.
2. Gunakan client library yang sudah ada, dengan credential administratif lokal hanya dalam memori. Jangan menaruh password pada argumen, SQL literal, source, environment yang dicetak, atau temporary script.
3. Eksekusi satu CREATE USER RANDOM PASSWORD; baca result set secara internal tanpa dump/JSON/stdout/stderr. Bandingkan secret baru terhadap dua secret lain dalam memori untuk memastikan berbeda.
4. Simpan langsung ke penyimpanan aman yang disetujui. Hanya status tersimpan dan label nonrahasia boleh dilaporkan; tidak mencetak nilai, hash password, atau hasil query mentah.
5. Setelah penyimpanan berhasil, baru lanjutkan akun berikutnya dan grant. Untuk login verifikasi berikutnya, ambil secret langsung dari penyimpanan tersebut ke memory client; jangan membentuk command line berpassword.
6. Sanitasi exception; jangan log parameter autentikasi atau result set. Jangan menggunakan clipboard, chat, file SQL plaintext atau laporan sebagai cadangan.
7. Bila penyimpanan gagal atau secret tidak dapat dipertahankan dengan aman, berhenti pada objek yang sudah tercipta tanpa grant tambahan. Jangan otomatis drop/recreate akun atau mengganti password; tindakan pemulihan membutuhkan persetujuan baru.

Tidak menjanjikan zeroization sempurna memori PHP. Executor harus berumur singkat dan tidak menyalakan dump/debug. Jangan memakai akun ini pada .env sampai tahap konfigurasi berikutnya disetujui.

Penulisan Windows Credential Manager adalah tindakan baru dan membutuhkan persetujuan terpisah. Belum ada API vault yang dipanggil dan belum ada secret dibuat/disimpan pada Stage 4A.

Server harus menyimpan verifier autentikasi secara internal. Audit tidak menjanjikan tidak ada hash pada storage/binlog MySQL. Persyaratan di sini adalah tidak mengekspos password plaintext pada output, prompt, argumen, SQL literal atau log executor. Review client history, logging/audit/proxy dan jalur result set sebelum eksekusi; jika kerahasiaan plaintext tidak dapat dipastikan, berhenti. Tidak mematikan logging atau mengubah server global otomatis. [MySQL Passwords and Logging](https://dev.mysql.com/doc/refman/8.0/en/password-logging.html).

## 9. SQL verifikasi pascaprovisioning: proposal read-only

Verifikasi dilakukan dengan administrator yang disetujui, kemudian login akun baru satu per satu melalui secret store. Jangan memverifikasi isolasi dengan INSERT/DROP pada schema lama.

```sql
SELECT SCHEMA_NAME, DEFAULT_CHARACTER_SET_NAME, DEFAULT_COLLATION_NAME
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME IN (
 'campnesia', 'campnesia_testing',
 'campnesia_integration', 'campnesia_integration_testing'
) ORDER BY SCHEMA_NAME;

SELECT TABLE_SCHEMA, COUNT(*) AS table_count
FROM information_schema.TABLES
WHERE TABLE_SCHEMA IN ('campnesia_integration','campnesia_integration_testing')
GROUP BY TABLE_SCHEMA;

SELECT User, Host, plugin, account_locked
FROM mysql.user
WHERE User IN ('campnesia_app','campnesia_migrate','campnesia_test')
ORDER BY User, Host;

SHOW GRANTS FOR 'campnesia_app'@'localhost';
SHOW GRANTS FOR 'campnesia_migrate'@'localhost';
SHOW GRANTS FOR 'campnesia_test'@'localhost';

SELECT User, Host, Db
FROM mysql.db
WHERE User IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT User, Host, Db, Table_name, Table_priv, Column_priv
FROM mysql.tables_priv
WHERE User IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT User, Host, Db, Table_name, Column_name, Column_priv
FROM mysql.columns_priv
WHERE User IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT User, Host, Db, Routine_name, Routine_type, Proc_priv
FROM mysql.procs_priv
WHERE User IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT GRANTEE, PRIVILEGE_TYPE, IS_GRANTABLE
FROM information_schema.USER_PRIVILEGES
WHERE GRANTEE IN (
 CONCAT(QUOTE('campnesia_app'),'@',QUOTE('localhost')),
 CONCAT(QUOTE('campnesia_migrate'),'@',QUOTE('localhost')),
 CONCAT(QUOTE('campnesia_test'),'@',QUOTE('localhost'))
) AND PRIVILEGE_TYPE <> 'USAGE';

SELECT USER, HOST, PRIV, WITH_GRANT_OPTION
FROM mysql.global_grants
WHERE USER IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT FROM_USER, FROM_HOST, TO_USER, TO_HOST, WITH_ADMIN_OPTION
FROM mysql.role_edges
WHERE FROM_USER IN ('campnesia_app','campnesia_migrate','campnesia_test')
   OR TO_USER IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT USER, HOST, DEFAULT_ROLE_USER, DEFAULT_ROLE_HOST
FROM mysql.default_roles
WHERE USER IN ('campnesia_app','campnesia_migrate','campnesia_test');

SELECT User, Host, Proxied_user, Proxied_host, With_grant
FROM mysql.proxies_priv
WHERE User IN ('campnesia_app','campnesia_migrate','campnesia_test')
   OR Proxied_user IN ('campnesia_app','campnesia_migrate','campnesia_test');

SHOW VARIABLES WHERE Variable_name IN (
 'mandatory_roles','activate_all_roles_on_login','partial_revokes'
);
```

Untuk setiap koneksi baru melalui TCP 127.0.0.1:3306:

```sql
SELECT CURRENT_USER() AS authenticated_account,
       CURRENT_ROLE() AS active_roles,
       DATABASE() AS selected_database,
       @@port AS server_port;
SHOW GRANTS;
```

Kriteria hasil:
- Dua schema baru tepat nama/charset/collation; pada fase awal belum mempunyai tabel. Query GROUP BY dapat menghasilkan nol baris ketika tidak ada tabel; jangan menafsirkannya sebagai kegagalan CREATE DATABASE jika SCHEMATA sudah menunjukkan schema.
- Tepat tiga akun baru @localhost; tidak ada varian host lain, role/default/mandatory/proxy baru atau hak global positif.
- Akun app awal hanya USAGE; ini bukan privilege global operasional walaupun SHOW GRANTS menuliskan USAGE ON *.*. Setelah grant tertunda, hanya table-level rights yang disetujui muncul.
- Migrator hanya pola schema demo literal; test hanya pola schema testing literal. Tidak ada privilege terhadap campnesia/campnesia_testing maupun akses demo dari akun test.
- Metadata mysql.db menyimpan escape pattern. Jangan membandingkan string pola seolah sama dengan nama fisik schema; validasi bahwa backslash-underscore cocok dengan satu nama literal dan tidak ada wildcard bebas.
- Semua WITH_GRANT_OPTION/IS_GRANTABLE harus tidak aktif untuk hak akun baru; grant option tidak ditambahkan.
- CURRENT_USER tepat nama akun/host yang direncanakan; CURRENT_ROLE NONE. Jika login atau query ditolak, berhenti tanpa mencoba host/password/akun alternatif.
- Tidak ada pengambilan authentication_string, SHOW CREATE USER, atau data aplikasi.

Rujukan verifikasi: [MySQL SHOW GRANTS](https://dev.mysql.com/doc/refman/8.0/en/show-grants.html).

## 10. Urutan eksekusi yang diusulkan

1. Dapatkan persetujuan spesifik untuk fase provisioning awal, host akun, privilege migrator/test awal, metode secret store dan executor. Tidak menjalankan tahapan berikut hanya karena laporan review diterima.
2. Preflight ulang instance/objek/grant/role/settings dan keamanan logging. Hentikan bila tidak sesuai.
3. Buat dua database kosong, satu per statement. Verifikasi charset/collation dan ketidakadaan tabel baru.
4. Buat tiga akun secara terpisah, tangkap/simpan secret secara aman. Verifikasi metadata akun, tanpa output secret.
5. Berikan grant awal migrator dan test saja sesuai bagian 6.3; jangan berikan runtime CREATE.
6. Jalankan verifikasi administrator serta login metadata akun baru, lalu laporkan. Berhenti pada akhir fase provisioning awal.
7. Setelah persetujuan migration tersendiri dan dependency/environment aman, jalankan 15 migration forward hanya pada demo; audit metadata kembali. Tidak termasuk Stage 4A atau provisioning awal.
8. Setelah persetujuan grant runtime tersendiri, jalankan bagian 7. Jika alur lifecycle/admin diperlukan, persetujuan paket DELETE bagian 7.1 harus eksplisit.
9. Testing tetap ditahan sampai konfigurasi/guard/worker mengarah ke schema testing baru dan kebutuhan DDL/cleanup termasuk DROP dikaji serta disetujui terpisah.

DDL/account/grant bukan rangkaian yang bisa dianggap rollback seluruhnya. Bila gagal di tengah, catat objek/statement yang sudah berhasil, hentikan, dan minta keputusan pemulihan; jangan otomatis drop, revoke, reset password atau mengulang batch.

## 11. Risiko dan kondisi berhenti

- Database atau salah satu username telah ada pada host mana pun, termasuk privilege yatim: berhenti sebelum mutation, jangan IF NOT EXISTS atau CREATE OR REPLACE.
- Instance, port, datadir, role settings, partial_revokes atau host matching berbeda dari dasar rencana.
- Mandatory role/global/default role memberi hak di luar scope atau output grant tidak dapat diverifikasi.
- Secret dapat tercetak, penyimpanan aman belum disetujui/tersedia, logging tidak dapat direview, atau result set tidak dapat ditangkap dengan aman.
- CREATE USER, grant, login atau metadata gagal; tidak mencoba password/host lain atau meminta privilege tambahan otomatis.
- Target baru ternyata berisi tabel/data yang tidak dikenal: jangan reuse atau menghapus.
- Tabel runtime belum ada: jangan menjalankan grant tertunda atau menambahkan CREATE ke akun aplikasi.
- **ALTER dan INDEX tetap berdaya destruktif:** ALTER dapat menghapus/mengubah kolom dan INDEX dapat menghapus index walaupun DROP tidak diberikan. MySQL tidak menyediakan hak “hanya 15 file ini” atau “ALTER add-only”. Persetujuan ALTER/INDEX harus eksplisit, disertai pembatasan schema dan allowlist migration/SQL yang disetujui.
- DELETE runtime dan perubahan data test memerlukan justifikasi yang sudah dirinci serta persetujuan paketnya. Tidak ada hak DROP dalam baseline.
- Grant tidak membuktikan fitur Laravel berhasil; jangan memasang credential ke aplikasi atau menjalankan test pada fase provisioning.
- Hak infrastruktur runtime sengaja minimal sesuai driver awal. Bila code/provider memerlukan akses lain, laporkan kebutuhan spesifik; jangan memberi schema-wide CRUD atau ALL sebagai jalan pintas.

## 12. Persetujuan yang masih diperlukan

- Host akun @localhost dan tiga pasangan identitas final.
- CREATE dua schema kosong, CREATE tiga akun dan grant awal yang persis tercantum.
- Hak CREATE/ALTER/INDEX/REFERENCES migrator beserta risiko perubahan schema; tanpa DROP/rollback.
- Server-generated random password, executor tanpa secret output, serta penyimpanan ke Windows Credential Manager atau alternatif yang dipilih pengguna.
- Verifikasi koneksi/metadata akun baru tanpa mutation uji.
- Migration, dependency, environment/APP_KEY tetap izin terpisah.
- Grant runtime per tabel setelah migration; paket DELETE runtime merupakan persetujuan destruktif tersendiri.
- Test DDL/cleanup/DROP, perubahan guard/fixture, aplikasi dan scheduler tetap ditunda untuk tahap tersendiri.
- Setiap tindakan pemulihan bila provisioning parsial gagal.

Tidak ada username/password existing yang disalin dari konfigurasi. Nama akun baru dan SQL RANDOM PASSWORD adalah desain, bukan secret. Tidak ada password atau hash dibuat pada Stage 4A.

## 13. Integritas dan batas akhir

Snapshot awal 809 file kandidat, tidak termasuk .git dan laporan baru ini, mempunyai digest gabungan path/SHA-256:

c5d1d0859d02ab7cc11a96f2805a05a785c430fd1d1aa8c2b6f3d9df110ba750.

Verifikasi akhir berhasil: seluruh 809 file kandidat sebelumnya tetap mempunyai digest gabungan yang sama. Hanya laporan baru ini ditambahkan. Pemeriksaan teks SQL tidak menemukan grant DROP/global, grantee non-localhost, underscore bebas pada scope database-level, atau password literal. Source Flutter/Laravel, tiga sumber asli, backup, konfigurasi dan database tidak ditulis. Tidak ada SQL yang dijalankan, secret yang dihasilkan, atau koneksi MySQL dibuka. Pemeriksaan semantik memakai source kandidat dan dokumentasi resmi MySQL; bukan uji provisioning nyata.

**Status akhir: read-only; rencana siap ditinjau, belum dieksekusi. Berhenti dan tunggu persetujuan eksplisit sebelum provisioning.**
