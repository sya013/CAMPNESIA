# Product Requirements Document (PRD) — CAMPNESIA

> **Produk:** CAMPNESIA — Aplikasi Penyewaan Alat Camping & Kegiatan Alam  
> **Versi dokumen:** 1.0  
> **Tanggal:** 29 Oktober 2026  
> **Status:** Draft untuk validasi pemilik toko dan tim pengembang  
> **Platform MVP:** Web responsif  
> **Peran:** Penyewa (User) dan Pengelola Toko (Admin)  
> **Bahasa / mata uang:** Bahasa Indonesia / Rupiah (IDR)  
> **Zona waktu operasional awal:** Asia/Jakarta (WIB); dapat dikonfigurasi

## 1. Ringkasan Produk

CAMPNESIA adalah aplikasi web yang membantu penyewa mencari, memesan, dan memantau penyewaan alat camping, sekaligus membantu pengelola toko mengatur stok, memverifikasi pembayaran secara manual, melaksanakan serah-terima alat, memeriksa pengembalian, dan memonitor operasional. Proses pembayaran **tidak menggunakan payment gateway** pada MVP: penyewa membayar melalui instruksi yang ditampilkan, mengunggah bukti pembayaran, lalu Admin melakukan verifikasi.

### 1.1 Masalah yang diselesaikan

- Informasi harga dan ketersediaan alat sering tersebar sehingga pelanggan harus bertanya secara manual.
- Pemesanan berbasis chat rentan salah catat tanggal, jumlah, stok, dan nominal DP.
- Riwayat pembayaran, cek identitas, serah-terima, pemeriksaan kondisi, serta denda sulit ditelusuri.
- Pengelola membutuhkan ringkasan pesanan, stok, dan pemasukan tanpa merekap secara terpisah.

### 1.2 Tujuan produk

1. Memungkinkan penyewa mengetahui alat yang tersedia pada rentang tanggal yang dipilih.
2. Mengelola siklus sewa dari pengajuan hingga selesai dalam satu sistem.
3. Memastikan pembayaran DP minimal **50% dari total biaya sewa** diverifikasi sebelum alat diserahkan.
4. Memastikan pelunasan, pemeriksaan identitas, pengambilan, pengembalian, serta denda terdokumentasi.
5. Menyediakan ringkasan operasional untuk keputusan harian Admin.

### 1.3 Indikator keberhasilan (target awal, bukan data aktual)

| Metrik | Definisi | Target evaluasi awal |
|---|---|---|
| Keberhasilan pengajuan | Persentase pengajuan valid yang berhasil tersimpan | ≥ 95% |
| Akurasi stok | Tidak ada pesanan terkonfirmasi yang melebihi stok pada tanggal yang sama | 100% |
| Kelengkapan transaksi | Sewa berstatus selesai memiliki catatan DP, pelunasan, pengambilan, dan pengembalian | 100% |
| Kecepatan verifikasi DP | Durasi dari bukti diunggah sampai keputusan Admin | Dipantau; target operasional ≤ 1 hari kerja |
| Pencatatan kondisi | Pengembalian yang memiliki hasil pemeriksaan kondisi | 100% |

## 2. Ruang Lingkup dan Asumsi

### 2.1 Termasuk dalam MVP (P0)

- Registrasi, login, dan otorisasi berdasarkan dua peran.
- Katalog, pencarian, kategori, detail peralatan, harga, dan ketersediaan berdasarkan tanggal.
- Pengajuan sewa multi-item, peninjauan Admin, serta penghitungan total dan DP minimal 50%.
- Unggah bukti bayar DP, verifikasi manual, dan riwayat status.
- Pengelolaan kategori, alat, stok, pesanan, pembayaran, identitas, pengambilan, pengembalian, kondisi, dan denda.
- Riwayat transaksi, ulasan setelah sewa selesai, serta dashboard operasional dasar.

### 2.2 Di luar lingkup MVP

Payment gateway dan pembayaran otomatis, pengiriman/kurir, multi-cabang, aplikasi mobile native, fitur chat real-time, voucher/promosi, integrasi WhatsApp otomatis, pelacakan GPS, tanda tangan digital, dan sistem akuntansi penuh. Fitur ini dapat dipertimbangkan setelah validasi MVP.

### 2.3 Asumsi yang wajib dikonfirmasi

| Kode | Asumsi kerja untuk MVP | Implikasi |
|---|---|---|
| A-01 | Hanya satu toko/lokasi pengambilan | Tidak perlu manajemen cabang |
| A-02 | Biaya sewa dihitung per alat per hari | Tarif harian dikalikan kuantitas dan durasi |
| A-03 | Durasi = selisih tanggal kembali dan tanggal mulai; minimal 1 hari | Sewa 10–12 November = 2 hari; tanggal sama = 1 hari |
| A-04 | Setelah disetujui Admin, stok ditahan selama batas bayar DP 24 jam | Batas dapat diubah melalui konfigurasi |
| A-05 | Pengajuan yang belum disetujui belum menahan stok | Admin wajib cek ulang stok saat menyetujui |
| A-06 | Pengambilan dan pengembalian dilakukan langsung di toko | Tidak ada modul logistik |
| A-07 | Denda keterlambatan/kerusakan diinput Admin dengan alasan dan nominal | Sistem tidak menghitung otomatis pada MVP |
| A-08 | Verifikasi identitas cukup mencatat jenis identitas dan status telah diperiksa | Tidak perlu menyimpan foto/nomor identitas lengkap |
| A-09 | Semua nominal disimpan dalam bilangan bulat rupiah | Menghindari selisih akibat floating point |
| A-10 | Pembatalan dan pengembalian dana diatur melalui kebijakan toko | Tidak ada refund otomatis pada MVP |

