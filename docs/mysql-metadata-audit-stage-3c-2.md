# Campnesia UAS: MySQL Connection & Metadata Audit

Stage 3C-2. Tanggal: 22 November 2026, Asia/Jakarta.

Workspace: C:/hehe/campnesia/integration-workspace.

**Status: tahap koneksi dihentikan pada pemeriksaan awal.** Listener TCP 3306 tidak terdeteksi melalui netstat maupun enumerasi .NET. Sesuai bagian 3 instruksi pengguna, audit tidak berlanjut ke autentikasi atau query metadata.

## 1. Status listener sebelum koneksi

| Pemeriksaan | Hasil aktual |
|---|---|
| Proses Laragon | PID 4616, mulai 22 November 2026 22:38:47 WIB |
| Proses MySQL | PID 17488 dan 28704, keduanya mulai sekitar 22:38:49 WIB |
| Executable kedua proses | C:/laragon/bin/mysql/mysql-8.0.30-winx64/bin/mysqld.exe |
| netstat -ano, baris TCP dengan local port 3306/33060 | Tidak ditemukan; perintah berhasil, exit code 0 |
| .NET GetActiveTcpListeners(), port 3306 | Jumlah listener cocok: 0 |

Pemeriksaan membaca tabel socket OS, tanpa TCP probe atau handshake database. Hasilnya membuktikan bahwa listener belum terlihat dari konteks audit, bukan membuktikan database rusak atau server pasti berhenti.

Instruksi yang diterapkan: jika listener tetap tidak terlihat, jangan mencoba named pipe/shared memory/socket/protokol lain; jika port 3306 tidak tersedia, hentikan tahap koneksi dan laporkan. Tidak dilakukan pemeriksaan koneksi alternatif.

## 2. Metode koneksi

Tidak ada metode koneksi database yang dijalankan. Target yang diizinkan pengguna adalah TCP lokal 127.0.0.1:3306, tetapi prasyarat listener belum terpenuhi.

Tidak menjalankan mysql.exe, client lain, PDO, Laravel, Artisan, aplikasi database, atau script penghubung. Tidak mencoba host remote, port lain, named pipe, socket, atau shared memory.

## 3. Status autentikasi

**Tidak dicoba.** Tidak ada credential yang dibaca/dicari, password ditebak, atau akun dipakai. Tidak menggunakan root. Tidak meminta password ditulis pada command line/script/file.

Karena koneksi dihentikan sebelum tahap credential, laporan ini tidak menyimpulkan bahwa credential salah, benar, tersedia, atau tidak tersedia. Akun yang boleh digunakan tetap perlu ditetapkan secara eksplisit apabila pemeriksaan listener kelak memenuhi syarat.

## 4. Metadata server

Tidak ada SELECT VERSION(), pembacaan @@hostname/@@port/@@datadir/charset/collation, atau query lainnya.

MySQL 8.0.30 dari metadata executable dan pesan startup adalah temuan tahap sebelumnya. Itu bukan hasil query versi server pada Stage 3C-2. Konfigurasi efektif server dan kemampuan menerima koneksi belum diverifikasi.

Stage 3C-1 mencatat log ready pada port 3306/33060 untuk PID aktif, sementara enumerasi OS tidak memperlihatkannya. Audit ini tidak mengubah laporan tersebut atau menetapkan penyebab perbedaan tanpa bukti baru.

## 5. Daftar database yang ditemukan

**Tidak diperoleh daftar schema logis.** information_schema.SCHEMATA tidak di-query.

Folder fisik yang dicatat Stage 3C-Pre tetap merupakan bukti filesystem historis, bukan daftar database dari server. Tidak menganggap nama pada folder, dokumentasi, atau template sebagai schema yang sudah dikonfirmasi.

## 6. Perbandingan tiga database

| Nama yang diminta | Ada/tidak sebagai schema logis | Jumlah/daftar tabel | Engine | Tabel migrations | Migration/batch terakhir |
|---|---|---|---|---|---|
| campnesia | Belum diverifikasi | Belum diperiksa | Belum diperiksa | Belum diperiksa | Belum diperiksa |
| campnesia_testing | Belum diverifikasi | Belum diperiksa | Belum diperiksa | Belum diperiksa | Belum diperiksa |
| campnesia_integration | Belum diverifikasi | Belum diperiksa | Belum diperiksa | Belum diperiksa | Belum diperiksa |

“Belum diverifikasi” tidak berarti schema tidak ada. Tidak membuat campnesia_integration. Tidak memperlakukan campnesia_testing sebagai database disposable atau target test, dan tidak memakai campnesia sumber sebagai database integrasi.

## 7. Daftar tabel dan engine

