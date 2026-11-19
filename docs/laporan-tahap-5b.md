# Laporan Tahap 5b

Tanggal pemeriksaan: 19 Nov 2026. Folder kerja: `C:\hehe\campnesia\CAMPNESIA`, branch `update-campnesia-flutter-laravel`.

Tahap ini hanya mengubah Flutter. Backend, kontrak API, aturan harga/pembayaran, dependensi, dan aset tidak diubah. Tidak menambahkan tombol hapus akun atau lupa kata sandi. Tidak melakukan push.

## Temuan sebelum perbaikan

Temuan dan rencana disampaikan di percakapan sebelum mengedit source:

1. Hanya pemulihan sesi yang membersihkan token pada 401. Permintaan saat aplikasi dipakai belum mengakhiri sesi atau membersihkan tumpukan navigasi.
2. Unggah bukti langsung memanggil transport sehingga harus ikut jalur penanganan 401 terpusat.
3. Timeout 30 detik ada di tiga lokasi. Katalog, autentikasi, dan ketersediaan menyajikan kegagalan jaringan dengan cara berbeda.
4. Form masuk, daftar, dan ubah profil belum memiliki aksi bernama “Coba lagi” untuk gangguan layanan.
5. Galeri produk memakai abu-abu langsung; dekorasi OTP memakai radius di luar tema. Sejumlah widget membaca warna token langsung daripada `ColorScheme`.
6. Layar sukses masuk memakai `Column` dengan `Spacer`, berisiko meluap pada layar pendek. Pesan validasi lama memakai `Row` tanpa pembatas lebar teks.
7. Data demo memiliki nama Title Case dan istilah Inggris. Pesan server masih memakai “Surel”.
8. Tiga nama model berhuruf kapital menghasilkan informasi `file_names` pada analyzer.

Anti Slop mengikuti mode During yang dipilih pengguna. R-37 memakai arah desain yang sudah diputuskan; motif foto dan teal dipertahankan, dengan Lato/Raleway/Montserrat dan ikon yang sudah ada. R-21 tidak memperluas cakupan menjadi pengalih tema. Keterbatasan R-35/Delivery Gate dilaporkan jujur sesuai aturan pengguna, termasuk pemeriksaan manual yang belum dapat dilakukan.

## Perubahan

### Sesi

`ApiAuthRepository._request` menjadi satu tempat penanganan 401 untuk permintaan sesi, termasuk unggah. Login dan pendaftaran dikecualikan. Status HTTP 401 tetap dikenali meskipun isi respons berupa HTML atau JSON tidak valid.

Repositori membatalkan sesi di memori, membersihkan token tersimpan, dan mengirim satu pemberitahuan kepada `AuthController`. Versi sesi dan satu proses pembersihan mencegah 401 paralel memicu navigasi berulang. Respons 401 lama tidak mengakhiri sesi baru. Navigator akar membuka Masuk dengan seluruh tumpukan dihapus; state pesanan, keranjang, pilihan pembayaran, dan filter sesi dibersihkan. Pesannya persis: “Sesi berakhir, silakan masuk lagi”.

Jika penyimpanan perangkat menolak penghapusan token, pengguna tetap dikeluarkan dari sesi di memori; pembersihan wajib dicoba ulang sebelum login berikutnya. Cabang kegagalan penyimpanan ini juga diuji.

### Gangguan jaringan

Autentikasi, katalog, dan ketersediaan memakai `AuthApiService`, dengan satu penerapan timeout. Timeout, tanpa koneksi, dan 5xx menghasilkan pesan Indonesia tanpa isi diagnostik server. Pesan ketersediaan 5xx yang sudah ada dipertahankan.

Masuk, daftar, ubah profil, dan dialog keluar memiliki aksi “Coba lagi” ketika permintaan gagal. Pemulihan sesi awal yang gagal karena jaringan juga dapat dicoba lagi tanpa menghapus token yang masih mungkin valid. State error/retry yang sudah ada di Beranda, Katalog, Detail, Keranjang, Pesanan, dan info pengambilan dipakai kembali.

Checkout gagal mempertahankan item, pilihan DP, dan kunci idempotensi. Unggah gagal mempertahankan file, nama file, dan kunci permintaan. Tidak menambahkan pendeteksi jaringan atau label “online” yang tidak berasal dari hasil permintaan. Layar statis tetap bisa dibaca tanpa permintaan jaringan.