## 3. Pengguna, Peran, dan Hak Akses

### 3.1 Penyewa (User)

Orang yang mencari peralatan, mengajukan sewa, membayar DP, memantau status, mengambil/mengembalikan barang di toko, dan memberi ulasan atas transaksi selesai.

### 3.2 Pengelola Toko (Admin)

Petugas yang mengelola inventaris, menyetujui pengajuan, memverifikasi bukti transfer, mencatat pembayaran pelunasan, memeriksa identitas, menyerahkan dan menerima peralatan, menentukan denda, dan melihat laporan operasional.

| Aksi | User | Admin |
|---|:---:|:---:|
| Lihat katalog dan detail alat | ✓ | ✓ |
| Ajukan dan pantau sewa milik sendiri | ✓ | — |
| Unggah bukti DP pesanan milik sendiri | ✓ | — |
| Beri ulasan setelah transaksi selesai | ✓ | — |
| Kelola kategori, alat, dan stok | — | ✓ |
| Setujui/tolak pesanan | — | ✓ |
| Verifikasi pembayaran | — | ✓ |
| Catat cek identitas, pelunasan, ambil/kembali, kondisi, denda | — | ✓ |
| Lihat semua transaksi dan dashboard toko | — | ✓ |

**Aturan akses:** seluruh pemeriksaan peran dan kepemilikan data dilakukan di backend/API, bukan hanya menyembunyikan tombol pada frontend.

## 4. Alur Bisnis Utama

1. **Cari alat:** User memilih kategori/mengetik kata kunci, membuka detail, serta mengisi tanggal sewa dan kembali untuk memeriksa ketersediaan.
2. **Ajukan pesanan:** User memilih alat dan jumlah, melihat ringkasan harga, lalu mengirim pengajuan dengan status `DIAJUKAN`.
3. **Peninjauan Admin:** Admin menyetujui setelah memastikan stok cukup (status `MENUNGGU_DP`) atau menolak dengan alasan (`DITOLAK`). Persetujuan menahan stok sesuai tanggal.
4. **Bayar DP:** User mentransfer minimal 50% dari total, memasukkan nominal pembayaran, dan mengunggah bukti. Status menjadi `VERIFIKASI_DP`.
5. **Verifikasi DP:** Admin menyetujui nominal dan bukti yang cocok sehingga status menjadi `TERKONFIRMASI`, atau menolak bukti dengan alasan dan meminta unggah ulang (`PERBAIKAN_DP`).
6. **Pengambilan:** Pada tanggal pengambilan, Admin memeriksa identitas, mencatat pelunasan sisa biaya sewa, lalu mencatat penyerahan alat. Status menjadi `SEDANG_DISEWA` **hanya jika identitas valid dan biaya sewa lunas**.
7. **Pengembalian:** Admin mencatat waktu/jumlah barang kembali, memeriksa kondisi, dan mengisi denda jika ada. Status `MENUNGGU_PEMERIKSAAN` selama proses pemeriksaan.
8. **Penyelesaian:** Admin menandai denda (jika ada) telah dibayar atau diselesaikan sesuai kebijakan dan menyelesaikan transaksi (`SELESAI`). Stok yang layak kembali tersedia.
9. **Ulasan:** User dapat memberi rating dan komentar untuk barang yang tercakup pada pesanan yang sudah selesai.

### 4.1 Diagram alur ringkas

```mermaid
flowchart TD
  A[User mengajukan sewa] --> B{Admin menyetujui?}
  B -- Tidak --> C[Ditolak dengan alasan]
  B -- Ya, stok cukup --> D[Stok ditahan, menunggu DP]
  D --> E{Bukti DP dikirim tepat waktu?}
  E -- Tidak --> F[Kedaluwarsa, stok dilepas]
  E -- Ya --> G{Admin verifikasi DP?}
  G -- Ditolak --> H[Perbaikan bukti]
  H --> G
  G -- Diterima --> I[Terkonfirmasi]
  I --> J{Identitas valid dan sewa lunas?}
  J -- Tidak --> J
  J -- Ya --> K[Alat diambil / sedang disewa]
  K --> L[Alat dikembalikan dan diperiksa]
  L --> M{Ada denda?}
  M -- Ya --> N[Catat dan selesaikan denda]
  M -- Tidak --> O[Transaksi selesai]
  N --> O
  O --> P[User memberi ulasan]
```

## 5. Kebutuhan Fungsional — Penyewa (User)

Semua P0 wajib tersedia sebelum MVP dirilis. P1 adalah peningkatan setelah fungsi inti stabil.

