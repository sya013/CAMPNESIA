# Campnesia UAS: MySQL & Database Environment Audit

Stage 3C-Pre. Tanggal pemeriksaan: 22 November 2026, Asia/Jakarta.

Workspace: C:/hehe/campnesia/integration-workspace.

Target demo: Flutter Android Emulator -> http://10.0.2.2:8000/api/v1/ -> Laravel lokal menggunakan PHP Laragon. Koneksi database Laravel nantinya berlangsung dari laptop, bukan langsung dari emulator ke MySQL.

## 1. Kesimpulan kesiapan

**Kesiapan MySQL untuk backend kandidat belum dapat dipastikan.** Instalasi MySQL dan data fisik terkait Campnesia ditemukan. Berbeda dari Stage 3A, saat audit ini Laragon dan dua proses mysqld sudah terlihat. Namun pemeriksaan TCP tidak menemukan listener 3306/33060 atau listener TCP pada PID MySQL yang teridentifikasi.

Konfigurasi statis menunjuk port 3306 dan C:/laragon/data/mysql-8. Direktori itu berisi folder campnesia serta campnesia_testing dengan file .ibd. Ini adalah bukti keberadaan file pada disk, bukan bukti server menerima koneksi, database terdaftar pada instance aktif, tabel sehat, atau migration sudah berjalan.

Folder campnesia_integration tidak ditemukan pada data directory tersebut. Nama ini hanya ditetapkan dalam template kandidat; keberadaan database logisnya tetap belum diverifikasi. Tidak ada alasan untuk otomatis membuatnya, menggunakan database sumber, memulai ulang server, atau menjalankan migration berdasarkan laporan ini.

## 2. Cara membaca tingkat pembuktian

| Tingkat | Arti |
|---|---|
| Fakta ditemukan | Path/file/proses/listener yang benar-benar diamati, atau nilai pada konfigurasi yang dibaca secara statis |
| Indikasi metadata | Makna yang diduga dari nama folder/file, versi resource executable, atau kemiripan nama tablespace; belum diverifikasi melalui server |
| Belum diverifikasi | Konfigurasi efektif proses, koneksi, database logis, user, privilege, isi data, schema, migration, serta kesiapan runtime |

Tidak ada client/server database dijalankan oleh audit, tidak ada koneksi TCP database dibuka, dan tidak ada SQL. Proses MySQL yang terlihat sudah berjalan ketika diperiksa, bukan dimulai oleh audit.

## 3. Instalasi MySQL/MariaDB

### 3.1 Direktori dan executable

| Lokasi | Hasil |
|---|---|
| C:/laragon/bin/mysql/ | Satu direktori distribusi: mysql-8.0.30-winx64 |
| C:/laragon/bin/mariadb/ | Tidak ditemukan |
| C:/laragon/bin/mysql/mysql-8.0.30-winx64/bin/mysqld.exe | Ada; 52.037.776 byte |
| C:/laragon/bin/mysql/mysql-8.0.30-winx64/bin/mysql.exe | Ada; 7.321.232 byte |
| Distribusi yang sama | mysqladmin.exe, mysqldump.exe dan sejumlah utilitas MySQL juga tersedia; tidak dijalankan |

FileVersion dan ProductVersion Windows pada mysql.exe dan mysqld.exe sama-sama **8.0.30.0**. Nilai ini dibaca dari metadata executable melalui VersionInfo, bukan melalui --version atau eksekusi program.

laragon/usr/laragon.ini:17–19 memilih Version=mysql-8.0.30-winx64 dan menyimpan Use=-1. Makna operasional Use=-1 tidak diasumsikan; proses yang benar-benar berjalan dicatat terpisah.

Tidak ditemukan distribusi MariaDB pada direktori bin MariaDB yang diperiksa. Ini bukan inventaris seluruh software database di semua drive, WSL, container, atau komputer lain.

### 3.2 Direktori data dan kemungkinan arsip lama

Pada C:/laragon/data ditemukan:

- mysql-8: cocok dengan datadir yang tertulis dalam my.ini.
- mysql-8.4.bak: berisi artefak data MySQL dan direktori sistem; nama mengindikasikan salinan/arsip lama, tetapi versi server pembuat serta konsistensi/recoverability tidak diketahui.

