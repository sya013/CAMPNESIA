# Laporan Tahap 1 Flutter CAMPNESIA

Lingkup: fondasi tema dan komponen pelanggan. Flutter 3.47.4, Dart 3.13.3; Provider/ChangeNotifier, named routes, dan package http dipertahankan. Backend, kontrak API, perhitungan sewa, dan aset tidak diubah.

## Hasil pemeriksaan

| Pemeriksaan | Hasil | Bukti |
| --- | --- | --- |
| `flutter test --no-pub --reporter expanded` | PASS | 103 tes lulus; `../.dart_tool/stage1-all-tests.log`. |
| `flutter analyze --no-pub` | FAIL exit 1 | Tidak ada error/warning; tiga info lama `file_names` untuk `Cart.dart`, `Order.dart`, `Product.dart`. `../.dart_tool/stage1-analyze.log`. |
| Format Dart | PASS | Formatter resmi pada daftar file yang berubah. |
| Aplikasi | PASS kompilasi/server | `flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8092 --no-pub`; HTTP 200, bootstrap Flutter tersedia. |
| Klik browser aktual dan console | FAIL verifikasi | Kendali Chrome sebelumnya tidak disetujui. Tidak ada klaim pemeriksaan visual atau console browser. |
| Text scale | PASS tes widget | Navigasi dan keranjang pada 320px, skala 1,3 dan 2,0. Tes lama juga mencakup autentikasi, detail, keranjang, profil, dan pesanan pada beragam ukuran serta skala 2,0. |
| Aset/backend | PASS proses | Tidak ada penulisan pada aset atau proyek Laravel dalam Tahap 1. |

Lulus tes widget bukan bukti bahwa semua kombinasi isi, perangkat, keyboard, atau screen reader sudah diperiksa secara manual.

## Tema dan keputusan

- ENERGY 2 / RHYTHM 2 / MOTION 1 mengikuti arahan pengguna.
- Motif: foto peralatan sebagai fokus dengan teal pada aksi utama, tanpa dekorasi baru.
- Lato untuk judul, Raleway untuk isi, Montserrat untuk rupiah dipertahankan agar hierarki lama tetap dikenali. Ikon Material/SVG yang ada dipertahankan untuk makna kontrolnya; aset tidak diedit.
- Satu tema dasar dipakai welcome, autentikasi, dan perdagangan. Pengecualian font Lato pada halaman masuk tetap bekerja dan diuji.
- ElevatedButton/FilledButton memakai teal `#234F65` dan putih, termasuk gaya normal, ditekan, fokus, dan nonaktif. State loading mengikuti operasi yang benar-benar berjalan, tanpa penundaan buatan.
- Aksi sekunder memakai teks netral. Lime dihapus dari token aksi dan garis keranjang.
- `CampnesiaLayout` menyediakan radius kartu 20dp, kontrol 12dp, unit jarak 4dp, dan padding halaman. Radius kartu/kontrol di widget memakai extension; chip filter tetap berbentuk pill. Geometri media dan viewport dipertahankan.
- Tipografi berasal dari TextTheme; warna merek terpusat di `theme_tokens.dart` dan ColorScheme. `OrderStatusColors` menyiapkan delapan pasangan status. Tidak ditambahkan status atau pemetaan bisnis baru.
- Beberapa jarak komposisi lama, seperti tinggi/ruang foto dan sela lokal, tetap berada pada widget; tahap ini tidak merombak seluruh komposisi layar.
- Kartu katalog dan kartu horizontal Beranda mengikuti tinggi isi agar teks besar tidak dipotong oleh tinggi tetap.
- `AppLoadingState`, `AppErrorState`, dan `AppEmptyState` tersedia sebagai komponen bersama. Belum dipasang ke seluruh layar, sesuai instruksi.
- Formatter bersama mencakup rupiah, tanggal, rentang tanggal, waktu WIB dan tanggal/waktu WIB. Riwayat serta batas bukti menggunakan formatter tersebut.
- `flutter_localizations` dari SDK Flutter ditambahkan untuk kalender dan label bawaan berbahasa Indonesia. Tidak ada paket pihak ketiga baru atau upgrade paket yang diminta.

