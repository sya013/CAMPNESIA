# Panduan backend CAMPNESIA

Lokasi backend utama: `C:\laragon\www\campnesia`. Proyek Flutter terpisah dan tidak diubah.

## Versi yang diperiksa

- PHP CLI Laragon 8.5.12.
- Laravel 13.40.0.
- Filament 5.11.2.
- Sanctum 4.3.3.
- MySQL 8.0.30.

Kode menggunakan API Filament v5. Laravel Boost dipasang sebagai dependensi pengembangan sesuai `AGENTS.md` proyek.

## Menjalankan backend

Gunakan terminal Laragon. Jalankan setiap perintah berikut secara terpisah.

```powershell
cd C:\laragon\www\campnesia
```

```powershell
php -v
```

Pastikan versi PHP terminal adalah 8.5.12 dan MySQL Laragon berjalan.

Konfigurasi `.env` yang diperlukan:

```dotenv
APP_NAME=CAMPNESIA
APP_URL=http://127.0.0.1:8000
APP_TIMEZONE=Asia/Jakarta
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=campnesia
DB_USERNAME=root
DB_PASSWORD=
FILESYSTEM_DISK=public
```

Pada pemasangan baru, salin `.env.example` ke `.env`, isi konfigurasi, jalankan `composer install`, kemudian `php artisan key:generate`. Setiap perintah dijalankan sendiri. Jangan mengganti `APP_KEY` pada proyek yang sudah berjalan.

```powershell
php artisan config:clear
```

```powershell
php artisan migrate
```

```powershell
php artisan storage:link
```

```powershell
php artisan serve
```

Buka `http://127.0.0.1:8000/admin`. Biarkan terminal server tetap terbuka. Perintah berikutnya bisa dijalankan di terminal kedua.

Jika terminal lain memilih PHP yang salah, jalankan satu perintah ini untuk sesi PowerShell tersebut:

```powershell
$env:PATH = 'C:\laragon\bin\php\php-8.5.12-1-Win32-vs17-x64;' + $env:PATH
```

## Akun admin dan akses staff

Nama admin yang dipilih: **Admin Campnesia**. Email lokal yang digunakan: **admin@campnesia.test**.

Perintah pembuatan admin berikut meminta kata sandi secara tersembunyi. Perintah menolak email yang sudah terdaftar; tidak menimpa akun.

```powershell
php artisan campnesia:admin admin@campnesia.test
```

Gunakan minimal 12 karakter. Admin dapat mengganti kata sandi melalui menu Pengguna: edit akunnya, isi kata sandi baru, lalu simpan. Kata sandi yang dibiarkan kosong saat edit tidak mengganti kata sandi lama.

| Aksi | Admin | Staff | Customer |
| --- | --- | --- | --- |
| Masuk panel admin | Ya | Ya | Tidak |
| Lihat/tambah/edit kategori dan produk | Ya | Ya | Tidak |
| Hapus kategori/produk tanpa relasi yang menghalangi | Ya | Tidak | Tidak |
| Lihat pesanan di panel | Ya | Ya | Tidak |
| Buat pesanan melalui panel | Ya | Tidak | Tidak |
| Ubah status pesanan | Ya | Tidak | Tidak |
| Kelola pengguna dan role | Ya | Tidak | Tidak |
| Hapus pesanan/pengguna melalui panel | Tidak | Tidak | Tidak |
| Buat/lihat pesanan sendiri melalui API | Ya | Ya | Ya |

Admin tidak bisa menurunkan role akun sendiri. Kategori yang masih mempunyai produk, serta produk yang mempunyai riwayat order, tidak bisa dihapus. Nonaktifkan produk untuk menghentikan penyewaan tanpa merusak riwayat.

## Aturan sewa dan stok