Tidak ada executable MySQL 8.4 yang ditemukan pada distribusi bin MySQL Laragon yang diperiksa. Nama mysql-8.4.bak tidak membuktikan ada server 8.4 terpasang atau berjalan. Jangan mengarahkan MySQL 8.0.30 ke arsip tersebut atau menyalin file data antarversi.

## 4. Service, proses, dan listener

### 4.1 Pengamatan OS

| Pemeriksaan | Hasil |
|---|---|
| Get-Service, filter nama/display name mysql/maria/laragon | Query berhasil; tidak ada service cocok yang ditampilkan |
| Get-Process | laragon PID 4616, path C:/laragon/laragon.exe |
| Get-Process | mysqld PID 17488, path distribusi MySQL 8.0.30 di atas |
| Get-Process | mysqld PID 28704, path distribusi MySQL 8.0.30 di atas |
| CIM Win32_Process | Ditolak: Access denied. Tidak dilakukan eskalasi izin |
| netstat -ano -p tcp, port 3306/33060 | Tidak ditemukan baris pada dua port tersebut |
| netstat, PID 17488/28704 | Tidak ditemukan LISTENING TCP pada kedua PID; PID 17488 mempunyai empat baris koneksi loopback ESTABLISHED di port ephemeral |

Pemeriksaan proses dan listener diulang selama audit dan memberikan hasil inti yang sama. PID hanya berlaku pada saat pengamatan.

Koneksi loopback yang terlihat adalah koneksi milik proses yang sudah ada. Audit hanya membaca tabel socket OS dan tidak membuat koneksi tersebut. Koneksi ephemeral itu tidak membuktikan akses database tersedia.

### 4.2 Interpretasi yang diperbolehkan

**Fakta:** ada proses MySQL, tetapi listener TCP target tidak terlihat. Tidak adanya Windows service yang cocok tidak berarti proses MySQL tidak berjalan; Laragon dapat mengelola proses tanpa service bernama MySQL.

**Belum diketahui:** hubungan parent/child kedua PID, command line, file option yang benar-benar dipakai, alasan belum ada listener, status startup/recovery, transport non-TCP, dan apakah proses dapat melayani query. Dua PID tidak otomatis berarti dua instance database, konflik port, atau korupsi.

Tidak ada port alternatif MySQL yang ditemukan dalam option file Laragon yang diperiksa. Seluruh baris TCP milik PID yang teridentifikasi diperiksa untuk kemungkinan port lain, tanpa melakukan probe.

Tidak dilakukan pembacaan error log, query server, enumerasi named pipe dengan client, atau percobaan koneksi. Karena itu penyebab ketidaksesuaian proses/listener tidak didiagnosis sebagai bug tertentu.

## 5. Konfigurasi statis MySQL/Laragon

### 5.1 Option file yang ditemukan

File relevan:

1. C:/laragon/bin/mysql/mysql-8.0.30-winx64/my.ini.
2. C:/laragon/usr/laragon.ini.

Penelusuran nama my.ini/my.cnf pada bin/mysql, etc, usr, tmp, dan data Laragon menemukan satu my.ini di atas. Tidak ditemukan my.ini/my.cnf pada C:/ atau C:/Windows/ dalam pemeriksaan path default tersebut. Tidak ditemukan directive !include/!includedir dalam my.ini yang dibaca.

File option lain yang diberikan melalui command line tetap mungkin; command line efektif tidak diperoleh karena keterbatasan CIM.