## Kontras yang dihitung

Perhitungan memakai luminansi relatif sRGB melalui `Color.computeLuminance()`, lalu `(L terang + 0,05) / (L gelap + 0,05)`. Assertion minimal 4,5:1 berada di `test/theme_foundation_test.dart`.

| Status | Latar | Teks | Rasio | Hasil |
| --- | --- | --- | --- | --- |
| Menunggu pembayaran | `#FFF5DF` | `#70420A` | 7,84:1 | PASS |
| Diperiksa | `#EAF0F3` | `#234F65` | 7,68:1 | PASS |
| Siap diambil | `#E6F1EB` | `#205C3B` | 6,83:1 | PASS |
| Sedang disewa | `#EAF0F3` | `#234F65` | 7,68:1 | PASS |
| Terlambat | `#FFEDD8` | `#803C08` | 7,15:1 | PASS |
| Selesai | `#E6F1EB` | `#205C3B` | 6,83:1 | PASS |
| Ditolak | `#FFEDEA` | `#922B21` | 7,16:1 | PASS |
| Dibatalkan | `#F0F0F3` | `#505568` | 6,50:1 | PASS |

| Pasangan lain | Rasio | Hasil |
| --- | --- | --- |
| Putih pada teal `#234F65` | 8,83:1 | PASS |
| Abu-abu `#606780` pada putih | 5,60:1 | PASS |
| Abu-abu `#606780` pada panel `#F4F4F8` | 5,11:1 | PASS |
| Abu-abu `#606780` pada latar nonaktif `#E4E7F0` | 4,53:1 | PASS |

Rasio ini membuktikan pasangan token, bukan seluruh piksel teks di atas setiap foto. Scrim foto yang sudah ada dipertahankan; tidak ada pengukuran screenshot baru.

## Pemeriksaan per elemen

Seluruh PASS interaksi berikut berasal dari klik/tap Flutter WidgetTester, bukan klik browser aktual. Untuk kontrol lama tanpa pemanggil aktif, pemeriksaan dilakukan melalui kode.

| Elemen | Bukti dan hasil |
| --- | --- |
| Beranda | PASS: label terlihat, tap mengganti tab aktif pada skala 1,3/2,0. |
| Katalog | PASS: label terlihat, tap membuka katalog; pencarian/filter/sort tetap diuji. |
| Pesanan | PASS: label terlihat, tap membuka riwayat dan aksi rincian tetap bekerja. |
| Profil | PASS: label terlihat, tap membuka profil; ubah profil/keluar tetap diuji. |
| Keranjang di Beranda | PASS: badge membaca jumlah unit state dan tap membuka route keranjang. |
| Keranjang di Katalog | PASS: badge sama dan tap membuka route keranjang. |
| Keranjang di Detail | PASS: komponen sama dan tap membuka route keranjang. |
| Tombol kembali bawaan | PASS: kembali dari keranjang/rincian melalui BackButton setelah lokalisasi. |
| Filter katalog | PASS: membuka sheet, kategori dan urutan dapat dipilih, terapkan menutup sheet. |
| Ambil/Kembali | PASS: kalender Indonesia dapat diisi/dikonfirmasi; tanggal keranjang tetap sinkron. |
| Tambah/kurangi jumlah | PASS: perubahan jumlah memperbarui subtotal; tersedia teks alasan pada batas jumlah. |
| Tambah ke keranjang | PASS: tanggal wajib, jumlah/tanggal diteruskan, keranjang diperbarui. |
| Foto galeri | PASS: memilih thumbnail mengganti foto utama. |
| Tampilkan/sembunyikan kata sandi | PASS: masing-masing field bekerja independen. |
| Masuk/daftar | PASS: validasi, loading, error, dan session tetap diuji; label disesuaikan tanpa mengubah validasi bisnis. |
| Coba lagi komponen baru | PASS: memanggil callback, menonaktifkan selama pending, menampilkan loading, menangani kegagalan, dan dapat dicoba kembali hingga selesai. |
| Loading komponen baru | PASS: indikator dan label Semantics tersedia saat pending. |
| Kosong komponen baru | PASS: menampilkan judul/deskripsi yang diberikan, tanpa mengarang isi atau aksi. |
| Ikon di layar yang diuji | PASS: IconButton ber-tooltip dan ukuran render minimal 48×48dp pada pengujian baru. |
| Refresh pesanan, salin rekening, hapus pencarian | PASS kode: tooltip ada; ukuran mengikuti IconButtonTheme 48dp; callback lama dipertahankan. Belum diklik manual. |
| Tombol banner foto | PASS kode: label semantik berasal dari aksi nyata; target 92×52dp, radius kontrol dan warna aksi bersama; tujuan lama dipertahankan. |
| RoundedIconBtn, IconBtnWithCounter, SocalCard | PASS kode: kontrol asli IconButton, tooltip wajib, minimal mengikuti tema 48dp. Tidak ditemukan pemanggil aktif pada source. |
| OTP template | PASS kode: nomor contoh dan hitung mundur tanpa data dihapus; alasan belum terhubung terlihat; Lanjutkan/Kirim ulang nonaktif. Layanan OTP tidak dibuat. |