| ID | Fitur | Kebutuhan rinci | Prioritas | Kriteria penerimaan |
|---|---|---|---|---|
| USR-01 | Akun dan login | Registrasi nama, email/nomor kontak, kata sandi; login dan logout | P0 | Pengguna dapat login; akun tidak bisa membuka API Admin |
| USR-02 | Katalog alat | Menampilkan foto, nama, kategori, harga per hari, status aktif | P0 | Hanya alat aktif yang tampil; data berasal dari API |
| USR-03 | Pencarian/filter | Cari berdasarkan nama; filter kategori; urut harga | P0 | Daftar berubah sesuai filter dan menyediakan pesan jika kosong |
| USR-04 | Detail alat | Foto, deskripsi, spesifikasi ringkas, tarif, stok tersedia dan ulasan | P0 | Harga dan informasi alat konsisten dengan database |
| USR-05 | Cek ketersediaan | Input tanggal mulai/kembali serta jumlah unit | P0 | Tidak bisa melanjutkan jika stok tidak cukup atau tanggal salah |
| USR-06 | Keranjang/pengajuan sewa | Memilih satu atau lebih alat; simpan kuantitas dan tanggal; lihat ringkasan | P0 | Total dan minimal DP dihitung server; nomor pesanan dibuat |
| USR-07 | Pembayaran DP | Tampilkan rekening/instruksi; isi nominal; unggah bukti (JPG/PNG/PDF) | P0 | Nominal minimal 50%; berkas valid; status menunggu verifikasi |
| USR-08 | Status pesanan | Halaman detail berisi status, pembayaran, tenggat, alasan penolakan, timeline | P0 | Hanya pesanan pemilik akun yang terlihat |
| USR-09 | Riwayat sewa | Daftar pesanan aktif dan lampau, dapat dibuka per nomor | P0 | Menampilkan pesanan sesuai status dan tanggal terbaru |
| USR-10 | Ulasan | Rating 1–5 dan komentar setelah sewa berstatus selesai | P0 | Satu ulasan per item per pesanan; tidak bisa menilai transaksi lain |
| USR-11 | Pemberitahuan dalam aplikasi | Perubahan status ditampilkan pada detail/riwayat | P0 | Informasi terbaru tampil setelah refresh; notifikasi push tidak diwajibkan |
| USR-12 | Pembatalan mandiri | Permintaan batal sesuai kebijakan sebelum pengambilan | P1 | Pembatalan tercatat, kebijakan DP/refund ditampilkan |

### 5.1 Validasi antarmuka User

- Tanggal mulai tidak boleh sebelum tanggal hari ini; tanggal kembali tidak boleh sebelum tanggal mulai.
- Kuantitas minimal 1 dan tidak boleh melebihi stok tersedia pada rentang tanggal terpilih.
- Form konfirmasi menampilkan tarif saat pemesanan, durasi, subtotal, total, minimal DP, dan sisa yang harus dilunasi.
- Setelah pembayaran diserahkan untuk verifikasi, User tidak dapat mengubah detail pesanan; penolakan bukti memungkinkan unggah ulang.
- Informasi rekening ditampilkan dari konfigurasi Admin, bukan ditulis langsung di frontend.

## 6. Kebutuhan Fungsional — Pengelola Toko (Admin)

| ID | Fitur | Kebutuhan rinci | Prioritas | Kriteria penerimaan |
|---|---|---|---|---|
| ADM-01 | Kategori | Tambah, ubah, nonaktifkan kategori | P0 | Kategori nonaktif tidak tampil di katalog; riwayat sewa tetap utuh |
| ADM-02 | Data alat | CRUD alat: nama, foto, deskripsi, kategori, harga/hari, stok total, status | P0 | Nilai harga tidak negatif; alat yang pernah disewa tidak dihapus permanen |
| ADM-03 | Stok | Tambah/koreksi stok; tandai jumlah rusak/perawatan; lihat stok tersedia per tanggal | P0 | Tidak dapat mengurangi stok layak di bawah kuantitas yang sudah dialokasikan |
| ADM-04 | Persetujuan pesanan | Lihat pengajuan; setujui jika stok cukup atau tolak dengan alasan | P0 | Persetujuan mengunci alokasi stok; perubahan status tercatat |
| ADM-05 | Verifikasi DP | Lihat bukti dan nominal; terima/tolak dengan alasan | P0 | Bukti terverifikasi harus bernilai ≥ 50% total sewa; hasil tercatat |
| ADM-06 | Pelunasan | Catat tanggal, metode, nominal pembayaran sisa saat pengambilan | P0 | Barang tidak dapat diserahkan jika sisa biaya sewa belum lunas |
| ADM-07 | Cek identitas | Tandai identitas telah diperiksa, jenis identitas, petugas, waktu dan hasil | P0 | Serah-terima ditolak bila status identitas belum valid |
| ADM-08 | Pengambilan alat | Catat tanggal/jam, item, jumlah yang diserahkan dan petugas | P0 | Status menjadi sedang disewa; jumlah cocok dengan pesanan |
| ADM-09 | Pengembalian alat | Catat tanggal/jam aktual, item dan jumlah kembali, petugas | P0 | Kembali sebagian/kurang ditandai; belum bisa selesai tanpa penyelesaian selisih |
| ADM-10 | Pemeriksaan kondisi | Catat jumlah baik/rusak/hilang, catatan, dan foto opsional | P0 | Kondisi setiap item tercatat; jumlah tidak melebihi jumlah dipinjam |
| ADM-11 | Denda | Catat jenis, alasan, nominal, dan status penyelesaian denda | P0 | Denda dapat ditelusuri dan terlihat pada detail sewa |
| ADM-12 | Dashboard | Total pengajuan, menunggu DP/verifikasi, sewa berjalan, terlambat, pengembalian, pemasukan tercatat | P0 | Angka dihitung dari data transaksi; filter rentang tanggal |
| ADM-13 | Riwayat & audit | Lihat seluruh pesanan, pembayaran, identitas, serah-terima, dan log perubahan | P0 | Ada pencatat petugas dan waktu untuk aksi penting |
| ADM-14 | Pengaturan toko | Rekening, instruksi bayar, batas waktu DP, alamat/jam operasional | P1 | Perubahan berlaku untuk transaksi baru; aturan historis tidak tertimpa |
| ADM-15 | Ekspor ringkasan | Unduh CSV laporan operasional | P1 | Kolom dan periode sesuai filter |