| Pengaturan | Nilai pada file | Batas kesimpulan |
|---|---|---|
| [client] port, my.ini:3 | 3306 | Default client dari file, bukan hasil koneksi |
| [mysqld] port, my.ini:7 | 3306 | Konfigurasi statis, belum terbukti efektif pada proses |
| [client]/[mysqld] socket, my.ini:4,8 | /tmp/mysql.sock | Literal konfigurasi; tidak membuktikan socket/named pipe tersebut ada atau dipakai di Windows |
| datadir, my.ini:20 | C:/laragon/data/mysql-8 | Path ada; keterikatan instance aktif belum diverifikasi |
| basedir | Tidak dinyatakan eksplisit | Lokasi executable diketahui dari proses/metadata |
| bind-address / mysqlx-bind-address | Tidak dinyatakan eksplisit | Jangan menyimpulkan loopback-only atau semua-interface |
| mysqlx-port | Tidak dinyatakan eksplisit | Port efektif plugin X tidak diketahui |
| skip-networking / named-pipe / enable-named-pipe / shared-memory | Tidak ditemukan sebagai setting aktif pada my.ini | Tidak cukup untuk memastikan transport efektif karena command-line override belum diketahui |
| default_authentication_plugin, my.ini:21 | mysql_native_password | Nama plugin pada file, bukan bukti user/plugin efektif atau keberhasilan login |
| secure-file-priv, my.ini:18 | Nilai kosong | Dicatat sebagai konfigurasi; privilege FILE dan perilaku efektif tidak diuji |
| laragon.ini [mysql] Version | mysql-8.0.30-winx64 | Pilihan distribusi dalam konfigurasi Laragon |

Tidak ditemukan setting username/password/token pada dua INI yang diperiksa. Ini **tidak** berarti akun MySQL tanpa password atau credential belum pernah dibuat. Credential/user/privilege dalam sistem MySQL tidak diperiksa.

Pada lokasi profil yang diperiksa, AppData/Roaming/MySQL/.mylogin.cnf dan profil .my.cnf tidak ditemukan. Tidak dibuka credential store, key/certificate contents, .env sumber, atau konfigurasi aplikasi database untuk mencari password.

Data directory mempunyai file dengan nama key/certificate. Hanya keberadaan metadata dicatat; isi file tidak dibaca dan tidak disalin.

## 6. File database, dump, dan backup

### 6.1 Artefak terkait Campnesia di data directory

| Path di C:/laragon/data/mysql-8/ | Fakta filesystem | Yang tidak boleh disimpulkan |
|---|---|---|
| campnesia/ | Ada 21 file .ibd pada tingkat direktori itu | Bukan bukti database aktif/terdaftar, isi data, schema terbaru, atau integritas tablespace |
| campnesia_testing/ | Ada 21 file .ibd | Bukan database yang boleh diasumsikan kosong/disposable; status dan pemiliknya belum diketahui |
| campnesia_test/ | Direktori ada, tidak ada file reguler pada tingkat langsung | Bukan bukti database logis kosong atau tidak ada |
| campnesia@002dbackend/ | Direktori ada, tidak ada file reguler pada tingkat langsung | Nama fisik tidak dianggap sebagai nama database aktif yang telah dikonfirmasi |
| campnesia_integration/ | Tidak ditemukan pada path tersebut | Bukan bukti SQL bahwa database logis tidak ada pada instance lain atau penyimpanan lain |

Nama file .ibd pada campnesia dan campnesia_testing mencakup:

users, password_reset_tokens, sessions, personal_access_tokens, categories, products, orders, order_items, payments, business_settings, favorites, tasks, contacts, internal_messages, mailbox_entries, cache, cache_locks, jobs, job_batches, failed_jobs, migrations.

Kemiripan nama dengan kebutuhan Laravel adalah **indikasi metadata**, bukan inspeksi tabel. Tidak dibaca isi .ibd, ibdata, redo/undo, binary log, data dictionary, SQLite, dump, atau file migration history database.

### 6.2 Artefak pada workspace/sumber/backup

| Area | Artefak yang ditemukan secara metadata |
|---|---|
| integration-workspace | Tidak ditemukan SQLite, .db, .sql, .sql.gz, .sql.zip, .sql.bak atau .dump pada ruang pencarian project yang dijelaskan di bawah |
| Flutter F: C:/hehe/CAMPNESIA-main | backend/.data/auth.sqlite, 4.096 byte |
| Laravel L: C:/laragon/www/campnesia | database/database.sqlite, 0 byte |
| Repository G: C:/hehe/campnesia/CAMPNESIA | Tidak ditemukan artefak dengan pola tersebut pada ruang pencarian |
| Backup tiga sumber | 01-flutter-active/backend/.data/auth.sqlite, 4.096 byte; 02-laravel-active/database/database.sqlite, 0 byte |

