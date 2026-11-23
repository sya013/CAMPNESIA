# CAMPNESIA auth API lokal

Jalankan dari folder ini:

```powershell
& 'C:\flutter\bin\cache\dart-sdk\bin\dart.exe' pub get
& 'C:\flutter\bin\cache\dart-sdk\bin\dart.exe' run bin/server.dart
```

API bind `127.0.0.1:8081`, database berada di `.data/auth.sqlite`. Tidak ada akun bawaan; daftar melalui aplikasi pada `http://localhost:8080` atau `http://127.0.0.1:8080`.

| Method | Path | Fungsi |
| --- | --- | --- |
| GET | `/health` | Kesiapan layanan |
| POST | `/api/v1/auth/register` | Membuat akun; tidak otomatis login |
| POST | `/api/v1/auth/login` | Memeriksa kredensial dan membuat sesi |
| GET | `/api/v1/auth/session` | Profil dari sesi yang valid |
| POST | `/api/v1/auth/logout` | Mencabut sesi |
| POST | `/api/v1/auth/profile` | Memperbarui nama dan telepon akun dari sesi |
| GET | `/api/v1/auth/orders` | Mengambil pesanan milik akun dari sesi |
| POST | `/api/v1/auth/orders` | Menyimpan pengajuan sewa dan snapshot biaya |

Registrasi menerima `name`, `email`, `phone`, `password`, `password_confirmation`. Error validasi memakai HTTP 422 dengan `message` dan map `errors`. Password salah memakai HTTP 401. Request web dari origin yang diizinkan memakai cookie HttpOnly; client native tanpa Origin menerima bearer token untuk disimpan pada secure storage.

Edit profil menerima `name` dan `phone`; email/password tetap memakai kredensial yang sudah ada. Endpoint pesanan berada pada cakupan cookie `/api/v1/auth` yang sudah digunakan aplikasi, sehingga tidak perlu mengubah penyimpanan atau cakupan cookie autentikasi.

Pengajuan menerima `request_key` (kunci pengiriman ulang) dan `items` berisi `product_id`, `quantity`, `daily_rate`, `start_date`, `end_date` (`YYYY-MM-DD`). Server menentukan pemilik dari sesi, mengambil nama/tarif dari `rental_products`, memeriksa jumlah/periode, dan menghitung total integer Rupiah. Tarif kiriman yang berbeda dari katalog ditolak dengan 409. Durasi adalah selisih tanggal, minimal satu hari. Tanggal baru diperiksa terhadap hari operasional WIB.

`rental_products` berisi empat produk demonstrasi yang sama dengan katalog aplikasi; ini belum inventaris produksi atau reservasi stok berdasarkan tanggal. `rental_orders` menyimpan snapshot pengajuan per akun di database yang sama. Tabel akun/sesi tidak diganti atau dihapus. Permintaan berulang dengan kunci dan isi sama mengembalikan pesanan yang sama. Status awal adalah `Menunggu pemeriksaan admin`, dengan pembayaran terverifikasi nol; endpoint persetujuan admin dan pembayaran belum ditambahkan.

`GET /health` kini juga mengembalikan `api_version: 2`. Mulai ulang proses API yang lama setelah memperbarui kode backend agar endpoint baru tersedia.

Tes memakai database sementara dan iterasi KDF rendah agar cepat. Konfigurasi runtime tetap 600.000 iterasi. Hentikan server sebelum `dart test` pada Windows agar bundling DLL SQLite tidak berebut file yang sedang dipakai.

[Panduan aplikasi, keamanan sesi, dan konfigurasi](../docs/local-auth.md).
