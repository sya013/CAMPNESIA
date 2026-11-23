# Product Requirements Document (PRD) CAMPNESIA

## 1. Informasi Produk

| Aspek                       | Keterangan                                                                                                        |
| --------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| Nama aplikasi               | CAMPNESIA                                                                                                         |
| Jenis aplikasi              | Aplikasi penyewaan perlengkapan camping dan kegiatan alam                                                         |
| Platform                    | Aplikasi seluler Flutter (Android/iOS); Chrome hanya untuk pratinjau selama pengembangan                         |
| Pengguna utama              | User sebagai penyewa dan admin sebagai pengelola toko                                                             |
| Teknologi yang direncanakan | Flutter dan Dart untuk aplikasi, Laravel untuk backend, MySQL untuk basis data, serta REST API sebagai penghubung |
| Lokasi operasional          | Satu lokasi pengambilan peralatan                                                                                 |

## 2. Latar Belakang

Perlengkapan untuk kegiatan camping, hiking, trekking, mendaki gunung, dan aktivitas alam lainnya dapat memerlukan biaya yang cukup besar. Sebagian orang hanya membutuhkan perlengkapan tersebut sesekali sehingga membeli seluruh peralatan belum tentu menjadi pilihan yang praktis. CAMPNESIA dirancang untuk membantu calon penyewa melihat informasi peralatan dan mengajukan penyewaan melalui aplikasi. Admin dapat mengelola data peralatan dan memproses transaksi dengan lebih teratur.

## 3. Tujuan Produk

CAMPNESIA bertujuan untuk:

1. Menyediakan katalog peralatan dengan informasi harga, kondisi, dan ketersediaan.
2. Memudahkan user mencari peralatan dan mengajukan penyewaan berdasarkan tanggal.
3. Membantu admin memeriksa pemesanan, pembayaran, pengambilan, dan pengembalian.
4. Mencatat denda keterlambatan, kerusakan, atau kehilangan.
5. Menyediakan riwayat penyewaan bagi user dan ringkasan operasional bagi admin.

## 4. Peran Pengguna

### 4.1 User (Penyewa)

User dapat membuat akun, mencari peralatan, mengajukan pemesanan, membayar uang muka, melihat status penyewaan, dan memberikan ulasan setelah transaksi selesai. User hanya dapat melihat data dan transaksi miliknya sendiri.

### 4.2 Admin

Admin mengelola kategori, peralatan, dan persediaan. Admin juga memeriksa pemesanan dan pembayaran, mencatat pengambilan serta pengembalian, memeriksa kondisi peralatan, dan mengonfirmasi denda. Admin dapat melihat informasi akun user yang diperlukan untuk memproses transaksi, tetapi tidak mengubah atau menonaktifkan akun user.

## 5. Ruang Lingkup Fitur

### 5.1 Fitur User

- Mendaftar, masuk, dan keluar dari aplikasi.
- Melihat dan memperbarui profil.
- Melihat katalog, kategori, harga, kondisi, dan ketersediaan peralatan.
- Mencari dan menyaring peralatan.
- Melihat detail peralatan.
- Memilih peralatan dan jumlah yang akan disewa.
- Mengajukan pemesanan dengan menentukan tanggal pengambilan dan pengembalian.
- Melihat tagihan dan instruksi pembayaran.
- Mengirim bukti pembayaran uang muka.
- Melihat status dan riwayat pemesanan.
- Melihat jadwal pengambilan dan pengembalian.
- Melihat denda yang telah dicatat dan dikonfirmasi admin.
- Menerima notifikasi dalam aplikasi mengenai perubahan penting pada transaksi.
- Memberikan ulasan dan penilaian setelah penyewaan selesai.

### 5.2 Fitur Admin

