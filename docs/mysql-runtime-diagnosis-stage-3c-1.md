# Campnesia UAS: MySQL Runtime Diagnosis

Stage 3C-1, 22 November 2026. Audit read-only.

Workspace: C:/hehe/campnesia/integration-workspace.

Target demo: Android Emulator -> HTTP Laravel laptop http://10.0.2.2:8000/api/v1/. Database nantinya diakses backend dari laptop.

## 1. Ringkasan status Laragon dan MySQL

**Log startup terbaru menyatakan MySQL siap pada port 3306 dan X Plugin pada 33060, tetapi kedua listener tidak terlihat melalui dua metode enumerasi socket OS. Penyebab perbedaan tersebut belum dapat dibuktikan dalam batas audit ini.**

Ini memperjelas hasil Stage 3C-Pre: proses MySQL bukan hanya terdeteksi. Log yang waktunya cocok dengan startup PID 17488 juga mencatat InnoDB selesai dan server ready. Meski demikian, pesan log bukan pengganti snapshot listener saat ini atau pengujian koneksi.

- Status UI Laragon Running/hijau berasal dari konfirmasi pengguna pada instruksi. Audit tidak membuka/mengoperasikan tombol Laragon untuk memvalidasinya.
- Proses Laragon dan dua mysqld masih ada dengan PID sama seperti Stage 3C-Pre.
- Tidak ada bukti error fatal pada rangkaian startup terbaru PID 17488 yang dibaca.
- Ada error InnoDB/data dictionary pada percobaan lama. Error tersebut mendahului startup terbaru yang berhasil menurut log; tidak membuktikan korupsi database atau kegagalan instance saat ini.
- Kesiapan koneksi Laravel dan database logis tetap **belum diverifikasi**. Tidak ada koneksi dicoba.

Tingkat bukti: **fakta** berarti hasil pembacaan OS/file; **indikasi** berarti korelasi waktu/PID/nama; **hipotesis** berarti kemungkinan yang belum diuji.

## 2. Daftar proses terbaru

Get-Process berhasil memperoleh:

| Proses | PID | Waktu mulai UTC | Waktu mulai WIB |
|---|---:|---|---|
| Laragon | 4616 | 2026-11-22 15:38:47.0586881Z | 22 November 2026 22:38:47 |
| mysqld | 28704 | 2026-11-22 15:38:49.0001617Z | 22 November 2026 22:38:49 |
| mysqld | 17488 | 2026-11-22 15:38:49.1150254Z | 22 November 2026 22:38:49 |

Laragon: C:/laragon/laragon.exe.

Kedua mysqld: C:/laragon/bin/mysql/mysql-8.0.30-winx64/bin/mysqld.exe.

Jumlah dan PID MySQL tidak berubah dibanding Stage 3C-Pre. Waktu mulai sangat berdekatan, tetapi belum membuktikan parent/child atau dua instance yang berbeda.

CIM Win32_Process ditolak dengan Access denied. Karena itu parent PID, command line, option file argument, dan transport override tidak berhasil diperoleh. Tidak meminta atau mencoba eskalasi. Command line mentah tidak ditampilkan.

Versi executable 8.0.30 telah diketahui dari metadata Stage 3C-Pre; pesan startup terbaru juga menyebut 8.0.30. Tidak menjalankan executable MySQL dengan --version atau opsi lain.

## 3. Listener dan socket

### 3.1 Metode dan hasil

| Metode | Hasil |
|---|---|
| netstat -ano tanpa filter protokol | Snapshot TCP/UDP, termasuk format alamat IPv4/IPv6, berhasil diperoleh |
| Filter port lokal 3306 dan 33060 | Tidak ditemukan |
| Filter seluruh baris PID 17488 dan 28704 | Empat baris TCP ESTABLISHED milik 17488; tidak ada LISTENING pada kedua PID |
| .NET IPGlobalProperties.GetActiveTcpListeners() | Mengembalikan 8 listener; tidak ada port 3306/33060 |
| Get-NetTCPConnection | Ditolak Access denied; tidak dilakukan eskalasi |