### Audit tampilan

- Warna widget dipindahkan ke `ColorScheme`; lapisan foto memakai `CampnesiaBrand` sebagai `ThemeExtension`.
- Radius OTP memakai tema. Tidak ditemukan warna literal, `Colors.*`, radius literal, atau ukuran font numerik langsung di `screens/` dan `components/` setelah perbaikan. Ukuran avatar yang diturunkan dari `TextTheme` tetap dipertahankan.
- Tidak ditemukan sisa lime. Alias token lama yang tidak merender warna baru tetap ada. Font khusus angka uang tetap berasal dari token tipografi bersama.
- Pesan “Surel”/“Password” dinormalkan menjadi “Email”/“Kata sandi”. Nama demo diperbaiki menjadi sentence case, “Kantong tidur”, dan “Kompor portabel”. Nama produk nyata dari API tidak ditulis ulang.
- Warna varian demo yang tidak ditampilkan dan tidak punya sumber di API dikosongkan.
- Sukses masuk dapat digulir; pesan validasi lama membungkus teks dalam lebar yang tersedia. Wordmark Beranda tidak lagi memakai pemotongan ellipsis.
- Form pemulihan lama yang tidak punya layanan tidak lagi ditampilkan pada rutenya. Tidak ada tombol pemulihan baru. OTP tetap menyatakan belum terhubung dan tidak mengirim atau memverifikasi kode.

Kontras dari pengujian tema: teks pendukung pada putih **5,60:1**, pada panel **5,11:1**, pada permukaan nonaktif **4,53:1**; teks putih pada teal **8,83:1**. Pasangan status yang sudah ada berkisar **6,50:1–7,84:1**.

## Verifikasi

Perintah akhir:

```powershell
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
flutter run --no-pub -d emulator-5554 --no-resident
```

`flutter analyze`: **PASS**, `No issues found!` setelah rename.

`flutter test`: **FAIL**, **255 lulus, 2 gagal** dari 257 test. Dua kegagalan adalah test lama berikut; isi dan ekspektasinya tidak diubah:

| Test lama | Penyebab |
| --- | --- |
| `auth_stage5_test.dart`: `Login shows server credential message and a different connection failure with loading` | Mengharuskan teks “Surel atau kata sandi salah.”; tampilan kini memakai “Email atau kata sandi salah.” sesuai instruksi audit. |
| `auth_stage5_test.dart`: `Server email validation is placed on Email without list punctuation` | Mengharuskan “Surel sudah digunakan.”; kini menjadi “Email sudah digunakan.” |

**94 test baru lulus**: 24 kasus sesi/jaringan dan 70 kasus layout/fokus. Test lama yang perlu menyebut model hanya diperbarui import-nya pada langkah rename; tidak ada perubahan assertion agar test lulus.

Matriks layout memakai font aset yang sebenarnya, ukuran **360×640dp**, dan skala **1,0 / 1,3 / 2,0**. Semua 13 rute bernama diperiksa, ditambah navigasi utama, dialog profil, panduan, rincian pesanan, dan konfirmasi. Rincian mencakup lima status pesanan yang ada serta variasi pembayaran unpaid/review/partial/paid/expired dan bukti pending/approved/rejected. Konten digulir hingga bawah untuk memeriksa bagian yang tidak terlihat pada layar pertama.

Log lokal yang tidak dikomit berada di `.dart_tool/stage5b-analyze.log`, `.dart_tool/stage5b-final-tests.log`, dan `.dart_tool/stage5b-final-emulator.log`.

### Interaksi per elemen

PASS di tabel berikut berarti verifikasi otomatis atau pemeriksaan kode sebagaimana disebutkan pada kolom bukti, bukan klik manual emulator. Test lama tetap digunakan untuk alur yang sudah ada.

