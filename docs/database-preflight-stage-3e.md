# Campnesia UAS: Read-Only Database Preflight Audit

Stage 3E, 22 November 2026, Asia/Jakarta.

Workspace: C:/hehe/campnesia/integration-workspace.

What this repo does: Campnesia menyediakan aplikasi Flutter dan backend Laravel untuk rental alat camping. Audit ini memeriksa prasyarat database demo UAS lokal, dengan satu operator/admin dan beberapa alur pelanggan; bukan audit seluruh fitur atau pengujian beban.

**Kesimpulan: layak melanjutkan ke Stage 4 secara bersyarat, setelah persetujuan provisioning yang terinci.** Kedua nama database target belum ada, database existing tetap terdaftar, dan metadata grant yang relevan berhasil dibaca. Belum ada akun runtime/migrator/testing khusus. Akun administratif yang dipakai untuk audit mempunyai hak global dan tidak boleh langsung menjadi akun aplikasi.

**Status akhir tetap read-only.** Tidak ada provisioning, penulisan database, perubahan grant/password/plugin, atau perubahan konfigurasi.

## 1. Metode dan identitas instance

Satu koneksi TCP ke 127.0.0.1:3306 melalui PDO MySQL dari PHP Laragon CLI yang sudah tersedia. Menggunakan metode autentikasi lokal yang sama dengan Stage 3C-3: konfigurasi lokal dibaca dalam memori, tanpa menyalin file atau menuliskan password ke argumen, script, output, maupun laporan.

Tidak memuat Laravel atau autoloader aplikasi. Tidak memilih database default, menjalankan SET ROLE, mengubah session/global variables, atau berpindah akun.

| Metadata dari server | Hasil |
|---|---|
| Version | 8.0.30 |
| Hostname | LAPTOP-6V0EO0CS |
| Port | 3306 |
| Datadir | C:/laragon/data/mysql-8/ |
| CURRENT_USER() | root@localhost |
| CURRENT_ROLE() | NONE |

Identitas versi/port/datadir cocok dengan instance Laragon yang diaudit sebelumnya. Tidak ada error koneksi atau autentikasi. Nama akun di laporan adalah metadata identitas yang diminta, bukan password atau credential autentikasi.

## 2. Keberadaan database target dan database existing

Query hanya mengambil nama schema dan default charset/collation untuk empat nama yang ditetapkan.

| Database | Status logis saat audit | Charset/collation schema | Keputusan |
|---|---|---|---|
| campnesia_integration | Tidak ada dalam hasil SCHEMATA akun audit | Belum ada metadata schema | Nama target demo belum berkonflik dengan schema yang terlihat; tidak dibuat |
| campnesia_integration_testing | Tidak ada dalam hasil SCHEMATA akun audit | Belum ada metadata schema | Nama target test belum berkonflik dengan schema yang terlihat; tidak dibuat |
| campnesia | Ada | utf8mb4 / utf8mb4_unicode_ci | Dilindungi; tidak membaca tabel/data atau mengubahnya |
| campnesia_testing | Ada | utf8mb4 / utf8mb4_unicode_ci | Dilindungi; tidak menjalankan test atau operasi refresh |

Akun audit mempunyai SHOW DATABASES global, sehingga daftar ini tidak hanya bergantung pada nama folder fisik. Tidak ditemukan target yang sudah ada dengan isi yang tidak diketahui. Ini pemeriksaan sesaat, bukan reservasi nama; Stage 4 perlu preflight ulang sebelum tindakan tulis.

Charset/collation rancangan utf8mb4/utf8mb4_unicode_ci konsisten dengan metadata schema existing di atas. Tidak mengubah default server, schema existing, atau template Laravel.

Jumlah tabel/migration existing tidak dibaca ulang pada tahap ini. Hasil 21 tabel dan 15 migration masing-masing berasal dari Stage 3C-3, bukan verifikasi ulang isi/tabel pada Stage 3E.

## 3. Metadata akun yang berhasil diperiksa

Metadata keamanan server dibaca dengan daftar kolom eksplisit dari mysql.user: User, Host, plugin, account_locked. Tidak memakai SELECT *, tidak mengambil authentication_string, password/hash, user attributes, atau credential lain. Ini metadata akun MySQL sesuai izin, bukan isi tabel users aplikasi Campnesia.