Salah satu snapshot netstat memuat 257 baris TCP dan 44 UDP, termasuk 8 LISTENING, 63 ESTABLISHED, serta status lain. Artinya enumerasi tidak sekadar kosong seluruhnya. Angka ini adalah snapshot sesaat, bukan profil jaringan permanen.

### 3.2 Seluruh baris socket yang terlihat untuk PID MySQL

| Protokol | Alamat lokal | Alamat lawan | Status | PID |
|---|---|---|---|---:|
| TCP | 127.0.0.1:57813 | 127.0.0.1:57814 | ESTABLISHED | 17488 |
| TCP | 127.0.0.1:57814 | 127.0.0.1:57813 | ESTABLISHED | 17488 |
| TCP | 127.0.0.1:57815 | 127.0.0.1:57816 | ESTABLISHED | 17488 |
| TCP | 127.0.0.1:57816 | 127.0.0.1:57815 | ESTABLISHED | 17488 |

Tidak ada baris socket PID 28704 pada snapshot tersebut. Tidak ada listener TCP alternatif atau baris UDP milik kedua PID yang terlihat. Dua pasangan loopback tidak diinterpretasikan sebagai endpoint SQL atau bukti login berhasil.

Enumerasi socket adalah pembacaan tabel jaringan OS; tidak melakukan TCP probe, scan port, koneksi named pipe, atau handshake database. Hasil netstat dan .NET konsisten dalam konteks pemeriksaan ini, tetapi belum membuktikan apakah seluruh visibilitas jaringan host tersedia.

## 4. Lokasi dan temuan error log

### 4.1 Pemilihan file dan batas pembacaan

my.ini tidak menyatakan log-error secara eksplisit. Pencarian metadata dibatasi ke direktori Laragon yang sudah diidentifikasi: data/mysql-8, distribusi bin/mysql/mysql-8.0.30-winx64, dan tmp.

| File | Ukuran saat dibaca | Bagian yang dibaca | Relevansi |
|---|---:|---|---|
| C:/laragon/data/mysql-8/LAPTOP-6V0EO0CS.err | 21.069 byte | Maksimum 150 baris akhir; file berisi 144 baris | Log server historis, berakhir sebelum startup PID sekarang |
| C:/laragon/data/mysql-8/mysqld.log | 208.570 byte | 150 baris akhir | Berisi pesan error/startup MySQL dengan kode MY-*; mencakup PID 17488 saat ini |

mysqld.log diidentifikasi sebagai relevan dari nama/lokasi dan bentuk pesan MySQL pada tail yang diizinkan. Konfigurasi redirect atau log-error efektif yang menghasilkan file ini belum diperoleh dari command line.

Tidak membaca seluruh mysqld.log, arsip log lama, SQL/general query log lain, php_errors.log, atau log pada arsip mysql-8.4.bak. Metadata mysql-8.4.bak diketahui dari audit sebelumnya; tidak dipakai untuk diagnosis proses sekarang.

Log hanya dibuka untuk membaca tanpa penguncian eksklusif. Tidak diubah, disalin sebagai file, dihapus, dipindahkan, atau dirotasi. Laporan menyimpan ringkasan kejadian, bukan salinan tail. Informasi credential/SQL tidak dituliskan dalam laporan.

### 4.2 Timeline yang relevan

Timestamp log bertanda Z adalah UTC; WIB = UTC+7.