### 6.1 Aturan operasional Admin

- Tombol **Setujui** wajib memeriksa ulang alokasi stok dalam satu transaksi database agar dua Admin tidak menyebabkan *overbooking*.
- Penolakan pesanan dan bukti pembayaran wajib menyertakan alasan yang dapat dibaca User.
- Admin tidak boleh menandai transaksi `SELESAI` jika kuantitas barang belum direkonsiliasi, inspeksi belum disimpan, atau denda belum diselesaikan.
- Penyesuaian stok dan pembayaran harus memiliki log (`admin_id`, waktu, nilai sebelum/sesudah, alasan).
- Untuk barang rusak/hilang, stok layak disesuaikan agar tidak langsung disewakan kembali.

## 7. Aturan Bisnis dan Perhitungan

### 7.1 Harga, durasi, dan DP

```text
durasi_hari = max(1, tanggal_kembali - tanggal_mulai dalam hari kalender)
subtotal_item = harga_per_hari_saat_pesan × jumlah × durasi_hari
total_sewa = Σ subtotal_item
minimum_DP = ceil(total_sewa × 0,50)
sisa_pelunasan = max(0, total_sewa - total_pembayaran_sewa_terverifikasi)
total_tagihan_akhir = total_sewa + total_denda
```

**Contoh:** 2 matras × Rp20.000/hari × 3 hari = Rp120.000. DP minimal Rp60.000; jika DP tepat Rp60.000, pelunasan saat ambil Rp60.000. Denda (jika ada) dicatat terpisah saat kembali.

- Harga pesanan di-*snapshot* saat pengajuan, sehingga perubahan harga katalog tidak mengubah pesanan yang telah dibuat.
- Bukti transfer bukan bukti uang sudah diterima: hanya Admin dapat memberi status pembayaran `TERVERIFIKASI`.
- Jika User mengunggah nominal kurang dari DP minimal, API menolak pengajuan bukti.
- Jika transfer lebih dari minimum DP hingga 100% biaya sewa, kelebihannya mengurangi saldo pelunasan. Pembayaran melebihi total ditandai untuk peninjauan Admin, bukan otomatis dikreditkan.
- Pembayaran denda memiliki pencatatan tersendiri dan tidak mengubah total biaya sewa awal.

### 7.2 Ketersediaan stok

Stok tersedia untuk setiap alat dan rentang tanggal dihitung dari **sisa stok layak terkecil pada setiap hari dalam rentang yang dipilih**, bukan sekadar mengurangi semua pesanan yang pernah bertumpang tindih. Untuk setiap hari, `stok_harian = stok_layak_sewa − jumlah unit yang dialokasikan pada hari itu`; nilai ketersediaan rentang adalah `min(stok_harian)`. Alokasi aktif meliputi pesanan yang disetujui menunggu DP (belum kedaluwarsa), menunggu/verifikasi bukti, terkonfirmasi, dan sedang disewa. Pengajuan `DIAJUKAN` yang belum disetujui tidak mengurangi stok.

- Rentang diperiksa sebagai `[tanggal_mulai, tanggal_kembali)`, kecuali sewa satu hari pada tanggal yang sama diperlakukan menempati satu hari penuh.
- Pada persetujuan, server memeriksa ketersediaan setiap item dalam satu transaksi dan mengalokasikan seluruh item **secara atomik**. Jika satu item kurang, keseluruhan persetujuan gagal dengan penjelasan.
- Alokasi dilepaskan untuk pesanan ditolak, dibatalkan sebelum pengambilan, atau kedaluwarsa tanpa bukti DP.
- Jika barang terlambat kembali, alat tetap tidak tersedia secara aktual. Admin melihat peringatan potensi bentrok dengan pesanan berikutnya dan menangani penyesuaian manual pada MVP.
- Barang dalam status perawatan/rusak tidak dihitung sebagai stok layak sewa.

### 7.3 Tenggat dan pembatalan

- Tenggat unggah DP awal: **24 jam setelah persetujuan Admin** (nilai konfigurasi; perlu validasi bisnis).
- Jika tenggat terlewati **dan belum ada bukti yang dikirim**, pesanan `KEDALUWARSA` dan stok dilepas oleh proses terjadwal atau pemeriksaan saat API dipanggil.
- Jika bukti telah dikirim sebelum tenggat, stok **tetap ditahan** sampai keputusan Admin, meskipun waktu verifikasi melewati tenggat.
- Jika bukti ditolak, User memperoleh batas unggah ulang baru (default 24 jam dari penolakan). Ketika batas terlewati tanpa unggah ulang, pesanan kedaluwarsa.
- Pembatalan pesanan ber-DP terverifikasi dilakukan Admin berdasarkan kebijakan refund toko; sistem hanya menyimpan keputusan, alasan, dan catatan refund manual.

### 7.4 Pengambilan, pengembalian, dan denda