| Akun | Host | Plugin yang tercatat | Locked | Peruntukan audit |
|---|---|---|---|---|
| root | localhost | mysql_native_password | N | Identitas administratif audit; bukan calon akun runtime |
| mysql.infoschema | localhost | caching_sha2_password | Y | Akun sistem, tidak dipakai untuk Campnesia |
| mysql.session | localhost | caching_sha2_password | Y | Akun sistem, tidak dipakai untuk Campnesia |
| mysql.sys | localhost | caching_sha2_password | Y | Akun sistem, tidak dipakai untuk Campnesia |

Total empat entri akun terlihat. Tidak ada akun bernama Campnesia, akun anonim, atau host wildcard dalam hasil metadata tersebut. Tidak ada entri akun aplikasi lain yang dapat diidentifikasi sebagai runtime, migrator, atau testing.

Stage 3D menetapkan tiga peran tetapi sengaja belum menetapkan username dan account host konkret. Karena itu:

- Tidak ditemukan akun yang dapat diverifikasi sudah disiapkan untuk tiga peran tersebut.
- Pemeriksaan konflik nama akun persis belum bisa difinalkan sampai username/host usulan ditetapkan.
- Nama baru yang berbeda dari empat identitas di tabel tidak berkonflik dengan inventaris saat ini; tetap harus diperiksa ulang saat provisioning.
- Jangan memakai/mengubah akun sistem atau akun administratif existing sebagai jalan pintas.

Tidak membaca atau mencoba password akun lain, mengganti plugin, membuka login tambahan, atau menaikkan hak akses.

## 4. Ringkasan grant dan role

### 4.1 Akun audit: grant global berhasil diverifikasi

SHOW GRANTS tanpa klausa FOR berhasil dibaca untuk identitas koneksi. Tiga baris metadata yang dikembalikan diringkas berikut, tanpa menyalin SQL grant siap eksekusi:

| Cakupan | Bukti yang dibaca |
|---|---|
| Static global privileges | 30 privilege pada seluruh schema, dengan GRANT OPTION |
| Dynamic global privileges | 35 privilege global, dengan GRANT OPTION |
| PROXY | Satu grant PROXY dengan grant option, cocok dengan metadata mysql.proxies_priv |

Privilege global mencakup SELECT/INSERT/UPDATE/DELETE, CREATE/ALTER/DROP, CREATE USER, SHOW DATABASES, FILE, PROCESS, SHUTDOWN, serta hak administrasi lainnya. Tidak ada partial restriction schema pada hasil SHOW GRANTS yang dibaca.

**Implikasi konkret:** akun audit memiliki jangkauan ke campnesia dan campnesia_testing melalui hak global, walaupun tidak ada grant aplikasi khusus pada mysql.db. Ketiadaan grant schema bukan bukti isolasi bila akun mempunyai hak global.

Satu baris PROXY mempunyai target user/host kosong pada metadata. Ini tidak membuktikan terdapat akun anonim yang aktif; inventaris mysql.user tidak memuat akun anonim. Tidak memakai proxy atau mencoba impersonasi.

Sifat read-only audit diperoleh dari statement yang dijalankan, bukan karena akun audit tidak mempunyai kemampuan tulis. Tidak menguji privilege melalui operasi tulis.

### 4.2 Scope schema, tabel, kolom, dan routine

| Sumber metadata | Hasil |
|---|---|
| mysql.db | Dua entri schema untuk akun sistem: mysql.session pada performance_schema dan mysql.sys pada sys |
| mysql.tables_priv | Dua entri sistem: akses mysql.session pada mysql.user dan mysql.sys pada sys.sys_config |
| mysql.columns_priv | Tidak ada entri |
| mysql.procs_priv | Tidak ada entri |
| Grant yang menyebut empat schema audit | Tidak ditemukan grant schema/table/column/routine khusus |
| Nama akun yang mengandung Campnesia | Tidak ada |

Tidak ditemukan grant tingkat schema aplikasi dengan pola wildcard yang mengenai empat target. Ini tidak menghapus risiko grant global akun audit.

Grant sistem di atas hanya dipakai untuk mengelompokkan akun sistem yang sudah locked. Audit tidak mengklaim telah mengaudit seluruh global privilege internal ketiga akun sistem; ketiganya bukan akun calon aplikasi. Akun yang relevan untuk calon aplikasi tidak ditemukan, sehingga tidak ada grant calon runtime/migrator/test yang dapat disahkan sebelum akun tersebut dibuat.

### 4.3 Role dan wildcard

| Metadata | Hasil |
|---|---|
| CURRENT_ROLE() | NONE |
| mandatory_roles | Kosong |
| activate_all_roles_on_login | OFF |
| mysql.role_edges | Tidak ada relasi role |
| mysql.default_roles | Tidak ada default role |
| partial_revokes | OFF |