- Format tanggal: `YYYY-MM-DD`; zona waktu aplikasi Asia/Jakarta.
- Tanggal mulai dan selesai dihitung inklusif: 11–13 November = 3 hari. Tanggal sama = 1 hari.
- Mulai sewa paling cepat hari ini. Akhir sewa maksimal satu tahun dari hari ini.
- Harga dan total dihitung server: `price_per_day × quantity × rental_days`.
- Nilai rupiah berupa integer, tanpa angka pecahan.
- Nomor pesanan: `CMP-YYYYMMDD-XXXXX`, dengan lima karakter acak huruf kapital/angka dan indeks unik.
- `pending`, `confirmed`, dan `ongoing` menahan stok. `cancelled` dan `completed` tidak menahan stok.
- Rentang yang bertemu pada tanggal sama dianggap bentrok karena tanggal selesai masih termasuk masa sewa.
- Kapasitas diperiksa dari jumlah sewaan tertinggi yang berlangsung bersamaan, bukan penjumlahan seluruh order dalam rentang.
- Pembuatan order menggunakan transaksi dan penguncian produk dengan urutan ID yang konsisten. Gagal satu item membatalkan seluruh order.
- Harga, nama produk, nama kategori, dan durasi disalin ke item order sebagai riwayat. Perubahan harga produk tidak mengubah order lama.
- Stok produk tidak boleh diturunkan di bawah puncak reservasi yang masih menahan stok.
- Produk/kategori harus aktif saat pembuatan order.
- Tidak ada pembayaran, pengembalian dana, ongkir, atau penghapusan otomatis order pending. Statistik pendapatan adalah total order berstatus `completed`, bukan bukti uang telah diterima.
- API belum mendukung idempotency key. Sebelum mengulang POST pesanan karena timeout, periksa daftar pesanan agar tidak membuat order ganda.

Alur status:

```text
pending → confirmed → ongoing → completed
pending → cancelled
confirmed → cancelled
```

Order `completed` dan `cancelled` tidak bisa dibuka kembali. Staff ditolak melalui Policy dan pemeriksaan otorisasi layanan, bukan hanya menyembunyikan tombol.

## Daftar endpoint

Base URL komputer: `http://127.0.0.1:8000/api/v1`.

| Metode | Path | Token | Fungsi |
| --- | --- | --- | --- |
| POST | `/register` | Tidak | Registrasi customer dan token |
| POST | `/login` | Tidak | Login dan token |
| POST | `/logout` | Ya | Cabut token saat ini |
| GET | `/user` | Ya | Profil saat ini |
| PUT | `/profile` | Ya | Ubah name/email/phone/address |
| GET | `/categories` | Tidak | Kategori aktif, pagination 50 |
| GET | `/products` | Tidak | Produk dengan filter/pagination |
| GET | `/products/{id}` | Tidak | Detail produk aktif dalam kategori aktif |
| GET | `/orders` | Ya | Order milik pengguna, pagination 15 |
| POST | `/orders` | Ya | Buat order |
| GET | `/orders/{id}` | Ya | Detail order milik pengguna |

Header JSON:

```http
Accept: application/json
Content-Type: application/json
```

Endpoint yang membutuhkan token juga memerlukan:

```http
Authorization: Bearer TOKEN_DARI_LOGIN
```

Register/login dibatasi 5 request per menit per IP. Endpoint terautentikasi dibatasi 60 request per menit. Jika dibatasi, respons `429`; tunggu sebelum mencoba kembali.

### Registrasi

`POST /register`:

```json
{
  "name": "Nama Anda",
  "email": "anda@example.com",
  "password": "KataSandiAnda123!",
  "password_confirmation": "KataSandiAnda123!",
  "phone": "081234567890",
  "address": "Alamat Anda"
}
```

Contoh struktur respons `201` (ID dan token hanya ilustrasi):

```json
{
  "data": {
    "user": {
      "id": 1,
      "name": "Nama Anda",
      "email": "anda@example.com",
      "phone": "081234567890",
      "address": "Alamat Anda",
      "role": "customer"
    },
    "token": "1|TOKEN_RAHASIA",
    "token_type": "Bearer"
  }
}
```

`role` dari request registrasi diabaikan. Akun baru selalu customer. Jangan menaruh token asli di source control atau log aplikasi.

### Login, logout, dan profil

`POST /login`:

```json
{
  "email": "anda@example.com",
  "password": "KataSandiAnda123!",
  "device_name": "flutter-android"
}
```

Respons `200` memakai struktur `data.user`, `data.token`, dan `data.token_type` seperti registrasi. Login salah memberi `422` dengan error pada `email`.

`GET /user` mengembalikan `{"data": {...profil...}}`.