File SQLite F sesuai lokasi backend Dart lama menurut dokumentasi. Isi dan kegunaannya tidak diperiksa; tidak dianggap sebagai database Laravel kandidat atau sebagai sumber migrasi data yang siap dipakai. File nol byte L tidak membuktikan schema SQLite tersedia.

Backup yang diperiksa: C:/hehe/campnesia/workspace-backups/campnesia-workspace-backup-20261122-183833-WIB. Backup folder project ini tidak otomatis merupakan backup MySQL server pada C:/laragon/data. Tidak ditemukan dump SQL Campnesia pada ruang pencarian yang dilakukan.

Pada bin/mysql dan etc/apps/phpMyadmin terdapat enam file SQL dengan nama installer/uninstaller/upgrade bawaan software. Berdasarkan lokasi/nama, file-file ini bukan dump Campnesia yang teridentifikasi; isinya tidak dibuka. Audit tidak memakai phpMyAdmin untuk mengakses database.

### 6.3 Batas pencarian artefak

Pencarian project meliputi workspace, F, L, G, dan backup yang disebutkan. Direktori .git, vendor, node_modules, build, .gradle, dan .dart_tool tidak ditelusuri untuk dump, serta junction/symlink tidak diikuti. Untuk Laragon, pencarian file option/SQL/SQLite meliputi bin/mysql, etc, usr, tmp, dan data.

Tidak dilakukan pencarian seluruh laptop/drive, folder project lain yang tidak terkait, inspeksi isi arsip ZIP umum, atau pemeriksaan backup eksternal. Maka “tidak ditemukan” dibatasi pada lokasi dan pola nama yang diperiksa, bukan pernyataan bahwa tidak ada backup SQL di mana pun.

## 7. Kebutuhan Laravel kandidat

### 7.1 Driver dan nama database

| Sumber konfigurasi | Kondisi statis |
|---|---|
| backend/config/database.php:20 | Default env(DB_CONNECTION, sqlite) |
| database.php:35–44 | SQLite fallback memakai env DB_DATABASE atau database/database.sqlite |
| database.php:47–64 | MySQL memakai DB_URL; host default 127.0.0.1, port 3306, nama fallback laravel, DB_SOCKET opsional, engine tidak dipaksakan |
| backend/.env.example:12–18 | Template memilih mysql, 127.0.0.1:3306, campnesia_integration; field credential kosong dan DB_URL kosong |
| backend/.env | Tidak ada pada kandidat; template bukan environment aktif |
| backend/phpunit.xml:26–32 | Memaksa mysql, campnesia_testing, host 127.0.0.1, port 3306, dan DB_URL kosong; nilai credential tidak disalin ke laporan |
| backend/tests/TestCase.php:11–18 | Menolak driver selain mysql atau nama selain campnesia_testing |
| backend/docs/CAMPNESIA.md:38 dan frontend/docs/laravel-integration.md:3 | Dokumentasi sumber menyebut database campnesia |

**Indikasi pemisahan:** nama calon database kandidat campnesia_integration berbeda dari campnesia pada dokumentasi sumber dan campnesia_testing pada pengujian. Pemisahan ini belum diterapkan sebagai konfigurasi aktif atau database yang telah dikonfirmasi.

.env milik sumber L ada sebagai file, tetapi tidak dibuka atau disalin. Tidak diketahui apakah nilai efektif sumber L saat ini sama dengan dokumentasinya. Environment shell, cached configuration, connection URL, dan command-line override belum digunakan untuk mengakses Laravel.

Jangan menyalakan kandidat tanpa environment yang disetujui: fallback SQLite dan fallback nama MySQL laravel bukan pengganti keputusan database. DB_URL juga dapat mengubah target jika kelak diisi.

### 7.2 Tabel dan kolom penting berdasarkan migration

Terdapat 15 file migration. Source mendefinisikan 20 tabel aplikasi/infrastruktur, ditambah kebutuhan tabel metadata migrations Laravel.