Tidak ditemukan jalur role aktif/default/mandatory/transitif yang menambah hak akun relevan pada snapshot ini. Grant global langsung akun audit sudah cukup menjelaskan aksesnya; bukan berasal dari role aplikasi.

Dengan partial_revokes OFF, grant baru tingkat database perlu memperlakukan underscore pada campnesia_integration dan campnesia_integration_testing sebagai karakter literal. Jangan berasumsi quoting identifier saja menghilangkan wildcard. Belum ada grant target yang perlu diperbaiki sekarang; ini syarat review Stage 4. Tidak mengubah partial_revokes global. Rujukan: [MySQL 8.0 GRANT](https://dev.mysql.com/doc/refman/8.0/en/grant.html).

SHOW GRANTS memang merupakan pembacaan metadata assignment privilege/role, bukan eksekusi assignment tersebut. Semantik role dan grant merujuk [MySQL 8.0 SHOW GRANTS](https://dev.mysql.com/doc/refman/8.0/en/show-grants.html) dan [Grant Tables](https://dev.mysql.com/doc/refman/8.0/en/grant-tables.html).

## 5. Temuan Ponytail Audit

### Must fix sebelum aplikasi atau test memakai database baru

1. **Akun administratif tidak memberi isolasi database** — bukti: SHOW GRANTS akun audit dan CURRENT_USER().
   - **What this is:** aplikasi kandidat membutuhkan satu database demo khusus.
   - **Problem:** identitas audit memiliki DML/DDL dan hak administrasi global yang juga menjangkau dua database yang harus dilindungi.
   - **Fix:** pada tahap yang disetujui, buat akun runtime/migrator/test terpisah dengan scope literal masing-masing; jangan memasang akun audit pada environment aplikasi.
   - **If we skip it:** salah target koneksi atau test dapat mengubah schema existing meskipun .env dimaksudkan untuk integrasi.

2. **Tiga peran belum mempunyai identitas akun yang disepakati** — bukti: empat entri metadata akun dan docs/integration-database-plan-stage-3d.md bagian akun.
   - **What this is:** runtime, migrator, dan testing harus memiliki batas akses yang berbeda.
   - **Problem:** belum ada akun khusus dan belum ada username/host final; konflik nama persis dan grant per calon akun belum dapat dinyatakan selesai.
   - **Fix:** tentukan tiga pasangan username/host lokal pada persetujuan Stage 4, cek ulang keberadaannya, lalu provision hanya identitas baru yang disetujui.
   - **If we skip it:** tim dapat memakai ulang akun existing atau memberikan satu akun akses demo dan test sekaligus.

3. **Nama schema mempunyai underscore pada server dengan partial_revokes OFF** — bukti: nama rancangan dan SHOW VARIABLES.
   - **What this is:** grant harus membatasi akses ke satu schema persis.
   - **Problem:** penulisan grant tingkat database yang mengabaikan makna wildcard dapat memberi cakupan di luar nama literal yang dimaksud.
   - **Fix:** review bentuk grant sesuai MySQL 8.0.30, gunakan scope literal, lalu periksa assignment dan role efektif; jangan mengubah pengaturan global sebagai jalan pintas.
   - **If we skip it:** isolasi yang tertulis di rencana bisa berbeda dari hak yang sebenarnya diberikan server.

### Should fix sebelum testing

4. **Konfigurasi test existing masih mengunci database lama** — bukti statis dari Stage 3D: backend/phpunit.xml:26–32, backend/tests/TestCase.php:14–15, concurrency worker dan fixture.
   - **What this is:** test membutuhkan database disposable yang terpisah.
   - **Problem:** target hardcoded masih campnesia_testing; provisioning schema test baru saja tidak mengubah perilaku test.
   - **Fix:** setelah persetujuan perubahan source/test terpisah, selaraskan semua guard/environment worker ke target testing baru dan akun yang terbatas.
   - **If we skip it:** menjalankan test lama masih berpotensi mengubah database existing yang wajib dilindungi.

Temuan 4 berasal dari source audit Stage 3D, bukan pengujian baru. Tidak ada perbaikan diterapkan.

## 6. Risiko konflik dan bagian yang belum diverifikasi

**Tidak ditemukan saat audit:** konflik nama kedua schema target, target berisi data yang tidak dikenal, error akses metadata grant, role aplikasi, akun Campnesia existing, atau grant schema target berbentuk wildcard.

**Belum dapat diverifikasi karena objek belum dibuat atau keputusan belum lengkap:**

- Nama/host akun final, credential handling, metode autentikasi dan grant calon runtime/migrator/test.
- Keberhasilan login dan pembatasan hak calon akun yang belum ada.
- Kepastian nama tetap kosong pada waktu Stage 4; preflight tidak mereservasi objek.
- Schema/tabel/data calon database, migration, runtime Laravel, dan test.
- Snapshot ini tidak mengunci grant/account/schema terhadap perubahan pihak lain.

Tidak membaca isi campnesia atau campnesia_testing. Metadata keamanan server yang diizinkan dibaca untuk audit grant; password/hash/authentication string tidak pernah diminta. Tidak memakai SHOW CREATE USER.

Tidak ada kondisi berhenti berupa target existing dengan isi tidak diketahui atau query grant yang ditolak pada pelaksanaan ini. Kekurangan username/host final merupakan keputusan provisioning yang masih harus ditetapkan, bukan alasan menebak akun atau memperluas scope audit.

## 7. Rekomendasi kelanjutan Stage 4

**Layak bersyarat untuk provisioning terbatas, bukan izin menjalankannya sekarang.** Prasyarat desain berikut harus tercantum pada persetujuan:

1. Dua schema baru persis: campnesia_integration dan campnesia_integration_testing; charset utf8mb4, collation utf8mb4_unicode_ci.
2. Tiga akun baru dengan username/host final yang disetujui. Runtime hanya DML sesuai kebutuhan demo; migrator hanya schema demo sesuai pekerjaan yang disetujui; akun testing hanya schema test baru.
3. Tidak ada hak global, akses ke dua schema existing, role yang memperluas scope, atau grant option untuk akun aplikasi baru.
4. Grant memakai scope literal dan akun host lokal yang telah ditentukan; verifikasi metadata pascaprovisioning tanpa mencoba tulis ke schema lama.
5. Preflight ulang tepat sebelum perubahan. Jika schema/akun target ternyata sudah ada, berhenti tanpa overwrite, drop, reuse, atau reset.

Izin provisioning database/akun/grant tidak otomatis mengizinkan perubahan .env/APP_KEY, instalasi dependency, migration, seeder, perubahan test, atau menjalankan aplikasi. Pekerjaan tersebut tetap mengikuti titik persetujuan Stage 3D.

Stage 4 perlu menghindari dampak pada sumber yang sudah ada. Tidak ada rekomendasi memodifikasi grant/password akun lama atau menghapus akun sistem.

## 8. Jejak read-only dan integritas

Satu koneksi dan 12 query metadata berhasil. Query yang dijalankan hanya:

- SELECT identitas server dan CURRENT_ROLE.
- SELECT information_schema.SCHEMATA untuk empat nama yang ditetapkan.
- SHOW VARIABLES untuk mandatory_roles, activate_all_roles_on_login, partial_revokes.
- SHOW GRANTS identitas koneksi.
- SELECT kolom nonrahasia pada mysql.user serta scope grant dari mysql.db, tables_priv, columns_priv, procs_priv.
- SELECT metadata role_edges, default_roles, dan proxies_priv.

Tidak ada SELECT * atau pengambilan kolom autentikasi. Tidak ada pembacaan data aplikasi, pemberian grant, perubahan role, pembuatan akun/schema, DDL/DML, command Laravel, test, instalasi atau operasi Git. Output SHOW GRANTS hanya dibaca; tidak dijalankan ulang sebagai SQL.

Hanya docs/database-preflight-stage-3e.md dibuat. Snapshot awal 808 file kandidat, mengecualikan .git dan laporan baru ini:

2bfad58405ebdad1b46ed9c3f102b39f8f3ac02bdc8eaa55de0c50020d179d22.

Verifikasi akhir berhasil: seluruh 808 file kandidat sebelumnya tetap memiliki digest gabungan yang sama. Hanya laporan Stage 3E ditambahkan. Pemeriksaan laporan tidak menemukan assignment password, URI berkredensial, private key atau signature service token. Source Flutter/Laravel asli, repository pembanding, backup, dan konfigurasi tidak ditulis. Aktivitas internal MySQL seperti statistik/log dapat berubah karena koneksi; hash workspace bukan bukti datadir tidak berubah secara internal.

**Verdict:** prasyarat metadata database dan grant relevan berhasil diverifikasi; Stage 4 hanya boleh dimulai setelah persetujuan scope provisioning dan nama/host akun final.

**Not checked:** data aplikasi, credential/hash, kesehatan data menyeluruh, global privilege penuh akun sistem terkunci, objek yang belum dibuat, migration/test/runtime, dan perubahan bersamaan di luar snapshot audit.

**Status akhir: read-only. Berhenti dan tunggu persetujuan pengguna.**