`PUT /profile`, kirim hanya field yang ingin diperbarui:

```json
{
  "name": "Nama Baru",
  "phone": "081234567890",
  "address": "Alamat Baru"
}
```

Endpoint profil tidak mengubah password atau role. `POST /logout` tanpa body mengembalikan `{"message":"Berhasil logout."}` dan hanya mencabut token yang sedang dipakai. Token perangkat lain tetap berlaku.

### Katalog

Contoh query:

```text
/products?category=1&status=active&search=tenda&per_page=15
```

- `category`: ID kategori.
- `status`: `active` (default) atau `inactive`.
- `search`: pencarian nama produk.
- `per_page`: 1–100.
- Produk dalam kategori nonaktif tidak muncul. Filter `inactive` menampilkan produk nonaktif sebagai informasi katalog; produk tersebut tetap tidak bisa dipesan dan endpoint detailnya memberikan `404`.

Contoh item produk:

```json
{
  "id": 1,
  "category_id": 1,
  "name": "Tenda 4 Orang",
  "slug": "tenda-4-orang",
  "description": "Deskripsi tenda",
  "price_per_day": 50000,
  "stock": 5,
  "image": "products/nama-file.jpg",
  "image_url": "http://127.0.0.1:8000/storage/products/nama-file.jpg",
  "is_active": true,
  "category": {
    "id": 1,
    "name": "Tenda",
    "slug": "tenda",
    "description": null,
    "is_active": true
  }
}
```

`stock` adalah kapasitas total inventaris, bukan ketersediaan untuk tanggal tertentu. Ketersediaan final diperiksa saat membuat order. List memakai `data`, `links`, dan `meta`; detail memakai `data`.

### Pesanan

`POST /orders`, gunakan ID produk yang benar-benar ada dan tanggal hari ini/masa depan:

```json
{
  "start_date": "2026-12-01",
  "end_date": "2026-12-03",
  "notes": "Diambil pagi hari",
  "items": [
    {"product_id": 1, "quantity": 2}
  ]
}
```

Contoh respons `201` jika tarif produk Rp50.000 per hari:

```json
{
  "data": {
    "id": 1,
    "order_number": "CMP-20261110-AB123",
    "start_date": "2026-12-01",
    "end_date": "2026-12-03",
    "total_price": 300000,
    "status": "pending",
    "notes": "Diambil pagi hari",
    "created_at": "2026-11-10T20:00:00+07:00",
    "items": [
      {
        "id": 1,
        "product_id": 1,
        "product_name": "Tenda 4 Orang",
        "category_name": "Tenda",
        "quantity": 2,
        "price": 50000,
        "rental_days": 3,
        "subtotal": 300000
      }
    ]
  }
}
```

Jangan kirim harga atau total dari Flutter sebagai sumber perhitungan. ID produk tidak boleh berulang dalam satu pesanan. Order pengguna lain memberikan `404`, termasuk jika token API tersebut dimiliki admin. Akses seluruh pesanan tersedia melalui panel admin sesuai role.

### Respons error

| Status | Arti |
| --- | --- |
| 401 | Token tidak ada, salah, atau sudah dicabut |
| 403 | Role tidak diizinkan |
| 404 | Record tidak ditemukan/tidak boleh terlihat |
| 422 | Validasi, stok, atau perubahan status gagal |
| 429 | Batas request tercapai |

Contoh stok tidak cukup:

```json
{
  "message": "Stok tidak mencukupi pada tanggal sewa yang dipilih.",
  "errors": {
    "items.0.quantity": [
      "Stok tidak mencukupi pada tanggal sewa yang dipilih."
    ]
  }
}
```

## Menghubungkan Flutter

Tidak ada file Flutter yang diubah dalam pekerjaan backend ini.

- Android Emulator: `http://10.0.2.2:8000/api/v1`.
- HP fisik: `http://IP_LAN_KOMPUTER:8000/api/v1`; komputer dan HP harus satu jaringan.
- Windows/browser pada komputer server: `http://127.0.0.1:8000/api/v1`.

Untuk akses emulator/HP, jalankan server agar mendengarkan koneksi jaringan:

```powershell
php artisan serve --host=0.0.0.0 --port=8000
```