| Kelompok | Tabel/kolom yang harus tersedia sesuai source final |
|---|---|
| Akun dan sesi | users: name/email/password, phone/role/address, anonymized_at; password_reset_tokens; sessions; personal_access_tokens |
| Katalog | categories; products: category_id, price_per_day, stock, image, is_active, recommended_for |
| Pesanan | orders: user_id, order_number, request_key, start_date/end_date, total_price, status, notes, payment_due_at, payment_option, cancellation_reason |
| Item pesanan | order_items: order_id/product_id, product_name/category_name, quantity, price, rental_days, subtotal |
| Pembayaran | payments: order_id/request_key, amount, proof_path, status, bank snapshot, is_demo, review_note/reviewed_by/reviewed_at |
| Pengaturan operasional | business_settings: identitas usaha, bank/payment_demo, pickup_address/operating_hours/pickup_notes/admin_contact |
| Dashboard existing | favorites, tasks, contacts, internal_messages, mailbox_entries |
| Infrastruktur | cache, cache_locks, jobs, job_batches, failed_jobs; migrations untuk pelacakan framework |

Constraint penting dari source: unique orders(user_id,request_key), order_items(order_id,product_id), payments(order_id,request_key), foreign keys, dan transaksi/kunci row untuk stok/pembayaran. Keberadaan serta penerapannya pada MySQL belum diverifikasi.

Urutan migration yang penting:

- Migration awal katalog memakai rental_price dan item memakai daily_rate. 2026_11_10_140614_reconcile_campnesia_schema.php menggantinya menjadi price_per_day dan price.
- 2026_11_12_145500_add_transfer_payments.php menambah payments, payment_due_at, dan bank settings.
- 2026_11_12_153347_backfill_unpaid_order_deadlines.php mengandung UPDATE data order; ini bukan perubahan schema saja.
- 2026_11_13_211142_add_mobile_rental_fields.php menambah payment_option dan pickup settings.
- 2026_11_19_161436_add_account_anonymization_and_order_cancellation_reason.php menambah anonymized_at dan cancellation_reason.
- 2026_11_22_163659_add_recommended_for_to_products_table.php menambah JSON recommended_for.

Semua status migration **belum diketahui**, baik pada sumber, kandidat, maupun testing. File migrations.ibd tidak mengungkap daftar migration yang telah dijalankan. Tidak ada migrate:status atau command Artisan lain dijalankan. Rincian seluruh file migration dan kolom tersedia dalam baseline-audit.md, bagian database; laporan ini tidak mengubahnya.

## 8. Risiko dan rekomendasi

| Risiko/ketidakpastian | Rekomendasi untuk tahap yang perlu persetujuan berikutnya |
|---|---|
| Proses mysqld ada tetapi listener TCP tidak terlihat | Minta tahap diagnosis terbatas atas instance/proses/config efektif. Jangan otomatis menjalankan server kedua, kill/restart proses, atau mengganti port |
| Tidak diketahui file konfigurasi efektif karena CIM ditolak | Gunakan informasi Laragon yang tersedia pada tahap yang diizinkan; tidak meminta eskalasi izin dalam audit ini |
| Datadir memuat beberapa folder Campnesia dan arsip 8.4 | Identifikasi pemilik/tujuan data lebih dahulu; jangan menyalin, memindahkan, memperbaiki tablespace atau mengarahkan versi server berbeda |
| campnesia_testing sudah memiliki file fisik | Jangan menganggapnya disposable. Konfirmasi kepemilikan dan rencana isolasi sebelum test yang dapat refresh/migrate |
| Database kandidat baru hanya ada dalam template | Setujui nama/driver/host/akun terpisah dahulu. Tidak membuat database atau .env pada tahap ini |
| Folder project backup bukan backup MySQL terverifikasi | Jika backup database dibutuhkan, minta izin dan susun prosedur backup konsisten tersendiri; jangan menyalin datadir yang sedang dipakai |
| File .ibd mirip tabel kebutuhan Laravel | Jangan menyimpulkan schema/migration cocok. Verifikasi SQL metadata hanya boleh pada tahap koneksi read-only yang secara eksplisit diizinkan |
| Socket/bind/transport efektif tidak diketahui | Jangan membuka MySQL ke jaringan atau emulator. Target emulator adalah HTTP Laravel; database tetap diakses backend laptop sesuai keputusan berikutnya |
| Credential/privilege belum diverifikasi | Jangan mencoba password tebakan, mengambil credential sumber, membuat user, atau memakai akun luas secara otomatis |
| Hooks dependency dan migration dapat boot/write aplikasi | Pertahankan pemisahan tahap dependency, environment, koneksi, migration, dan testing. Tidak melanjutkan instalasi dari audit ini |