- Masuk dan keluar dari aplikasi yang sama dengan user; menu ditampilkan sesuai peran akun.
- Melihat informasi akun user yang diperlukan untuk memeriksa dan memproses transaksi.
- Menambah, melihat, mengubah, dan menghapus kategori.
- Menambah, melihat, mengubah, dan menghapus data peralatan.
- Mengelola harga, kondisi, deskripsi, foto, dan jumlah persediaan.
- Memeriksa ketersediaan dan menyetujui atau menolak pemesanan.
- Memverifikasi bukti pembayaran secara manual.
- Mencatat pelunasan saat pengambilan peralatan.
- Mencatat pemeriksaan identitas user.
- Mencatat waktu pengambilan dan pengembalian.
- Memeriksa kondisi peralatan setelah dikembalikan.
- Menghitung, mencatat, dan mengonfirmasi denda.
- Melihat dan memantau ulasan user.
- Melihat ringkasan peralatan, pemesanan, pembayaran, dan pengembalian.
- Menerima notifikasi dalam aplikasi mengenai pemesanan dan tindakan yang memerlukan pemeriksaan.

## 6. Alur Utama Penyewaan

1. User masuk ke aplikasi dan memilih peralatan dari katalog.
2. User menentukan jumlah peralatan, tanggal pengambilan, dan tanggal pengembalian.
3. Sistem menampilkan ringkasan pesanan dan biaya sewa.
4. User mengirim permintaan pemesanan.
5. Admin memeriksa rincian pesanan dan ketersediaan peralatan.
6. Admin menyetujui atau menolak pesanan.
7. Jika pesanan disetujui, user membayar uang muka minimal 50% dari biaya sewa dan mengirim bukti pembayaran.
8. Admin memeriksa bukti pembayaran secara manual dan mencatat hasil verifikasi.
9. Saat pengambilan, user menunjukkan identitas asli dan membayar sisa biaya sewa.
10. Admin mencatat pemeriksaan identitas, pelunasan, dan waktu pengambilan.
11. User mengembalikan seluruh peralatan dalam satu waktu.
12. Admin mencatat waktu pengembalian dan memeriksa kondisi peralatan.
13. Jika terdapat keterlambatan, kerusakan, atau kehilangan, admin mencatat serta mengonfirmasi dendanya kepada user.
14. Setelah transaksi selesai, user dapat memberikan ulasan dan penilaian.

## 7. Ketentuan Operasional

### 7.1 Tarif Sewa

Admin menetapkan tarif sewa harian untuk setiap peralatan berdasarkan kebijakan toko, lalu memasukkannya ke dalam katalog. Saat pemesanan dibuat, sistem menyimpan salinan tarif tersebut pada rincian pesanan. Dengan demikian, perubahan tarif di kemudian hari tidak mengubah tagihan transaksi yang sudah dibuat.

### 7.2 Perhitungan Masa Sewa

Masa sewa dihitung berdasarkan hari kalender, bukan berdasarkan setiap 24 jam sejak waktu pengambilan:

- Pengambilan pada pukul 06.00 hingga sebelum pukul 24.00 WIB tidak dihitung sebagai hari sewa pada tanggal pengambilan. Perhitungan dimulai pukul 00.00 WIB pada hari berikutnya.
- Pengambilan pada pukul 00.00 hingga sebelum pukul 06.00 WIB sudah dihitung sebagai satu hari sewa pada tanggal pengambilan.
- Peralatan harus dikembalikan paling lambat pukul 00.00 WIB pada hari setelah tanggal pengembalian yang disepakati.

**Contoh:** Jika peralatan diambil pada Senin pukul 08.00 dan tanggal pengembalian yang disepakati adalah Selasa, batas pengembaliannya adalah Rabu pukul 00.00 WIB. Masa sewa dihitung satu hari, yaitu Selasa.

### 7.3 Pembayaran dan Pembatalan