- Identitas diperiksa **secara langsung**. Simpan `jenis_identitas`, `status_verifikasi`, `waktu`, dan `admin_id`; hindari menyimpan foto atau nomor identitas lengkap pada MVP.
- Pelunasan dicatat dengan metode `TUNAI` atau `TRANSFER` dan nominal; hanya pembayaran tervalidasi yang mengurangi saldo.
- Waktu pengembalian aktual dicatat. Indikator `TERLAMBAT` diturunkan dari waktu/tanggal aktual dibandingkan jatuh tempo; bukan status pesanan utama.
- Jenis denda: `TERLAMBAT`, `RUSAK`, `HILANG`, dan `LAINNYA`. Besar nominal ditentukan Admin, dilengkapi alasan; tidak otomatis dikenakan tanpa pencatatan.
- Sewa dapat diselesaikan setelah seluruh jumlah barang dan tagihan akhir direkonsiliasi. Untuk barang hilang, jumlah hilang dan denda dapat menjadi bentuk penyelesaian, dengan log audit.

## 8. Model Status

### 8.1 Status pesanan

| Status | Pemicu | Aksi berikutnya |
|---|---|---|
| `DIAJUKAN` | User mengirim permintaan | Admin setujui/tolak |
| `DITOLAK` | Admin menolak pengajuan | Terminal; alasan terlihat |
| `MENUNGGU_DP` | Admin menyetujui, stok dialokasikan | User bayar dan unggah bukti |
| `VERIFIKASI_DP` | User mengunggah bukti | Admin verifikasi |
| `PERBAIKAN_DP` | Admin menolak bukti | User unggah ulang sebelum tenggat |
| `TERKONFIRMASI` | DP terverifikasi | Admin cek identitas dan pelunasan saat ambil |
| `SEDANG_DISEWA` | Barang diserahkan | Admin catat pengembalian |
| `MENUNGGU_PEMERIKSAAN` | Barang diterima kembali | Admin periksa jumlah/kondisi dan denda |
| `SELESAI` | Pemeriksaan dan tagihan akhir tuntas | User dapat memberi ulasan |
| `DIBATALKAN` | Pembatalan sah dicatat | Terminal, keputusan refund terpisah |
| `KEDALUWARSA` | Batas pembayaran/unggah ulang terlewati | Terminal; alokasi dilepas |

Tidak semua perpindahan status diizinkan. Backend menerapkan **state machine** dan menolak lompatan tidak sah, misalnya `DIAJUKAN` langsung ke `SEDANG_DISEWA`. Indikator `terlambat` dan `ada_denda` ditampilkan sebagai informasi tambahan, bukan pengganti status utama.

### 8.2 Status pembayaran

| Status | Makna |
|---|---|
| `BELUM_BAYAR` | Belum ada catatan pembayaran |
| `MENUNGGU_VERIFIKASI` | Bukti diunggah, menunggu keputusan |
| `TERVERIFIKASI` | Admin mengonfirmasi nominal yang diterima |
| `DITOLAK` | Bukti tidak valid, disertai alasan |

Satu pesanan dapat memiliki beberapa catatan pembayaran: DP awal, unggah ulang (jika ditolak), pelunasan, dan pembayaran denda. Perhitungan saldo hanya memasukkan pembayaran terverifikasi/tercatat sah, bukan bukti yang ditolak.

## 9. Halaman dan Navigasi

### 9.1 User

| Halaman | Konten/aksi utama |
|---|---|
| Beranda / Katalog | Daftar alat, cari, kategori, filter |
| Detail alat | Foto, harga, stok berdasarkan tanggal, pilih jumlah |
| Keranjang / Form sewa | Item, tanggal, perhitungan total, kirim pengajuan |
| Daftar pesanan | Tab aktif/riwayat, nomor dan status |
| Detail pesanan | Timeline, total, DP, sisa, instruksi bayar, unggah bukti, alasan penolakan |
| Ulasan | Rating dan komentar pada alat dari transaksi selesai |
| Profil / Autentikasi | Registrasi, login, logout, profil dasar |

### 9.2 Admin

| Halaman | Konten/aksi utama |
|---|---|
| Dashboard | KPI dan antrean tindakan harian |
| Kategori | Daftar, tambah, edit, nonaktifkan |
| Inventaris alat | CRUD alat, foto, harga, stok, kondisi/perawatan |
| Pesanan | Filter status/tanggal, detail, setujui/tolak |
| Verifikasi pembayaran | Bukti, nominal, keputusan dan alasan |
| Operasional pengambilan | Cek identitas, pelunasan, serah-terima |
| Operasional pengembalian | Jumlah kembali, inspeksi, denda, penyelesaian |
| Riwayat & laporan | Daftar transaksi dan ringkasan pemasukan |

## 10. Struktur Data Minimum

