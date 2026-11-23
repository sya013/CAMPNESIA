# Integrasi Pesanan, edit Profil, dan checkout

## Perilaku terbaru

- Keranjang kembali mempunyai panel ringkasan di bagian bawah dengan tombol utama **Lanjutkan Pemesanan**. Pengguna dapat langsung mengajukan pesanan; dialog rincian biaya menjadi pilihan tambahan. Tanggal dan jumlah tetap berasal dari masing-masing item, tanpa diganti tanggal default.
- Pengajuan dikirim ke API lokal dan baru ditampilkan sebagai tersimpan setelah respons server berhasil. Keranjang kemudian dikosongkan dan halaman Pesanan dibuka.
- Status awal adalah **Menunggu pemeriksaan admin**. Jumlah DP minimum ditampilkan sebagai kewajiban berikutnya, sedangkan pembayaran terverifikasi dimulai dari Rp0. Tidak membuat pembayaran berhasil atau persetujuan admin palsu.
- Pesanan dimuat dari SQLite saat sesi akun tersedia, sehingga tetap ada setelah refresh/login ulang. Ada state memuat, pesan gagal, tombol coba lagi, dan muat ulang. Filter Semua/Berlangsung/Selesai tetap tersedia.
- Rincian pesanan menyajikan periode dan durasi setiap item, subtotal, total, minimum DP, pembayaran terverifikasi, dan sisa pelunasan. Tarif dan nominal transaksi menggunakan integer Rupiah.
- Menu **Ubah Profil** membuka form nama dan telepon dengan validasi. Data profil baru ditampilkan setelah berhasil disimpan ke backend, termasuk sapaan/header. Email login tidak diubah oleh form ini. Kegagalan server mempertahankan isian pengguna dan menampilkan pesan yang sesuai.
- Pembaruan profil tidak mengosongkan keranjang. Pergantian akun/logout menghapus state keranjang dan pesanan akun sebelumnya; respons jaringan yang terlambat juga tidak bisa memasukkan data akun lama.

## Backend

Tetap menggunakan Dart + SQLite yang sama. Endpoint baru:

| Endpoint | Kegunaan |
| --- | --- |
| POST `/api/v1/auth/profile` | Memperbarui nama/telepon pemilik sesi |
| GET `/api/v1/auth/orders` | Daftar pengajuan milik pemilik sesi |
| POST `/api/v1/auth/orders` | Menyimpan pengajuan dan snapshot biaya |

Endpoint berada dalam cakupan cookie autentikasi yang sudah ada. Pemilik akun diambil dari sesi, bukan `user_id` kiriman klien. Nama produk, tarif, stok katalog, total, status, dan pembayaran ditentukan server. Server menolak periode/jumlah tidak valid dan tarif yang berubah. Kunci pengajuan mencegah kiriman ulang akibat respons jaringan yang hilang membuat pesanan ganda. Klien menahan perubahan keranjang dan pengiriman kedua selama permintaan berjalan; kegagalan mempertahankan keranjang dan kunci untuk percobaan ulang.

Tabel `rental_products` dan `rental_orders` ditambahkan tanpa mengganti/menghapus tabel autentikasi. Inventaris masih empat produk demonstrasi yang sama dengan aplikasi; ketersediaan aktual tetap perlu diperiksa Admin. Backend tidak menahan stok untuk pengajuan yang belum disetujui. Endpoint persetujuan admin, bukti bayar, dan verifikasi pembayaran belum termasuk perubahan ini.

API pengajuan menggunakan selisih tanggal, minimal satu hari, mengikuti aturan estimasi tahap sebelumnya. Snapshot periode per item dipakai di riwayat baru. Model tetap mendukung rincian order lama yang tidak memiliki periode per item.

## Verifikasi aktual

- `flutter test --reporter expanded`: **71 tes lulus**.
- Tes baru mengoperasikan tombol checkout, memeriksa pesanan dari respons server, memuat ulang riwayat setelah aplikasi dibuka kembali, memeriksa kegagalan dan percobaan ulang dengan kunci sama, serta mengubah profil pada viewport 320×568 dengan teks 100% dan 200%.
- Tes state tambahan memeriksa respons pesanan terlambat saat berganti akun, pencegahan pengiriman ganda, penguncian edit saat mengirim, dan respons daftar lama yang tidak boleh menghapus pesanan baru.
- Tes backend `dart test --reporter expanded`: **4 tes lulus**. Tes HTTP baru memakai SQLite sementara, memeriksa cookie/bearer, otorisasi, isolasi akun, profile validation, ketahanan data setelah database dibuka ulang, tarif/total server, periode, dan pengiriman ulang tanpa duplikat. Tidak memakai akun pengguna untuk pengujian.
- `flutter analyze`: **0 error/warning, 8 info lama**; exit code 1 karena info tersebut. `dart analyze` di backend: **No issues found**.
- `flutter build web --no-web-resources-cdn`: berhasil. Interaksi Chrome/Android langsung belum diuji ulang pada perubahan ini.
- API pengembangan lama dihentikan setelah PID, relasi proses, listener 8081, serta lokasi library SQLite dipastikan milik proyek ini. API telah dimulai ulang dengan database akun yang sama; `/health` mengembalikan `api_version: 2`.

## File utama

`backend/lib/auth_server.dart`, `backend/test/rental_profile_test.dart`, `backend/README.md`; `lib/auth/auth_repository.dart`, `lib/auth/auth_controller.dart`, `lib/auth/api/api_auth_repository.dart`; `lib/helper/rental_repository.dart`, `lib/helper/global_state.dart`, `lib/models/Order.dart`, `lib/main.dart`; `lib/components/shop_layout.dart`, `lib/screens/cart/cart_screen.dart`, `lib/screens/cart/components/check_out_card.dart`, `lib/screens/orders/order_history_screen.dart`, `lib/screens/profile/profile_screen.dart`, `lib/screens/profile/components/edit_profile_dialog.dart`; `test/order_profile_flow_test.dart`, `test/rental_state_async_test.dart`, penyesuaian ekspektasi pada `test/cart_flow_test.dart` dan `test/shop_responsive_test.dart`; `README.md`, penanda pembaruan di `docs/priority-refinement-results.md`, dan dokumen ini.

Lakukan **Hot Restart** pada sesi Flutter di VS Code agar UI terbaru dimuat. Tidak ada perubahan pada `.vscode/launch.json`.