- Uang muka minimal sebesar 50% dari total biaya sewa.
- Setelah pesanan disetujui, user wajib membayar uang muka paling lambat 24 jam setelah persetujuan atau sebelum waktu pengambilan jika waktu menuju pengambilan kurang dari 24 jam.
- User membayar melalui perbankan digital atau dompet elektronik dan mengirim bukti pembayaran melalui aplikasi.
- Admin memeriksa bukti pembayaran secara manual. Pembayaran harus diverifikasi sebelum peralatan diserahkan.
- Sisa biaya sewa dibayarkan saat pengambilan peralatan.
- Uang muka yang telah dibayar tidak dikembalikan jika user membatalkan pesanan.
- Jika admin membatalkan pesanan, seluruh pembayaran yang telah diterima dikembalikan kepada user.
- Payment gateway belum termasuk dalam rancangan awal.

### 7.4 Penahanan dan Pelepasan Persediaan

- Persediaan ditahan setelah admin menyetujui pesanan.
- Jika uang muka tidak dibayar sebelum batas waktu, pesanan dibatalkan dan persediaan dilepas agar dapat dipesan kembali.
- Jika admin membatalkan pesanan, persediaan dilepas dan seluruh pembayaran yang telah diterima dikembalikan kepada user.
- Jika user membatalkan pesanan setelah membayar uang muka, uang muka tidak dikembalikan dan persediaan dilepas.

### 7.5 Identitas Jaminan

User wajib menunjukkan identitas asli yang masih berlaku sebagai jaminan, yaitu KTP, SIM, STNK, atau KIA. Aplikasi mencatat jenis identitas, status dan waktu pemeriksaan, serta admin yang melakukan pemeriksaan. Foto identitas tidak disimpan dalam basis data. Admin mengembalikan identitas setelah seluruh peralatan diterima dan diperiksa.

### 7.6 Pengembalian dan Denda

Seluruh peralatan dalam satu pesanan wajib dikembalikan bersama-sama. Admin memeriksa waktu dan kondisi peralatan, mencatat hasil pemeriksaan, serta mengonfirmasi denda sebelum transaksi ditutup.

Ketentuan denda keterlambatan:

- Keterlambatan hingga 6 jam: tidak dikenakan denda.
- Lebih dari 6 jam hingga 12 jam: denda sebesar setengah hari biaya sewa.
- Lebih dari 12 jam hingga 24 jam: denda sebesar satu hari biaya sewa.
- Untuk keterlambatan lebih dari 24 jam, satu hari denda dikenakan untuk setiap periode keterlambatan 24 jam yang telah selesai. Sisa waktu yang belum mencapai satu periode penuh 24 jam tidak dibulatkan ke atas.

**Contoh:** Keterlambatan 30 jam dikenai denda satu hari; 48 jam dikenai denda dua hari; dan 50 jam juga dikenai denda dua hari.

Denda kerusakan ditetapkan admin berdasarkan jenis serta tingkat kerusakan. Untuk sobekan, denda adalah Rp5.000 per sobekan tanpa memperhitungkan panjangnya. Tarif kerusakan lain ditentukan berdasarkan hasil pemeriksaan dan kebijakan toko. Jika alat hilang atau tidak dapat digunakan kembali, admin menetapkan biaya penggantian berdasarkan nilai alat. Admin mencatat alasan dan jumlah denda serta mengonfirmasikannya kepada user.

## 8. Status Pemesanan

Status yang direncanakan meliputi:

- Menunggu pemeriksaan admin.
- Disetujui.
- Ditolak.
- Menunggu pembayaran uang muka.
- Pembayaran uang muka menunggu verifikasi.
- Pembayaran uang muka terverifikasi.
- Siap diambil.
- Sedang disewa.
- Menunggu pengembalian atau pemeriksaan.
- Menunggu pembayaran denda, jika ada.
- Selesai.
- Dibatalkan.

Perubahan status dicatat ketika user atau admin melakukan tindakan yang sesuai. User dapat melihat status transaksi miliknya sendiri, sedangkan admin dapat melihat dan memperbarui status seluruh pemesanan sesuai kewenangannya.

## 9. Kebutuhan Data Utama

Sistem memerlukan data untuk mengelola:

- Akun dan peran pengguna.
- Kategori dan peralatan.
- Harga serta persediaan peralatan.
- Pemesanan dan rincian peralatan yang dipesan.
- Pembayaran uang muka, pelunasan, pengembalian dana, dan denda.
- Pemeriksaan identitas.
- Pengambilan dan pengembalian.
- Kondisi peralatan dan rincian denda.
- Ulasan dan penilaian.
- Notifikasi dalam aplikasi.

## 10. Teknologi dan Arsitektur yang Direncanakan

CAMPNESIA direncanakan menggunakan arsitektur klien-server:

**Flutter (aplikasi seluler) → REST API Laravel (backend) → MySQL (basis data)**

Flutter mengirim permintaan ke backend melalui REST API. Laravel memeriksa hak akses dan aturan bisnis, kemudian membaca atau menyimpan data pada MySQL. Aplikasi Flutter tidak mengakses MySQL secara langsung. Pada tahap pengembangan, backend dan basis data dapat dijalankan secara lokal. Untuk penggunaan melalui internet, backend dan basis data perlu ditempatkan pada server daring.

## 11. Kebutuhan Nonfungsional

- Hak akses dibatasi berdasarkan peran user dan admin.
- User hanya dapat mengakses profil dan transaksi miliknya sendiri.
- Admin menggunakan aplikasi yang sama dengan user, tetapi menu dan fungsi yang tersedia mengikuti peran akunnya.
- Data transaksi dan harga saat pemesanan disimpan sebagai riwayat.
- Sistem memeriksa ketersediaan sebelum admin menyetujui pesanan.
- Bukti pembayaran dapat diperiksa oleh admin.
- Foto identitas tidak disimpan dalam basis data.
- Aplikasi menggunakan bahasa Indonesia dan menyediakan informasi yang mudah dipahami.
- Notifikasi dalam aplikasi menyampaikan perubahan penting pada pemesanan dan pembayaran.

## 12. Notifikasi

Notifikasi dalam aplikasi termasuk ruang lingkup tahap awal. Notifikasi diberikan untuk informasi penting, antara lain:

- Pesanan disetujui atau ditolak.
- Uang muka menunggu verifikasi, telah diverifikasi, atau perlu diperbaiki.
- Jadwal pengambilan dan pengembalian.
- Informasi denda setelah pemeriksaan admin.
- Pesanan dibatalkan atau pembayaran dikembalikan.

Notifikasi push di luar aplikasi dapat dipertimbangkan sebagai pengembangan berikutnya.

## 13. Kriteria Keberhasilan

Rancangan CAMPNESIA dianggap memenuhi tujuan awal apabila:

- User dapat mencari peralatan dan mengajukan pemesanan dengan tanggal sewa.
- Admin dapat memeriksa ketersediaan serta menyetujui atau menolak pesanan.
- User dapat mengirim bukti uang muka dan admin dapat memverifikasinya secara manual.
- Sistem menahan serta melepas persediaan sesuai status pesanan dan pembayaran.
- Admin dapat mencatat pelunasan, pemeriksaan identitas, pengambilan, dan pengembalian.
- Admin dapat mencatat kondisi peralatan dan denda sebelum menutup transaksi.
- User dapat melihat status serta riwayat transaksinya sendiri.
- Notifikasi dalam aplikasi menyampaikan perubahan penting kepada pihak terkait.
- Hak akses user dan admin berjalan sesuai perannya.

## 14. Catatan untuk Tahap Implementasi

Tarif harian setiap peralatan dan tarif untuk jenis kerusakan selain sobekan ditetapkan oleh admin toko berdasarkan data dan kebijakan operasional. Nilai tersebut menjadi data yang dapat dikelola melalui fitur admin, bukan nilai tetap yang ditentukan dalam dokumen ini. Aturan masa sewa, pembayaran, penahanan persediaan, pembatalan, dan denda pada dokumen ini menjadi dasar rancangan awal serta perlu diterapkan secara konsisten pada aplikasi dan antarmuka admin.