| Entitas / tabel | Field inti | Relasi dan catatan |
|---|---|---|
| `users` | `id`, `name`, `email`, `phone`, `password_hash`, `role`, `created_at` | `role`: USER/ADMIN; email unik |
| `categories` | `id`, `name`, `is_active` | Satu kategori memiliki banyak alat |
| `equipment` | `id`, `category_id`, `name`, `description`, `daily_rate`, `total_stock`, `maintenance_stock`, `is_active`, `image_url` | Harga dalam integer rupiah; stok nonnegatif |
| `rentals` | `id`, `rental_code`, `user_id`, `start_date`, `end_date`, `duration_days`, `rental_total`, `status`, `dp_due_at`, `created_at` | Satu User memiliki banyak pesanan |
| `rental_items` | `id`, `rental_id`, `equipment_id`, `quantity`, `daily_rate_snapshot`, `subtotal`, `qty_returned`, `qty_damaged`, `qty_missing` | Menyimpan harga historis |
| `payments` | `id`, `rental_id`, `type`, `amount`, `method`, `proof_path`, `status`, `verified_by`, `verified_at`, `rejection_reason` | `type`: DP/PELUNASAN/DENDA/CATATAN_REFUND; refund bisa tabel terpisah pada implementasi |
| `identity_checks` | `id`, `rental_id`, `id_type`, `is_valid`, `checked_by`, `checked_at`, `notes` | Tanpa nomor/foto identitas lengkap |
| `handover_records` | `id`, `rental_id`, `type`, `occurred_at`, `admin_id`, `notes` | `type`: AMBIL/KEMBALI; jumlah per alat bisa tabel detail |
| `condition_checks` | `id`, `rental_item_id`, `good_qty`, `damaged_qty`, `missing_qty`, `notes`, `checked_by`, `checked_at` | Pemeriksaan setelah pengembalian |
| `fines` | `id`, `rental_id`, `type`, `amount`, `reason`, `status`, `created_by`, `created_at` | Status tagihan: BELUM_LUNAS/LUNAS/DIHAPUS_DENGAN_ALASAN |
| `reviews` | `id`, `rental_item_id`, `user_id`, `rating`, `comment`, `created_at` | Unik pada `rental_item_id` dan `user_id` |
| `stock_adjustments` | `id`, `equipment_id`, `quantity_delta`, `reason`, `admin_id`, `created_at` | Audit perubahan stok |
| `audit_logs` | `id`, `actor_id`, `entity_type`, `entity_id`, `action`, `before_json`, `after_json`, `created_at` | Aksi kritis dapat ditelusuri |
| `store_settings` | `id`, `payment_instructions`, `bank_account_display`, `dp_deadline_hours`, `store_address` | Satu konfigurasi aktif untuk MVP |

**Catatan desain:** gunakan kunci asing, indeks pada `rentals(user_id,status,start_date,end_date)`, `rental_items(equipment_id)`, `payments(rental_id,status)`, serta `UNIQUE(rental_code)`. Jangan menghapus transaksi historis secara fisik. Kolom waktu menggunakan UTC di database dan ditampilkan dalam WIB.

## 11. Kebutuhan API (REST, rancangan awal)

Seluruh endpoint berada di bawah `/api/v1`. Respons menggunakan JSON; autentikasi menggunakan sesi aman atau token yang dikelola secara aman. Semua data divalidasi di backend.

| Method | Endpoint | Peran | Fungsi |
|---|---|---|---|
| `POST` | `/auth/register` | Publik | Registrasi User |
| `POST` | `/auth/login` | Publik | Login |
| `POST` | `/auth/logout` | Login | Logout |
| `GET` | `/categories` | Publik | Kategori aktif |
| `GET` | `/equipment?q=&category_id=&start_date=&end_date=` | Publik | Katalog dan filter |
| `GET` | `/equipment/{id}` | Publik | Detail alat |
| `GET` | `/equipment/{id}/availability?start_date=&end_date=` | Publik | Stok tersedia pada tanggal |
| `POST` | `/rentals` | User | Pengajuan sewa |
| `GET` | `/me/rentals` | User | Daftar sewa milik sendiri |
| `GET` | `/me/rentals/{id}` | User | Detail sewa milik sendiri |
| `POST` | `/me/rentals/{id}/payments` | User | Nominal DP + bukti pembayaran |
| `POST` | `/me/rental-items/{id}/reviews` | User | Ulasan alat dari sewa selesai |
| `GET` | `/admin/dashboard` | Admin | KPI operasional |
| `GET/POST` | `/admin/categories` | Admin | Daftar/buat kategori |
| `PATCH` | `/admin/categories/{id}` | Admin | Ubah/nonaktifkan kategori |
| `GET/POST` | `/admin/equipment` | Admin | Daftar/buat alat |
| `PATCH` | `/admin/equipment/{id}` | Admin | Ubah alat |
| `POST` | `/admin/equipment/{id}/stock-adjustments` | Admin | Koreksi stok |
| `GET` | `/admin/rentals` | Admin | Antrean dan filter pesanan |
| `GET` | `/admin/rentals/{id}` | Admin | Detail lengkap pesanan |
| `POST` | `/admin/rentals/{id}/approve` | Admin | Setujui dan alokasikan stok |
| `POST` | `/admin/rentals/{id}/reject` | Admin | Tolak dengan alasan |
| `POST` | `/admin/payments/{id}/verify` | Admin | Terima/tolak bukti |
| `POST` | `/admin/rentals/{id}/payments` | Admin | Catat pelunasan/denda |
| `POST` | `/admin/rentals/{id}/identity-check` | Admin | Verifikasi identitas |
| `POST` | `/admin/rentals/{id}/pickup` | Admin | Serah-terima alat |
| `POST` | `/admin/rentals/{id}/return` | Admin | Penerimaan alat |
| `POST` | `/admin/rentals/{id}/condition-checks` | Admin | Pemeriksaan kondisi |
| `POST` | `/admin/rentals/{id}/fines` | Admin | Catat denda |
| `POST` | `/admin/rentals/{id}/complete` | Admin | Selesaikan transaksi |
| `GET` | `/admin/reports/operations?from=&to=` | Admin | Ringkasan operasional |

**Konvensi:** `400/422` input tidak valid, `401` belum login, `403` tidak punya akses, `404` sumber tidak ditemukan/tidak boleh diakses, `409` konflik stok/status, `413` ukuran file terlalu besar. Gunakan paginasi dan format galat konsisten. Untuk perubahan kritis, tangani permintaan ganda (*idempotency*) dan operasi database transaksional.

### 11.1 Contoh permintaan pengajuan sewa