| Elemen | Hasil | Bukti |
| --- | --- | --- |
| Masuk dan Daftar akun baru pada layar awal | PASS | `widget_test.dart`: membuka layar tujuan dan Kembali. |
| Kolom Email dan Kata sandi | PASS | `session_offline_stage5b_test.dart`: isian tetap ada setelah timeout/offline/5xx. |
| Urutan fokus Email → Kata sandi | PASS | Test keyboard Tab pada 360×640, skala 2,0. |
| Ikon tampilkan/sembunyikan kata sandi | PASS | Test autentikasi yang sudah ada; tooltip dan target ikon diperiksa matriks layout. |
| Tombol Masuk | PASS | Loading dan login/retry diuji; login 401 tidak memicu kedaluwarsa sesi. |
| Coba lagi pada pemulihan sesi awal | PASS | Token dipertahankan saat offline, lalu akun dipulihkan setelah permintaan berhasil. |
| Kolom pendaftaran dan Buat akun | PASS | Tiga jenis gangguan diuji; isian tidak hilang dan retry menuju Masuk setelah sukses. |
| Beranda / Katalog / Pesanan / Profil | PASS | Semua destinasi diketuk pada ketiga skala dalam matriks layout. |
| Ikon keranjang dan badge | PASS | `theme_foundation_test.dart` dan test keranjang yang sudah ada. |
| Kolom pencarian | PASS | Test katalog dan responsivitas yang sudah ada. |
| Hapus pencarian | PASS kode | Callback `SearchField` mengosongkan query melalui state bersama; klik khusus elemen ini belum diuji. |
| Chip kategori | PASS kode | `ChoiceChip.onSelected` memanggil `setSelectedCategory`; klik khusus tiap chip belum diverifikasi manual. |
| Lihat alat pada banner / kartu produk | PASS | Test navigasi katalog/detail yang sudah ada. |
| Tombol Filter | PASS | `catalog_availability_widget_test.dart`. |
| Pilihan urutan | PASS kode | Opsi mengubah `_sort`, daftar memakai pembanding harga naik/turun; pemilihan tiap opsi belum diverifikasi manual. |
| Ambil / Kembali pada filter | PASS | Test filter tanggal dan permintaan ketersediaan yang sudah ada. |
| Toggle stok tersedia | PASS | Nonaktif tanpa tanggal, lalu memakai API setelah periode dipilih. |
| Ambil / Kembali pada detail | PASS | Test tanggal penuh, rentang tidak tersedia, dan retry kalender yang sudah ada. |
| Stepper jumlah | PASS | Test batas stok yang sudah ada; tooltip dan target 48dp diperiksa. |
| Pilihan foto produk | PASS | `cart_flow_test.dart` mengetuk tooltip “Pilih foto 2”. |
| Tambah ke keranjang | PASS | Test periode valid dan alur detail-ke-keranjang yang sudah ada. |
| Bayar penuh / DP 50% | PASS | Test keranjang; pilihan DP tetap ada setelah kegagalan checkout. |
| Ubah periode / jumlah item | PASS | Test keranjang dan konflik stok yang sudah ada. |
| Hapus alat / Batal | PASS | Test konfirmasi penghapusan yang sudah ada. |
| Lanjut ke pembayaran | PASS | Timeout/offline/5xx mempertahankan item dan kunci permintaan. |
| Kurangi jumlah / Ubah tanggal pada stok kurang | PASS | `cart_checkout_test.dart`, item lain tetap ada. |
| Bayar sekarang / Lihat pesanan saya / Kembali konfirmasi | PASS | Test konfirmasi yang sudah ada; tidak membuat pesanan ulang. |
| Tab Semua / Berlangsung / Selesai dan kartu pesanan | PASS | `order_stage4_test.dart`, ditambah matriks layout semua status yang dipakai. |
| Refresh daftar / rincian / info pengambilan | PASS | Test refresh, foreground, dan retry yang sudah ada. |
| Salin nomor rekening | PASS | Test clipboard dan umpan balik “Nomor disalin” yang sudah ada. |
| Pilih bukti / Ganti | PASS | Test pemilih file, nama file, pratinjau, tipe, dan ukuran yang sudah ada. |
| Kirim bukti / Coba lagi | PASS | Tiga gangguan jaringan diuji; file dan kunci permintaan tetap sama saat retry. |
| Ubah profil / Simpan perubahan / Coba lagi / Batal | PASS | Test baru timeout/offline/5xx; isian tetap ada dan retry dapat menyimpan. |
| Panduan dan ketentuan / Mengerti | PASS | Diketuk pada ketiga skala dalam matriks layout. |
| Keluar akun / Batal | PASS | Dialog dibuka dan dibatalkan pada ketiga skala; alur logout normal diuji oleh test yang sudah ada. |
| Kembali ke beranda pada sukses masuk | PASS kode | Callback membuka `InitScreen.routeName`; rute diperiksa dalam matriks dan kini dapat digulir. Klik khusus tombol lama ini belum diuji. |
| Seluruh elemen di emulator dengan Wi-Fi mati | FAIL | Kontrol jendela emulator ditolak; tidak dilakukan dan tidak diklaim sebagai lulus. |

