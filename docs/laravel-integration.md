# Integrasi Flutter dan Laravel CAMPNESIA

> **Arsip integrasi 11 November 2026.** Beberapa perintah, path lokal, konfigurasi VS Code dan batas fitur di bawah sudah berubah. Untuk menjalankan versi repo saat ini, gunakan [panduan FE dan BE anggota tim](panduan-menjalankan-proyek.md). Pembayaran dan unggah bukti saat ini sudah tersedia; bagian batas fitur di arsip ini bukan kontrak terbaru.

Selesai pada 11 November 2026. Flutter: `C:\hehe\CAMPNESIA-main`. Laravel: `C:\laragon\www\campnesia`. Database utama: MySQL `campnesia`.

## Menjalankan melalui VS Code

1. Buka workspace berisi folder utama Flutter dan Laravel, lalu nyalakan MySQL Laragon.
2. Jika Laravel belum berjalan, pilih Terminal > Run Task > **CAMPNESIA: Laravel lokal (Chrome dan emulator)**. Task memanggil PHP dan php.ini Laragon secara eksplisit, kemudian melayani `127.0.0.1:8000`. Jika server CAMPNESIA sudah aktif pada port tersebut, gunakan server yang ada.
3. Buka Run and Debug, pilih **CAMPNESIA (Chrome + API lokal)**, lalu F5.

Untuk menjalankan Flutter dari terminal, gunakan:

```powershell
flutter run -d chrome --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8000/api/v1/
```

Untuk emulator Android Studio, nyalakan emulator dan pilih perangkat tersebut di status bar VS Code. Gunakan konfigurasi **CAMPNESIA (Emulator Android + Laravel)**; API memakai `http://10.0.2.2:8000/api/v1/`.

Untuk HP, aktifkan USB debugging dan gunakan jaringan yang dapat menjangkau komputer backend. Jika Laravel hanya mendengarkan localhost, jalankan task **CAMPNESIA: Laravel LAN (HP, opsional)**. Pilih konfigurasi **CAMPNESIA (HP Android + Laravel LAN)** dan isi IP backend saat diminta. IP komputer pada sesi ini adalah `192.168.18.154`, sehingga URL API-nya `http://192.168.18.154:8000/api/v1/`.

Jika IP berubah atau project dipakai anggota tim lain, sesuaikan host pada task Laravel LAN, nilai input di `.vscode/launch.json`, dan domain pada `android/app/src/debug/res/xml/auth_network_security.xml`. HTTP Android debug dibatasi ke host lokal dan IP LAN tersebut. Build rilis tetap mengikuti konfigurasi jaringan utama. Path PHP/Flutter pada task perlu disesuaikan dengan instalasi anggota tim masing-masing.

## Cara mencoba pesanan

1. Login sebagai pelanggan dan pilih produk dari katalog Laravel.
2. Pilih periode mendatang. Hari mulai dan hari akhir dihitung: tiga hari × satu tenda Rp75.000 = Rp225.000.
3. Samakan tanggal semua alat dalam satu pengajuan. Backend saat ini menyimpan satu periode per pesanan; periode berbeda ditolak dengan pesan yang dapat ditindaklanjuti.
4. Tekan Lanjutkan Pemesanan. Setelah tersimpan, keranjang kosong dan riwayat menampilkan nomor CMP, total server, serta status Menunggu pemeriksaan admin.
5. Admin membuka `/admin/orders` dan mengubah status sesuai policy. Pelanggan menekan Muat ulang di Pesanan untuk melihat perubahan.

Harga akhir dan ketersediaan tanggal diperiksa di server. Retry memakai `request_key` yang sama sampai keranjang berubah. Server mengembalikan pesanan yang sama; penggunaan kunci yang sama dengan isi berbeda menghasilkan HTTP 409. Keunikan kunci berlaku per akun.

## Kontrak API

Semua endpoint memakai prefix `/api/v1`; endpoint terlindungi memakai `Authorization: Bearer ...`.

| Aksi | Endpoint | Respons |
|---|---|---|
| Daftar / login | POST `/register`, POST `/login` | `data.user`, `data.token` |
| Akun / profil | GET `/user`, PUT `/profile` | `data` berisi akun |
| Logout | POST `/logout` | pesan berhasil |
| Katalog | GET `/products?page=N` | `data`, `meta.last_page` |
| Riwayat | GET `/orders?page=N` | `data`, `meta.last_page` |
| Pengajuan | POST `/orders` | `data` berisi pesanan |

Respons pesanan menyertakan `id`, `order_number`, `user_id`, tanggal, `total_price`, status, waktu pembuatan, dan item dengan harga/nama snapshot. Flutter memetakan lima status Laravel, membaca semua halaman katalog/riwayat, serta menyesuaikan host foto dengan base URL yang dipilih. Produk tanpa foto memiliki placeholder.

## Batas fitur

- DP 50% pada ringkasan adalah estimasi. Backend belum menyimpan DP, bukti transfer, pelunasan, atau denda. Rincian pesanan API tidak ditampilkan sebagai pembayaran terverifikasi.
- Sesi Chrome disimpan di memori. Reload penuh/restart membutuhkan login kembali. Android memakai secure storage.
- Katalog dan status berubah setelah dimuat ulang; sinkronisasi realtime belum ditambahkan.
- Runtime diperiksa di Chrome desktop dan viewport mobile. APK Android debug berhasil dibangun; runtime pada emulator/HP fisik belum diuji dalam sesi ini.

## Bukti pemeriksaan

- 79 tes Flutter lulus. Setelah perapian kurung, 9 tes terarah kontrak API dan alur pesanan/profil juga lulus.
- 75 tes Laravel lulus dengan 419 assertion.
- 2 tes konkurensi lulus dengan 11 assertion: reservasi stok terakhir dan retry bersamaan dengan kunci sama.
- 9 alur browser nyata lulus: login/katalog, tanggal inklusif, keranjang, pengajuan, rincian, riwayat setelah login ulang, konfirmasi admin, edit profil, logout.
- Build Web berhasil. Build APK Android debug berhasil. Analyzer menunjukkan 0 error/0 warning; terdapat 8 lint informasi lama yang juga ada pada pemeriksaan awal.
- Database utama diperiksa: 4 produk dan 0 pesanan. Pesanan serta akun QA berada di `campnesia_testing`. Screenshot berakhiran `data-uji` berasal dari database pengujian.

Laporan mesin: `Verifikasi-Integrasi-Flutter.json`, `Hasil-Test.xml`, `Hasil-Test-Konkurensi.xml`. Cadangan source sebelum perubahan berada dalam direktori kerja sesi, dan paket perubahan source terpisah dari kredensial/database.

## Catatan review jaringan

Review persetujuan otomatis menolak izin HTTP global dan server yang mendengarkan semua antarmuka. Alternatif yang diterapkan membatasi konfigurasi debug ke host lokal/IP LAN serta menyediakan task lokal dan LAN terpisah. Tidak ada persetujuan tambahan yang masih diperlukan untuk konfigurasi akhir ini.