`0.0.0.0` adalah alamat bind server, bukan URL yang ditulis di Flutter. Jika Windows Firewall meminta izin, izinkan hanya jaringan privat yang digunakan.

Sesuaikan `APP_URL` dengan alamat yang bisa dijangkau perangkat agar `image_url` benar, misalnya `http://10.0.2.2:8000` untuk emulator. Setelah perubahan, jalankan `php artisan config:clear` di terminal lain dan restart server jika diperlukan. Untuk emulator dan HP yang dipakai bersamaan, alamat IP LAN komputer biasanya lebih praktis.

Urutan integrasi: login/register → simpan `data.token` secara aman → kirim header Bearer → baca list dari `data` → gunakan pagination dari `links`/`meta` → tangani `401` dan `422` → logout dan hapus token lokal. Konfigurasi izin HTTP Android untuk pengembangan dilakukan di proyek Flutter pada tahap integrasi nanti, setelah Anda mengizinkan perubahan proyek tersebut.

## Pengujian

Tes dikonfigurasi memakai **database MySQL `campnesia_testing`**, terpisah dari `campnesia`. Jangan mengarahkan tes ke database aplikasi. TestCase menolak nama database lain sebelum trait migration berjalan.

Jika database pengujian belum ada, buat database kosong bernama `campnesia_testing` melalui alat MySQL Laragon.

```powershell
php artisan test
```

Tes konkurensi dijalankan terpisah karena memakai dua proses dan membangun ulang database pengujian:

```powershell
php vendor/bin/phpunit tests/Integration/ConcurrentOrderTest.php
```

Tes integrasi ini memerlukan fungsi pembuatan proses PHP aktif. Jangan menjalankan kedua rangkaian tes secara bersamaan karena memakai database pengujian yang sama.

Periksa route:

```powershell
php artisan route:list --path=api/v1
```

```powershell
php artisan route:list --path=admin
```

## Riwayat perbaikan skema

Database awal telah mempunyai tabel katalog/order dan catatan migration yang file PHP-nya hilang. File migration dipulihkan sesuai nama dalam tabel `migrations`; migration tambahan menyesuaikan struktur tanpa menghapus data:

- `products.rental_price` menjadi `products.price_per_day`.
- `order_items.daily_rate` menjadi `order_items.price`.
- Menambah `orders.notes` yang nullable.
- `users.phone` menjadi nullable dengan default NULL.
- Kolom tambahan lama seperti `request_key`, nama snapshot, dan durasi dipertahankan.
- Migration token baru hasil `install:api` diganti dengan nama migration yang sudah tercatat agar tidak membuat tabel token ganda.

Rollback migration rekonsiliasi mengembalikan nama kolom dan menghapus `orders.notes`, tetapi tetap mempertahankan `phone` nullable untuk menghindari pemaksaan nilai NULL menjadi string. Untuk pemulihan penuh, gunakan cadangan yang dibuat sebelum penerapan. Jangan menggunakan `migrate:fresh` pada database utama.


## Dashboard CAMPNESIA — DashStack

Halaman `/admin` memakai dashboard operasional bergaya DashStack sesuai prompt terbaru: navy, biru, font Nunito Sans lokal, kartu ringkasan, tabel dan form seragam. Tema gelap menjadi bawaan; tema terang tersedia di menu akun. Pilih periode 7/30/90/365 hari untuk analisis berdasarkan tanggal order dibuat. Agenda, keterlambatan dan stok tersedia memakai kondisi hari ini. Gunakan Ekspor CSV untuk mengunduh pesanan dalam periode. Klik kartu/status/nomor pesanan untuk membuka resource terkait dengan filter yang sesuai. Pencarian global membuka daftar terkait dengan record yang dicari.

Dashboard menampilkan kondisi kosong yang sebenarnya jika belum ada produk atau transaksi. Setelah pembaruan, tekan Ctrl+F5 jika browser masih menyimpan tampilan lama.

Revisi antislop menempatkan pekerjaan sewa dan jadwal di awal, kemudian kesiapan alat dan bagian Analisis usaha yang dapat dilipat. Logo sementara berupa nama CAMPNESIA dalam teks. Dua grafik terpisah menampilkan jumlah order dan nilai order selesai. Terdapat status loading, offline, gagal memuat dan coba lagi. Tema terang/gelap serta viewport 320 sampai 1440px telah diperiksa menggunakan Chrome headless. Laporan rinci berada di `anti-slop/fix-001-2026-11-10.md`.