## Delivery Gate Anti Slop

- R-03/R-39 PASS terbatas tes/kode: target ikon 48dp, label, serta reflow pada ukuran/skala yang dicakup tes. Pemeriksaan manual belum tersedia.
- R-17/R-18/R-23/R-36/R-38 PASS proses: tidak membuat angka operasional, profil, testimoni atau aset baru. Badge memakai state aktual; nilai fixture hanya untuk tes.
- R-24/R-26 PASS untuk navigasi yang diuji: empat tab dan ketiga ikon keranjang memiliki tujuan nyata. Kontrol template tanpa layanan dicatat terpisah.
- R-25 PASS pasangan token: semua pasangan status dan teks abu-abu yang dihitung melampaui 4,5:1. Kontras foto aktual belum diverifikasi manual.
- R-27 mengikuti batas tahap: komponen bersama dibuat; pemasangan menyeluruh menunggu tahap layar masing-masing.
- R-33 PASS: edit source langsung memakai patch; tidak memakai skrip penggantian massal. Formatter resmi dipakai untuk format Dart.
- R-35 FAIL verifikasi browser: server berhasil berjalan dan interaksi diuji melalui WidgetTester; browser/console aktual tidak diperiksa.
- R-37/R-31 PASS arah/alasan: arah pengguna dan motif di atas menjadi acuan, mengalahkan DESIGN.md lama.
- R-21 tidak menambah pengalih tema di luar lingkup. R-05/R-11/R-20/R-29 mempertahankan struktur aplikasi dan identitas foto dengan satu warna aksi. Tidak ada dekorasi, animasi ornamental, atau salinan produk lain yang ditambahkan.
- R-01/R-04/R-06/R-07/R-08/R-09/R-10/R-12/R-13/R-14/R-19/R-22: tidak menambah teknik dekoratif; font/ikon/foto lama memiliki tujuan yang dijelaskan. Radius dan kartu berfungsi mengelompokkan isi.
- R-28/R-30/R-40: tidak membuat FAQ, klon, atau angka performa; tidak ada skor performa yang diklaim.
- C-1/C-3/C-5 PASS untuk perubahan ini: keputusan memiliki alasan dan isi tetap berasal dari data/fixture tes yang jelas. C-2/C-4 masih terbatas pada cakupan tes dan pemeriksaan kode, bukan seluruh perilaku browser.

## Temuan yang tidak diperbaiki