| Waktu WIB, 22 November 2026 | Sumber | Fakta log |
|---|---|---|
| 16:00:24–16:00:26 | .err | Proses lama PID 29744 mulai, InnoDB selesai, XA crash recovery selesai, server ready pada 3306 dan X Plugin 33060 |
| 17:39:06 | mysqld.log | Percobaan lama PID 32020 gagal: ibdata1 must be writable, DD Storage Engine gagal, Data Dictionary initialization failed, Aborting, Shutdown complete |
| 17:51:04–17:51:06 | .err | Normal shutdown selesai; ini akhir file .err yang ditemukan |
| 22:38:49.434097 | mysqld.log | MY-010116: proses 17488 mulai menggunakan MySQL 8.0.30 |
| 22:38:49.549301 | mysqld.log | MY-013576: InnoDB initialization started |
| 22:38:50.543101 | mysqld.log | MY-013577: InnoDB initialization ended |
| 22:38:50.999414 | mysqld.log | MY-013602: channel mysql_main dikonfigurasi mendukung TLS |
| 22:38:51.323933 | mysqld.log | MY-011323: X Plugin ready, bind address ::, port 33060 |
| 22:38:51.324059 | mysqld.log | MY-010931: ready for connections, versi 8.0.30, port 3306, socket kosong |

mtime mysqld.log saat pemeriksaan adalah 22 November 2026 22:38:51.324619 WIB, cocok dengan pesan readiness terakhir. Waktu mulai proses 17488 yang diperoleh OS juga cocok dalam detik yang sama. Ini **korelasi kuat log dengan startup PID aktif**, bukan bukti listener masih ada saat snapshot OS diambil.

Log .err yang hanya dilihat terpisah akan memberi gambaran lama. Untuk diagnosis saat ini, mysqld.log lebih relevan berdasarkan kecocokan PID dan waktu tersebut.

### 4.3 Error dan warning: jangan mencampur sesi lama dengan sesi sekarang

- **Kegagalan historis:** MY-012271/MY-012278 menyebut ibdata1 harus writable, diikuti MY-010334, MY-010020, MY-010119 dan shutdown. Percobaan serupa juga ada pada tanggal lebih lama. Log tidak membuktikan penyebabnya berupa ACL, lock proses lain, atribut file, atau korupsi.
- **Startup terbaru:** InnoDB selesai dan server mencatat ready. Tidak ada pesan bind conflict, permission denied, abort, atau shutdown setelah readiness pada bagian akhir log yang dibaca. Ini tidak menjamin tidak ada masalah di channel log lain.
- **Recovery historis:** beberapa sesi lama mencatat XA crash recovery selesai lalu ready. Kata crash recovery tidak sama dengan bukti database rusak.
- **Warning pada startup terbaru:** secure-file-priv tanpa pembatasan lokasi, deprecation default_authentication_plugin, direktori ICU regular expression tidak ditemukan, serta CA self-signed. Setelah warning tersebut log tetap mencatat ready. Warning ini tidak ditetapkan sebagai penyebab listener hilang.

Tidak ditemukan bukti current-session port conflict atau corruption pada tail yang diperiksa. Jangan melakukan repair/recovery atau mengganti ibdata1 berdasarkan error historis ini.

## 5. Konfigurasi statis dibanding bukti runtime

| Parameter | Statis pada my.ini/Laragon | Bukti runtime yang diperoleh | Kesimpulan |
|---|---|---|---|
| Distribusi | laragon.ini [mysql] Version=mysql-8.0.30-winx64 | Executable path dan log startup cocok | Distribusi cocok dengan proses yang terlihat |
| Port SQL | [client]/[mysqld] port=3306 | Log PID 17488 menyebut ready port 3306; socket OS tidak menampilkannya | Nilai startup didukung log, listener saat ini belum terbukti |
| Port X | Tidak dinyatakan eksplisit di INI | Log startup menyebut 33060 dan bind ::; tidak terlihat di enumerasi listener | Bukti pesan startup saja |
| Datadir | C:/laragon/data/mysql-8 | Log yang cocok PID berada di folder itu | Indikasi kuat keterkaitan, bukan verifikasi datadir efektif melalui command line/server |
| socket | /tmp/mysql.sock pada INI | Pesan ready menulis socket kosong | Nilai INI tidak boleh dianggap transport efektif di Windows |
| bind-address SQL | Tidak dinyatakan eksplisit | Tidak diketahui; :: pada log adalah X Plugin | Jangan menerapkan bind X Plugin sebagai bind SQL |
| skip-networking | Tidak ditemukan sebagai setting aktif | Command line tidak diperoleh; log mengiklankan port | Belum diketahui; tidak ada dasar mengubahnya |
| named pipe/shared memory | Tidak dinyatakan aktif pada file | Tidak diakses/dicoba | Ketersediaan transport belum diverifikasi |
| log-error | Tidak dinyatakan eksplisit | File mysqld.log mempunyai startup PID terbaru | Tujuan log aktual terindikasi; mekanisme pemilihannya belum terbukti |
| Laragon [mysql] Use | -1 | Proses Laragon/MySQL ada | Semantik nilai tidak diasumsikan |