## Menu dashboard tambahan (11 November 2026)

| Menu | Alamat | Fungsi |
|---|---|---|
| Products | `/admin/products` | Katalog alat, gambar, harga, stok dan aksi Favoritkan |
| Favorites | `/admin/favorites` | Produk favorit pribadi; hapus atau buka katalog terkait |
| Inbox | `/admin/inbox` | Pesan internal admin/staff; tulis, baca, tandai, arsip, pulihkan dan filter |
| Order Lists | `/admin/orders` | Pesanan sewa, detail dan perubahan status sesuai policy |
| Product Stock | `/admin/product-stock` | Stok fisik, puncak reservasi dan sisa kapasitas pada rentang tanggal |
| Pricing | `/admin/pricing` | Tarif alat per hari dan estimasi satu unit untuk durasi inklusif |
| Calendar | `/admin/calendar` | Kalender bulanan pengambilan/pengembalian pesanan confirmed/ongoing |
| To-Do | `/admin/todo` | Tugas pribadi, tenggat, selesai, tandai, edit, hapus dan filter |
| Contact | `/admin/contacts` | Buku kontak operasional bersama, tambah/edit/hapus, cari dan pagination |
| Invoice | `/admin/invoices` | Pilih pesanan, tampilkan harga snapshot, cetak atau simpan PDF lewat browser |
| UI Elements | `/admin/ui-elements` | Contoh tombol, checkbox, pilihan status, notifikasi dan disclosure interaktif |
| Team | `/admin/team` | Daftar admin/staff; admin dapat membuka pengelolaan akun |
| Table | `/admin/data-table` | Buku pesanan dengan pencarian, filter status, urutan dan pagination |
| Settings | `/admin/settings` | Identitas usaha dan catatan invoice, hanya admin |
| Logout | POST `/admin/logout` | Tombol sidebar yang mengakhiri sesi login |

Kategori dan Pengguna tetap tersedia. Navigation memakai kelompok PAGES dan OTHERS. Favorites, tugas dan mailbox selalu dibatasi dengan user yang sedang login; Contact adalah buku kontak bersama tim. Inbox menyimpan pesan internal aplikasi, tidak mengirim email/WhatsApp. Tambahkan akun staff asli melalui Pengguna agar ada penerima lain. UI Elements adalah tempat mencoba komponen tanpa mengubah transaksi.

Invoice merupakan rincian sewa, bukan bukti pembayaran atau faktur pajak. Nilai item memakai harga, nama alat dan durasi yang tersimpan pada pesanan. Identitas usaha berasal dari Settings. Cetak memakai dialog browser, termasuk pilihan Save as PDF. Pricing memakai tarif sewa alat, sesuai keputusan pengguna; tidak ada paket langganan.

Migration tambahan hanya membuat tabel `favorites`, `tasks`, `contacts`, `internal_messages`, `mailbox_entries`, dan `business_settings`. Tidak ada data contoh yang dimasukkan ke database utama. Factory dan fixture browser hanya dipakai untuk pengujian.

## Integrasi Flutter dan pengajuan pesanan

Katalog, autentikasi, profil, dan pesanan Flutter kini menggunakan Laravel. Empat produk dari katalog Flutter diimpor melalui FlutterCatalogSeeder. Satu pesanan memakai satu periode untuk semua alat; durasi inklusif. Respons OrderResource menyertakan user_id dan nomor pesanan. StoreOrderRequest menerima request_key opsional sepanjang 16–80 karakter alfanumerik, minus atau underscore. Kunci yang sama per akun mengembalikan pesanan yang sama; isi berbeda menghasilkan HTTP 409. Harga tetap dihitung server.

Panduan lengkap tersedia pada project Flutter di `docs/laravel-integration.md`. DP pada UI adalah estimasi; pembayaran dan denda belum mempunyai penyimpanan backend. Pengujian: 79 tes Flutter, 75 tes Laravel, dua tes konkurensi, sembilan alur browser QA, serta build Web/Android debug berhasil. Database utama tetap berisi empat produk dan tidak berisi pesanan pengujian.