1. Tiga nama file model lama menghasilkan info analyzer. Tidak dipindahkan agar scope tema tidak meluas menjadi perubahan import model.
2. Klik browser, console, fokus keyboard dan pembacaan screen reader nyata belum diverifikasi; akses kendali Chrome sebelumnya tidak disetujui.
3. Lupa kata sandi, OTP dan beberapa layar template lama belum memiliki layanan lengkap. Tidak dibuat backend, route baru, atau janji pengiriman kode/email.
4. DESIGN.md lama masih menyebut lime. Arahan terbaru pengguna menjadi acuan implementasi; dokumen arah lama tidak dirombak pada tahap ini.
5. Warna varian dalam model Product.dart tetap merupakan data lama dan tidak diubah; tidak dipakai sebagai warna aksi baru.
6. Penggunaan endpoint ketersediaan dan pengiriman pilihan bayar baru dari Tahap 0 belum dihubungkan ke klien, karena bukan lingkup Tahap 1.

## Daftar file

61 file Dart berubah (54 source, 7 tes), ditambah pubspec.yaml, pubspec.lock, dan laporan ini. Folder ini tidak memiliki repositori Git; daftar mencakup file yang diedit langsung pada sesi Tahap 1, termasuk format pada file tersebut.

```text
pubspec.yaml
pubspec.lock
lib/constants.dart
lib/main.dart
lib/theme.dart
lib/theme_tokens.dart
lib/auth/demo/demo_auth_repository.dart
lib/components/cart_button.dart
lib/components/data_state.dart
lib/components/no_account_text.dart
lib/components/product_card.dart
lib/components/product_grid.dart
lib/components/rental_guide.dart
lib/components/rounded_icon_btn.dart
lib/components/shop_layout.dart
lib/components/socal_card.dart
lib/helper/display_format.dart
lib/screens/init_screen.dart
lib/screens/auth/components/auth_field.dart
lib/screens/auth/components/auth_scaffold.dart
lib/screens/auth/components/auth_style.dart
lib/screens/auth/components/auth_submit_button.dart
lib/screens/cart/cart_screen.dart
lib/screens/cart/components/cart_card.dart
lib/screens/cart/components/check_out_card.dart
lib/screens/complete_profile/complete_profile_screen.dart
lib/screens/complete_profile/components/complete_profile_form.dart
lib/screens/details/details_screen.dart
lib/screens/details/components/product_images.dart
lib/screens/details/components/rental_quantity_selector.dart
lib/screens/details/components/top_rounded_container.dart
lib/screens/forgot_password/forgot_password_screen.dart
lib/screens/forgot_password/components/forgot_pass_form.dart
lib/screens/home/home_screen.dart
lib/screens/home/components/categories.dart
lib/screens/home/components/home_header.dart
lib/screens/home/components/icon_btn_with_counter.dart
lib/screens/home/components/popular_product.dart
lib/screens/home/components/rental_banner.dart
lib/screens/home/components/search_field.dart
lib/screens/home/components/section_title.dart
lib/screens/login_success/login_success_screen.dart
lib/screens/orders/order_detail_screen.dart
lib/screens/orders/order_history_screen.dart
lib/screens/otp/otp_screen.dart
lib/screens/otp/components/otp_form.dart
lib/screens/products/products_screen.dart
lib/screens/profile/profile_screen.dart
lib/screens/profile/components/edit_profile_dialog.dart
lib/screens/profile/components/profile_menu.dart
lib/screens/profile/components/profile_pic.dart
lib/screens/sign_in/sign_in_screen.dart
lib/screens/sign_in/components/sign_form.dart
lib/screens/sign_up/components/sign_up_form.dart
lib/screens/splash/splash_screen.dart
lib/screens/splash/components/splash_content.dart
test/cart_browser_test.dart
test/cart_flow_test.dart
test/order_profile_flow_test.dart
test/register_api_widget_test.dart
test/shop_responsive_test.dart
test/theme_foundation_test.dart
test/widget_test.dart
docs/laporan-tahap-1.md
```

Tahap 1 dihentikan setelah pelaporan ini. Tidak ada pekerjaan Tahap 2 yang dimulai.