Urutan yang disarankan: selesaikan identifikasi proses/listener yang sudah ada terlebih dahulu; setelah persetujuan terpisah baru lakukan pemeriksaan koneksi dan metadata database secara terbatas; sesudah itu tim menentukan isolasi kandidat/testing dan prosedur pengamanan data. Persetujuan untuk diagnosis atau koneksi read-only tidak otomatis mengizinkan migration, seeder, import, atau pembuatan user.

## 9. Yang belum dapat dipastikan

- Server berhasil menyelesaikan startup dan menerima koneksi.
- Instance/datadir/option file yang efektif pada PID yang terlihat.
- Alasan tidak ditemukannya listener TCP standar maupun port alternatif pada PID tersebut.
- Database logis campnesia, campnesia_testing atau campnesia_integration pada instance aktif.
- User, password, metode autentikasi efektif, dan privilege.
- Keberadaan tabel secara logis, kolom/index/FK/engine/collation, row count atau isi data.
- Status migration/seeder, validitas data demo, stok/pembayaran, serta setting usaha.
- Konsistensi backup .bak, recoverability .ibd, atau kompatibilitas antarversi server.
- Koneksi Laravel/PDO, HTTP API, dan integrasi Android Emulator.

## 10. Pemeriksaan yang dilakukan dan sengaja tidak dilakukan

**Dilakukan:** metadata direktori/file; Windows VersionInfo executable; Get-Service/Get-Process; upaya CIM yang ditolak; pembacaan netstat; INI dengan hanya setting nonrahasia dilaporkan; konfigurasi Laravel/template/testing; migration source; referensi nama database pada dokumentasi; inventaris nama/ukuran file database/dump tanpa membaca isinya; verifikasi integritas.

**Tidak dilakukan:** eksekusi mysql.exe/mysqld.exe/mariadb.exe/client lain termasuk --version; start/stop/restart service; koneksi TCP atau login; SQL/PDO/DB facade; phpMyAdmin/Adminer/DBeaver; pembacaan isi data/dump/error log/key; import/export/copy database; membuat user/privilege; Artisan/migration/seeder/test; dependency install; operasi Git; perubahan .env/key/source/configuration.

## 11. Integritas dan batas akhir

Sebelum audit, 803 file kandidat yang telah ada di-hash dengan SHA-256; laporan baru ini dan .git dikecualikan. Tidak ada artefak database/dump ditemukan pada ruang kandidat yang diperiksa. Pemeriksaan sumber/backup memakai metadata path, ukuran, mtime, atribut file, serta target link, sehingga isi SQLite, database, .env sumber, dan backup tidak perlu dibaca.

Metadata sebelum dan sesudah pemeriksaan sumber sama untuk F, L, G, dan backup: masing-masing 3.670, 18.303, 4.230, dan 26.217 entri file/link yang dihitung. Angka ini mencakup link sebagai entri metadata; bukan klaim jumlah file reguler backup baru. Pemeriksaan metadata bukan verifikasi isi data database atau checksum penuh backup.

Verifikasi akhir: seluruh 803 file kandidat sebelumnya tetap mempunyai digest gabungan path dan SHA-256 yang sama, ee4c5bafb5ccda0d00d651276a215e43874aa1ffe7f33f02153eea52c179567e. Hanya laporan baru ini yang dibuat. Hash my.ini dan laragon.ini juga tetap sama. Tidak ada penulisan ke source/backup/datadir. Perubahan internal yang mungkin dilakukan proses MySQL yang sudah berjalan berada di luar pengamatan integritas project; audit tidak membaca/mengunci file data untuk membuktikan database diam.

**Keputusan akhir:** MySQL terpasang dan prosesnya terdeteksi, tetapi kesiapan koneksi serta database Laravel kandidat **belum dapat dipastikan**. Berhenti setelah laporan, tanpa perbaikan, instalasi, atau pengujian koneksi otomatis.