### Aplikasi dan batas uji manual

Emulator `Pixel_4` berhasil dinyalakan dan terdeteksi sebagai `emulator-5554`, Android 17/API 37. Build APK berhasil, aplikasi dipasang, dan Flutter tersambung ke perangkat. Versi akhir setelah rename juga dibangun/dijalankan kembali.

Saat mencoba membaca jendela emulator dengan Computer Use, alat menjawab **“Computer Use was not approved to use qemu-system-x86_64”**. Tidak mencoba mengakali penolakan tersebut. Karena itu, klik manual seluruh elemen, pemadaman Wi-Fi emulator, pemeriksaan visual pemotongan teks, dan pemeriksaan TalkBack nyata **belum terverifikasi**. Tidak ada klaim pengujian langsung terhadap backend atau perubahan status dari panel admin pada tahap ini.

## Delivery Gate

| Item | Hasil dan bukti |
| --- | --- |
| Cakupan Flutter | PASS: tidak ada perubahan di `laravel/`, dependensi, kontrak API, atau aset. |
| Satu penanganan 401 | PASS: repositori menangani permintaan sesi biasa dan multipart. |
| Pengecualian login 401 | PASS: test login 401 tidak membersihkan sesi atau memicu navigasi kedaluwarsa. |
| 401 paralel | PASS: tiga permintaan berakhir 401, satu penghapusan token dan satu versi kedaluwarsa; satu layar Masuk tanpa halaman sebelumnya. |
| Pembersihan sesi dan keranjang | PASS: test memeriksa token, user, pesanan, keranjang, pesan, dan `canPop == false`. |
| Respons 401 lama | PASS: test tidak menghapus token sesi login baru. |
| 401 dengan isi rusak | PASS: HTML 401 tetap mengakhiri sesi; kegagalan penghapusan penyimpanan dapat dicoba ulang sebelum login. |
| Timeout terpusat | PASS: satu `.timeout` di transport; test permintaan yang tidak selesai benar-benar melewati tenggat. |
| Pemulihan jaringan | PASS: test timeout/offline/5xx untuk transport, katalog, ketersediaan, masuk, daftar, profil, checkout, dan unggah. |
| Data checkout/unggah | PASS: item, pilihan DP, file, dan kunci retry dipertahankan ketika gagal. |
| Bahasa dan istilah | PASS untuk teks aplikasi yang diaudit: Email, Kata sandi, sentence case; teks nama dari API dipertahankan. |
| Warna, radius, font | PASS: tidak ada literal warna/radius/ukuran font numerik di widget; warna status dan lapisan foto melalui extension tema, font melalui token/tema bersama. |
| Kontras | PASS: seluruh pasangan yang diuji ≥4,5:1; angka tertera di atas. |
| Identitas dan aset | PASS: foto/ikon/font yang sudah ada dipertahankan, tidak membuat aset baru. |
| Semantics dan target ikon | PASS otomatis: semua `IconButton` yang dirender pada matriks memiliki tooltip dan ukuran ≥48×48dp; fokus login diperiksa. |
| Layout 360×640 pada tiga skala | PASS otomatis: 69 kasus rute/dialog/status tanpa exception layout, ditambah satu pemeriksaan fokus. |
| Pemeriksaan visual dan pembaca layar nyata | FAIL: akses kontrol emulator ditolak, belum bisa memastikan seluruh pemotongan cat/label maupun TalkBack secara manual. |
| Menjalankan aplikasi | PASS: APK dibangun, dipasang, dan dijalankan di Android emulator. |
| Seluruh klik manual dan Wi-Fi mati | FAIL: belum dilakukan karena penolakan kontrol emulator. |
| Rename terpisah | PASS: tiga `git mv` dilakukan setelah commit perbaikan, kemudian import diperbarui langsung. |
| Analyze akhir | PASS: `No issues found!`. |
| Seluruh test | FAIL: 255 lulus, 2 assertion lama masih mengharuskan “Surel”; assertion tersebut tidak diubah. |

## File yang berubah

### Implementasi dan perbaikan audit