my.ini:3–8,20–21 dan laragon.ini:17–19 dibaca secara statis. Tidak ada port alternatif, bind-address, skip-networking, atau konfigurasi transport eksplisit lain ditemukan pada dua file tersebut.

Tidak ada konfigurasi efektif yang diklaim diperoleh dari server. Tidak ada --print-defaults, --help, --verbose, executable database, query variables, atau akses credential.

## 6. Kemungkinan penyebab status Running berbeda dari listener

Berikut hipotesis terurut sebagai arah pemeriksaan, bukan vonis penyebab.

| Hipotesis | Bukti pendukung/indikasi | Kekurangan bukti |
|---|---|---|
| Status Running Laragon menggambarkan keberadaan proses, bukan kesehatan endpoint SQL saat ini | Proses ada, sedangkan listener tidak terlihat | Cara Laragon menentukan warna/status belum diperiksa; UI hanya dikonfirmasi pengguna |
| Konteks/visibilitas enumerasi jaringan tidak memperlihatkan endpoint host secara lengkap | Startup PID aktif mengiklankan kedua port, tetapi daftar socket berbeda; CIM/Get-NetTCPConnection ditolak | netstat dan .NET sama-sama dapat melihat listener lain; tidak ada bukti langsung filtering/isolasi jaringan |
| Listener tidak lagi tersedia setelah pesan ready atau state berubah tanpa tercatat di dua file ini | Snapshot runtime berbeda dari pesan startup | Tidak ada pesan current-session shutdown/bind failure pada tail; waktunya tidak identik dengan startup |
| Proses menggunakan argument/transport/config tambahan yang belum terlihat | Command line dan parent PID tidak berhasil diperoleh | INI tidak menunjukkan override; log terbaru justru mengiklankan port standar |
| Dua PID merupakan proses terkait pengelolaan satu server | Executable sama dan mulai berselisih sekitar 0,115 detik; hanya satu PID muncul sebagai startup server di tail terbaru | Parent/child tidak terbukti; bukan alasan mematikan salah satu PID |
| Error writable file/konflik akses yang pernah terjadi terulang sekarang | Ada error historis pada percobaan lebih awal | Startup sekarang selesai dan ready; tidak ada error writable terbaru untuk PID aktif |

Hipotesis terakhir mempunyai dukungan paling lemah untuk menjelaskan kondisi sekarang. Tidak ada dasar menyimpulkan korupsi, port conflict, atau perlunya recovery. Juga belum ada dasar menyimpulkan MySQL pasti siap diakses hanya karena log menyebut ready.

## 7. Informasi yang belum dapat dipastikan

1. Parent PID dan command line kedua mysqld.
2. File defaults/configuration efektif, redirect log, dan datadir proses.
3. Penyebab tepat tidak terlihatnya 3306/33060 pada enumerasi OS.
4. Apakah hasil socket dari konteks pemeriksaan sama dengan yang terlihat pada sesi desktop pengguna.
5. Apakah listener dapat menerima koneksi; ini sengaja tidak diuji.
6. Named pipe/shared memory aktif atau tidak.
7. Database logis, credential, privilege, schema/migration, isi data dan integritas database.
8. Hubungan PID 28704 dengan PID 17488.
9. Implementasi pemeriksaan status Running Laragon.