```json
{
  "start_date": "2026-11-10",
  "end_date": "2026-11-12",
  "items": [
    { "equipment_id": 12, "quantity": 2 },
    { "equipment_id": 18, "quantity": 1 }
  ]
}
```

Server menghitung harga/durasi dari database. `total_sewa` dan `minimum_dp` **tidak dipercaya** jika dikirim dari client.

## 12. Kebutuhan Nonfungsional

| ID | Aspek | Standar MVP |
|---|---|---|
| NFR-01 | Keamanan akses | Password di-hash (Argon2/bcrypt), RBAC di API, HTTPS di produksi, sesi/token aman |
| NFR-02 | Perlindungan data | Batasi data identitas; bukti bayar hanya dapat diakses pemilik/Admin melalui akses terotorisasi |
| NFR-03 | Keamanan unggahan | Batasi JPG/PNG/PDF, ukuran maks. 5 MB (konfigurasi), validasi konten/MIME, nama acak, simpan di lokasi privat |
| NFR-04 | Integritas transaksi | Pemeriksaan stok dan persetujuan atomik; pembukuan DP/pelunasan konsisten |
| NFR-05 | Kinerja | Target p95 API baca ≤ 1 detik dan halaman katalog ≤ 3 detik pada beban uji awal yang disepakati |
| NFR-06 | Responsif | Nyaman dipakai di ponsel dan desktop; target lebar layar ≥ 360 px |
| NFR-07 | Kemudahan penggunaan | Pesan kesalahan jelas; konfirmasi sebelum aksi tidak dapat dibatalkan; tampilan loading dan empty state |
| NFR-08 | Aksesibilitas | Label input, navigasi keyboard, kontras memadai, teks alternatif gambar |
| NFR-09 | Auditabilitas | Simpan siapa/kapan/perubahan pada stok, pesanan, pembayaran, denda, dan serah-terima |
| NFR-10 | Pemeliharaan | Backend dan frontend terpisah melalui REST API; konfigurasi lewat environment variables |
| NFR-11 | Ketersediaan data | Backup database berkala; prosedur pemulihan dan retensi bukti pembayaran ditetapkan sebelum produksi |
| NFR-12 | Kepatuhan privasi | Kebijakan privasi dan retensi data diselaraskan dengan ketentuan yang berlaku di Indonesia |

## 13. Dashboard dan Definisi Metrik

- **Pengajuan baru:** jumlah `DIAJUKAN`.
- **Menunggu DP:** jumlah `MENUNGGU_DP` dan `PERBAIKAN_DP`.
- **Perlu verifikasi:** jumlah `VERIFIKASI_DP`.
- **Sedang disewa:** jumlah `SEDANG_DISEWA`.
- **Terlambat:** jumlah sewa belum kembali yang tanggal/waktu jatuh temponya telah lewat.
- **Menunggu pemeriksaan:** jumlah `MENUNGGU_PEMERIKSAAN`.
- **Total uang diterima:** penjumlahan pembayaran terverifikasi/tercatat sah pada periode dipilih, termasuk DP, pelunasan, dan denda; pisahkan per jenis agar tidak disalahartikan sebagai omzet sewa.
- **Nilai pesanan:** total nilai biaya sewa dari pesanan yang disetujui/terkonfirmasi pada periode; ini **berbeda** dari uang yang sudah diterima.
- **Alat sering disewa:** jumlah unit yang disewa per alat pada periode tertentu.

Semua angka memakai zona waktu pelaporan yang sama dan filter periode yang terlihat. Jangan menghitung bukti transfer berstatus menunggu/ditolak sebagai kas masuk.

## 14. Skenario Uji dan Kriteria Penerimaan End-to-End

| ID | Skenario | Hasil yang wajib terjadi |
|---|---|---|
| AC-01 | User mencari alat dan memfilter kategori | Data sesuai kata kunci/kategori; alat nonaktif tersembunyi |
| AC-02 | User memilih tanggal kembali lebih awal | Form/API menolak dan menampilkan pesan |
| AC-03 | Dua User memesan stok terakhir bersamaan | Hanya persetujuan yang masih memenuhi stok dapat berhasil |
| AC-04 | Admin menolak pengajuan | User melihat status dan alasan; stok tidak tertahan |
| AC-05 | Admin menyetujui pesanan | Harga historis terkunci; tenggat DP dan alokasi tercatat |
| AC-06 | User unggah bukti dengan nominal 49% | API menolak; status tidak menjadi verifikasi DP |
| AC-07 | User unggah bukti ≥ 50% | File diterima bila valid; status verifikasi; belum dianggap lunas |
| AC-08 | Admin menolak bukti DP | Alasan muncul; User dapat unggah ulang sampai tenggat baru |
| AC-09 | Tenggat DP habis tanpa bukti | Pesanan kedaluwarsa; alokasi dilepas |
| AC-10 | Bukti terkirim tepat waktu, Admin belum memproses | Pesanan tidak kedaluwarsa hanya karena menunggu Admin |
| AC-11 | Admin mencoba menyerahkan alat tanpa verifikasi identitas | Sistem menolak |
| AC-12 | Admin mencoba menyerahkan alat dengan saldo sewa tersisa | Sistem menolak sampai pelunasan tercatat |
| AC-13 | Admin mengembalikan sebagian alat | Pesanan tidak dapat diselesaikan sebelum selisih ditangani |
| AC-14 | Alat rusak saat kembali | Kondisi dan denda tercatat; stok layak turun sesuai kuantitas |
| AC-15 | Admin menyelesaikan pesanan lengkap | Status selesai; catatan audit dan riwayat tersedia |
| AC-16 | User memberi dua ulasan untuk item/pesanan sama | Ulasan kedua ditolak atau diarahkan untuk edit bila fitur edit disediakan |
| AC-17 | User mengakses pesanan orang lain/API Admin | Server mengembalikan penolakan akses |
| AC-18 | Admin memverifikasi bukti dua kali atau klik ganda | Tidak terjadi penggandaan pembayaran atau perubahan saldo |