```text
lib/auth/api/api_auth_repository.dart
lib/auth/api/auth_api_service.dart
lib/auth/auth_controller.dart
lib/auth/auth_repository.dart
lib/components/form_error.dart
lib/components/product_card.dart
lib/components/rental_guide.dart
lib/components/shop_layout.dart
lib/constants.dart
lib/helper/global_state.dart
lib/helper/product_api_service.dart
lib/main.dart
lib/models/product.dart
lib/screens/auth/components/auth_field.dart
lib/screens/auth/components/auth_scaffold.dart
lib/screens/auth/components/auth_style.dart
lib/screens/auth/components/auth_submit_button.dart
lib/screens/complete_profile/complete_profile_screen.dart
lib/screens/details/components/product_description.dart
lib/screens/details/components/product_images.dart
lib/screens/forgot_password/forgot_password_screen.dart
lib/screens/home/components/categories.dart
lib/screens/home/components/home_header.dart
lib/screens/home/components/rental_banner.dart
lib/screens/home/components/search_field.dart
lib/screens/home/home_screen.dart
lib/screens/login_success/login_success_screen.dart
lib/screens/otp/components/otp_form.dart
lib/screens/otp/otp_screen.dart
lib/screens/products/products_screen.dart
lib/screens/profile/components/edit_profile_dialog.dart
lib/screens/profile/components/profile_menu.dart
lib/screens/profile/components/profile_pic.dart
lib/screens/profile/profile_screen.dart
lib/screens/sign_in/components/sign_form.dart
lib/screens/sign_up/components/sign_up_form.dart
lib/screens/splash/splash_screen.dart
lib/theme.dart
lib/theme_tokens.dart
test/layout_audit_stage5b_test.dart
test/session_offline_stage5b_test.dart
```

### Rename dan file tambahan yang hanya diperbarui import-nya

```text
lib/models/Cart.dart → lib/models/cart.dart
lib/models/Order.dart → lib/models/order.dart
lib/models/Product.dart → lib/models/product.dart
lib/components/order_status_badge.dart
lib/components/product_grid.dart
lib/helper/rental_repository.dart
lib/screens/cart/cart_screen.dart
lib/screens/cart/components/cart_card.dart
lib/screens/details/details_screen.dart
lib/screens/orders/order_confirmation_screen.dart
lib/screens/orders/order_detail_screen.dart
lib/screens/orders/order_history_screen.dart
test/cart_browser_test.dart
test/cart_checkout_test.dart
test/cart_flow_test.dart
test/cart_state_test.dart
test/catalog_availability_widget_test.dart
test/laravel_contract_test.dart
test/order_profile_flow_test.dart
test/order_stage4_test.dart
test/payment_flow_test.dart
test/rental_state_async_test.dart
test/shop_responsive_test.dart
test/theme_foundation_test.dart
test/widget_test.dart
```

File pada kelompok implementasi yang menggunakan model juga mendapat pembaruan import dalam langkah kedua. Laporan ini disimpan sebagai `docs/laporan-tahap-5b.md`.

## Temuan yang sengaja tidak diperbaiki dan tindak lanjut

1. Dua ekspektasi test lama “Surel” perlu keputusan pembaruan test terpisah; tidak diubah karena pengguna melarang mengubah test lama agar lulus.
2. Uji manual seluruh layar dengan Wi-Fi emulator mati, pemeriksaan visual pada tiga skala, dan TalkBack perlu dilanjutkan setelah akses kontrol emulator tersedia.
3. Rute lama `/complete_profile` masih memakai form lokal yang tidak menyimpan perubahan ke API; alur profil aktif memakai dialog Ubah profil. Tidak mengubah alur bisnis lama atau menyambungkannya ke backend pada tahap ini.
4. Komponen form pemulihan lama masih ada sebagai file yang tidak dipasang pada layar; tidak tersedia endpoint pemulihan dan tidak ditambahkan tombolnya.
5. OTP belum terhubung. Tidak membuat layanan atau mengklaim pengiriman kode.
6. Hapus akun, lupa kata sandi, kebijakan privasi, pembatalan otomatis, dan notifikasi tidak dikerjakan dalam Tahap 5b. Keputusan yang tertunda tetap berada di luar perubahan Flutter ini.
7. Perubahan hanya ada di clone Git yang disebut di awal, bukan disalin ke `C:\hehe\CAMPNESIA-main`, dan belum dipush ke GitHub.