## 8. Langkah berikutnya yang paling aman

Usulan untuk persetujuan berikutnya, belum dilakukan:

1. Cocokkan hasil OS dalam sesi desktop biasa pengguna: proses, parent/command line yang dapat dibaca tanpa elevasi, dan listener TCP/IPv6. Redaksi argument sensitif. Tujuannya membedakan keterbatasan observasi dengan kondisi server.
2. Cocokkan waktu/PID dengan log mysqld.log terbaru, bukan hanya file .err historis. Jika log bertambah, gunakan pembacaan tail terbatas.
3. Jangan start server kedua, restart Laragon, mengubah port/bind/firewall, atau mematikan salah satu PID sebelum hubungan proses dan endpoint jelas.
4. Jika metadata runtime sudah konsisten, baru minta persetujuan terpisah untuk pemeriksaan koneksi dan SQL metadata read-only. Tahap ini belum memberikan izin tersebut.
5. Tetap tahan persiapan .env, APP_KEY, database kandidat, migration/seeder/test dan dependency install sampai tahap masing-masing disetujui.

Tidak direkomendasikan repair, pemindahan datadir, penghapusan file lock/data, atau downgrade/upgrade berdasarkan bukti sekarang.

## 9. Pemeriksaan yang dilakukan dan tidak dilakukan

**Dilakukan:** membaca laporan Stage 3C-Pre; Get-Process beserta waktu mulai UTC/WIB; upaya CIM tanpa elevasi; netstat seluruh keluarga socket yang ditampilkan; pembandingan listener .NET; upaya Get-NetTCPConnection tanpa elevasi; pembacaan dua INI nonrahasia; pencarian metadata nama log pada direktori Laragon yang sudah diketahui; tail .err maksimum 150 baris dan mysqld.log maksimum 150 baris; korelasi waktu/PID; hash file kandidat dan konfigurasi.

**Tidak dilakukan:** menjalankan executable database dengan opsi apa pun; TCP/named-pipe probe atau koneksi; login/SQL/PDO/DB facade/Artisan; aplikasi database; start/stop/restart/kill/priority; perubahan service/firewall/port/environment/config; pembacaan/copy isi .ibd/ibdata/redo/undo/binary log/dump/credential; repair/recovery/upgrade; migration/seeder/test/install; operasi Git; perubahan source, backup, atau dokumen sebelumnya.

Audit tidak menjalankan aplikasi Laravel/Flutter atau mengoperasikan UI Laragon. Satu-satunya file keluaran adalah laporan ini.

## 10. Integritas workspace

Sebelum audit terdapat 804 file kandidat yang dihitung dengan SHA-256. Penghitungan mengecualikan .git dan laporan baru ini. Digest gabungan path/hash awal:

e5745a1c4a792fc1a14a1d137dfc06015e8000dc7db487c6559e8543c9c3b4fa.

Hash awal konfigurasi:

- my.ini: 5f002da071bd91e48a520659f1cc1359db8f26d36fa4c79eed62c75685f7c634.
- laragon.ini: dda3002c432dd48351b00ce415c8517e1053b6bf7949b36012a4e07752df19c0.

Source F/L/G dan backup tidak ditulis. Tidak ada file dibuat di datadir. Log hanya dibaca. Hash project tidak dipakai untuk mengklaim database/log internal tidak berubah: proses MySQL yang sudah aktif dapat menulis sendiri.

Verifikasi akhir berhasil: seluruh 804 file kandidat sebelumnya tetap mempunyai digest gabungan yang sama dengan awal. Hash my.ini dan laragon.ini juga tetap sama. Hanya laporan baru ini ditambahkan; tidak ada file project sebelumnya yang diubah.

**Batas akhir:** berhenti pada diagnosis read-only. Tidak memperbaiki listener, mengganti port, menguji login, membuat database, atau melanjutkan instalasi.