**Definition of Done:** setiap fitur P0 memenuhi kriteria penerimaan, API teruji, validasi server-side tersedia, perubahan status tercatat, serta alur transaksi utama berhasil didemonstrasikan menggunakan data uji tanpa manipulasi database manual.

## 15. Prioritas Implementasi dan Rencana 7 Minggu

| Minggu | Fokus | Luaran |
|---|---|---|
| 1 | Finalisasi aturan bisnis, user flow, wireframe, skema database, kontrak API | PRD disepakati, desain awal dan ERD |
| 2 | Setup frontend/backend/database, autentikasi, kategori, data alat | Login, katalog, CRUD kategori/alat |
| 3 | Filter pencarian, ketersediaan, pengajuan, penghitungan biaya, persetujuan stok atomik | Pengajuan dan review pesanan berjalan |
| 4 | Unggah bukti DP, verifikasi manual, tenggat DP, status/riwayat | Alur DP sampai konfirmasi berjalan |
| 5 | Cek identitas, pelunasan, pengambilan, pengembalian dan inspeksi | Alur operasional toko berjalan |
| 6 | Denda, penyelesaian, ulasan, dashboard dan audit log | Fitur P0 terintegrasi |
| 7 | Uji fungsional, uji hak akses & race condition stok, perbaikan, dokumentasi, demo | MVP siap dipresentasikan dan diuji pengguna |

**Dependensi kritis:** autentikasi → alat/stok → pengajuan → persetujuan & alokasi stok → DP → pengambilan → pengembalian/inspeksi → penyelesaian → ulasan/dashboard.

## 16. Risiko, Mitigasi, dan Keputusan Terbuka

| Risiko / pertanyaan | Dampak | Mitigasi / keputusan yang dibutuhkan |
|---|---|---|
| Stok ganda saat persetujuan bersamaan | Overbooking | Transaksi database, locking atau kontrol konkurensi, uji bersamaan |
| Bukti transfer palsu/tidak cocok | Kerugian finansial | Verifikasi manual dari mutasi rekening; jangan hanya percaya gambar |
| Alat dikembalikan terlambat dan dibutuhkan penyewa berikutnya | Gangguan operasional | Penanda keterlambatan dan peringatan bentrok; SOP resolusi manual |
| Foto bukti mengandung data sensitif | Risiko privasi | Akses privat, pembatasan retensi, hindari data identitas berlebihan |
| Definisi durasi sewa berbeda dari praktik toko | Salah hitung harga | Validasi rumus A-03 sebelum coding |
| Kebijakan refund belum ditetapkan | Sengketa pembatalan | Pemilik toko menetapkan kebijakan tertulis sebelum rilis |
| Denda belum memiliki tarif baku | Ketidakkonsistenan | Siapkan panduan denda; input nominal + alasan wajib pada MVP |
| Bukti DP ditolak setelah tenggat awal | Pesanan menggantung | Tenggat unggah ulang baru dan aturan kedaluwarsa yang eksplisit |

### 16.1 Pertanyaan untuk pemilik produk

1. Apakah tarif dihitung per 24 jam, per hari kalender, atau sistem tanggal seperti asumsi A-03?
2. Apakah semua barang diambil/kembali di toko dan adakah jam operasional yang membatasi pilihan tanggal?
3. Apakah DP hangus, dapat direfund, atau dialihkan jika pesanan dibatalkan?
4. Apakah denda keterlambatan/kerusakan memiliki tarif baku atau selalu diputuskan Admin?
5. Apakah stok dihitung per unit identitas/nomor seri atau cukup total unit per jenis alat?
6. Apakah penyewa boleh mengubah tanggal/item setelah pengajuan atau harus membuat pesanan baru?
7. Rekening, metode pembayaran, dan waktu batas DP yang resmi apa?

## 17. Kriteria Rilis MVP

CAMPNESIA dinyatakan siap rilis uji terbatas apabila seluruh hal berikut terpenuhi:

- Semua fitur berprioritas **P0** dapat digunakan dari frontend dan terhubung ke API/backend serta database.
- Skenario **AC-01 s.d. AC-18** lulus dalam pengujian yang terdokumentasi.
- Tidak ada celah akses antarperan atau akses ke pesanan penyewa lain.
- Tidak terjadi overbooking pada uji permintaan bersamaan dan proses persetujuan.
- Pembayaran DP minimal 50%, unggah bukti, verifikasi manual, pelunasan, dan denda tercatat konsisten.
- Tidak ada transaksi yang dapat ditutup tanpa pemeriksaan barang dan penyelesaian tagihan.
- Admin telah memvalidasi asumsi bisnis dan kebijakan operasional yang masih terbuka.

---

**Catatan:** Dokumen ini merupakan spesifikasi awal berbasis fitur yang diberikan. Angka target, batas waktu 24 jam, rumus hari sewa, dan kebijakan denda/refund adalah **asumsi desain** yang perlu disetujui pemilik produk sebelum implementasi final.