Tidak membaca information_schema.TABLES. Tidak memperoleh TABLE_TYPE, ENGINE, atau estimasi TABLE_ROWS. Tidak membaca isi tabel aplikasi atau melakukan hitungan row.

Daftar file .ibd dari tahap sebelumnya tidak dikonversi menjadi klaim keberadaan tabel logis.

## 8. Metadata migration

Tidak memeriksa tabel migrations dan tidak menjalankan SELECT migration, batch. Status migration seluruh database belum diketahui.

Tidak menjalankan migration, migrate:status, seeder, test, atau command Artisan lainnya.

## 9. Perbandingan struktur aktual dengan migration kandidat

Tidak membaca information_schema.COLUMNS. Karena struktur aktual belum diperoleh, tidak ada perbandingan yang dapat dinyatakan cocok/tidak cocok.

Kebutuhan schema dari source tetap merujuk baseline-audit.md dan mysql-database-audit-stage-3c-pre.md. Keberadaan source migration bukan bukti penerapannya pada database.

## 10. Temuan dan risiko

1. **Prasyarat koneksi belum terpenuhi dalam observasi audit:** proses ada tetapi listener lokal 3306 tidak terlihat.
2. **Metadata database tetap belum diketahui:** tidak ada bukti baru mengenai schema, tabel, engine, migration, credential, atau privilege.
3. **Menggunakan jalur alternatif akan melanggar batas tahap ini:** named pipe, shared memory, port lain, atau remote tidak dicoba.
4. **Tidak ada bukti kerusakan database:** tidak dilakukan repair/recovery, restart, atau perubahan firewall/config.
5. **Risiko salah target tetap ada untuk tahap mendatang:** nama template/folder tidak cukup menentukan instance atau database yang boleh dipakai.

## 11. Batas pemeriksaan

Dilakukan: pembacaan instruksi Stage 3C-2, hash file kandidat sebelum audit, Get-Process, netstat, enumerasi listener .NET, penulisan laporan, serta verifikasi hash akhir.

Sengaja tidak dilakukan: koneksi/probe, pembacaan credential, autentikasi, SQL dalam bentuk apa pun, akses information_schema, pembacaan tabel migrations/aplikasi, executable database, Artisan, instalasi, migration/seeder/test, perubahan source/config/environment, operasi Git, atau perubahan backup.

Tidak meneruskan diagnosis log atau konfigurasi karena instruksi tahap ini meminta berhenti pada prasyarat port yang belum terpenuhi.

## 12. Rekomendasi database dan tahap berikutnya

**Belum ada database aktual yang dapat direkomendasikan sebagai siap digunakan.** campnesia_integration tetap nama calon pemisahan pada template sebelumnya; ini rekomendasi tujuan isolasi, bukan schema yang sudah ditemukan.

Langkah aman berikutnya adalah persetujuan untuk menyelesaikan ketidaksesuaian visibilitas listener dengan status/log MySQL, misalnya membandingkan enumerasi socket pada sesi desktop pengguna tanpa perubahan service. Jangan mengaktifkan listener atau mengganti port otomatis.

Jika listener lokal 3306 kemudian terverifikasi, tetapkan akun lokal yang secara eksplisit diizinkan, utamakan akun read-only yang sesuai, dan jalankan kembali tahap metadata sesuai izin. Jangan memakai root tanpa izin eksplisit. Persetujuan metadata tidak mencakup pembuatan database, .env, migration, atau privilege.

## 13. Verifikasi tidak ada operasi tulis

- Koneksi database: 0. Autentikasi: 0. Query SQL: 0.
- Tidak ada database/tabel/user dibuat, dan tidak ada data atau privilege diubah oleh audit.
- Tidak ada akses baca/tulis ke data directory MySQL pada tahap ini.
- Tidak ada konfigurasi project/MySQL/Laragon, source F/L/G, atau backup ditulis.
- Satu-satunya file baru adalah docs/mysql-metadata-audit-stage-3c-2.md.

Snapshot awal kandidat memuat 805 file, mengecualikan .git dan laporan baru ini. Digest gabungan path dan SHA-256:

ece32ecaf217e99f034cde44934403938f6492df36e2ca264a3c122ab0722ce1.

Verifikasi akhir berhasil: seluruh 805 file kandidat sebelumnya tetap memiliki digest gabungan yang sama. Hanya laporan baru ini ditambahkan. Verifikasi workspace tidak membuktikan data directory diam: proses MySQL yang sudah aktif dapat menulis log/data internal secara mandiri.

**Batas akhir:** berhenti setelah laporan. Tidak menguji login, memperbaiki listener, membuat database, atau meneruskan instalasi.
