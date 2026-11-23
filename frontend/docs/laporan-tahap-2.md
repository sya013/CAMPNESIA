# Laporan Tahap 2 CAMPNESIA

Lingkup hanya Flutter: Beranda, Katalog, sheet filter, dan Detail peralatan. Provider/ChangeNotifier, named routes, serta package http yang ada dipertahankan. Tidak ada paket baru, aset baru, perubahan backend, kontrak API, harga, atau alur keranjang.

## Hasil

| Pemeriksaan | Status | Bukti |
| --- | --- | --- |
| Seluruh tes Flutter | PASS | `flutter test --no-pub --reporter expanded`: 118 tes lulus. Log: `../.dart_tool/stage2-all-tests.log`. |
| Tes baru | PASS | 15 tes API/UI ketersediaan, termasuk tanggal penuh, rentang melintasi tanggal penuh, batas jumlah, loading/error/kosong, retry dan respons terlambat. |
| Verifikasi terakhir Detail dan keranjang | PASS | 20 tes lulus setelah memastikan estimasi tetap membulatkan tarif harian seperti kode lama. Log: `../.dart_tool/stage2-final-ui-tests.log`. |
| Analyze | FAIL exit 1 | Tidak ada error atau warning; tersisa tiga info lama `file_names`: Cart.dart, Order.dart, Product.dart. Log: `../.dart_tool/stage2-analyze.log`. |
| Format | PASS | Formatter Dart resmi dijalankan hanya pada daftar file yang berubah. |
| Aplikasi lokal | PASS kompilasi/server | `flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8093 --no-pub`. HTTP 200 dan bootstrap Flutter tersedia. Source akhir berhasil dikompilasi ulang. |
| Backend lokal | PASS baca HTTP | Endpoint ketersediaan menjawab HTTP 200; permintaan dengan Origin aplikasi memperoleh `Access-Control-Allow-Origin: *`. Backend hanya dibaca. |
| Browser/console aktual | FAIL verifikasi | Kendali Chrome sebelumnya tidak disetujui. Server melaporkan tidak ada klien terhubung. Tidak ada klaim klik browser, pemeriksaan screenshot, atau console browser. |

## Perubahan dan alasan

- Motif tetap foto alat sebagai fokus dengan aksen teal pada aksi. Lato, Raleway, Montserrat, dan ikon yang ada dipertahankan untuk hierarki dan pengenalan. ENERGY 2 / RHYTHM 2 / MOTION 1.
- Banner lebih kecil dan seluruh slide berisi produk nyata dari state. Tombol berlabel “Lihat alat” membuka detail produk terkait. Tidak ada slide slogan, panah tanpa label, atau autoplay.
- Sapaan dan ajakan yang mengulang fungsi kolom pencarian dihapus. Dua kartu produk disusun berdampingan pada lebar normal ponsel; pada teks besar kartu dapat menjadi satu kolom.
- Kartu Beranda/Katalog memakai foto AspectRatio 4:3, harga di bawah nama, tinggi mengikuti isi, serta teks `Stok N unit` yang berasal dari produk. Tidak ada harga menutupi foto atau tinggi kartu tetap.
- Beranda dan Katalog memakai komponen loading/error/kosong bersama. Hasil pencarian/filter yang kosong memiliki aksi “Hapus filter”. Data yang gagal dimuat tidak dianggap sebagai stok nol.
- Katalog memiliki satu pintu filter. Sheet menyediakan Ambil/Kembali dan “Urutkan” dengan opsi yang diminta. Toggle stok tidak aktif tanpa periode dan menjelaskan “Pilih tanggal dulu”.
- Filter stok menggunakan parameter tanggal pada endpoint daftar produk. Ini memakai perhitungan ketersediaan backend Tahap 0 dan menghindari permintaan per produk.
- Detail memakai dua tombol tanggal selebar penuh. Tanggal penuh dimuat sebelum showDatePicker dan dipakai oleh selectableDayPredicate. Kembali tidak dapat mendahului Ambil.
- Karena showDatePicker versi terpasang tidak menyediakan callback perpindahan bulan, klien memuat endpoint bulanan untuk seluruh horizon sewa yang sudah berlaku, maksimal 13 bulan. Data disimpan dalam layar tersebut; setelah memilih rentang, endpoint harian selalu diperiksa kembali.
- Respons rentang diperiksa identitas produk, tanggal awal/akhir, urutan dan kelengkapan harinya, serta konsistensi jumlah minimum. Respons tidak lengkap/keliru tidak mengaktifkan pemesanan.
- Rentang yang mengandung hari penuh ditolak dengan tanggal masalah yang jelas. Periode valid menampilkan “Tersedia N unit pada tanggal ini”, membatasi stepper ke N, dan baru mengaktifkan estimasi serta tambah ke keranjang.
- Loading dan kegagalan kalender/rentang disertai alasan tombol nonaktif dan “Coba lagi”. Kalender yang seluruhnya penuh mempunyai state kosong yang jujur.
- Pembulatan tarif, durasi inklusif, metode addToCart, navigasi sesudah penambahan, dan seluruh alur keranjang tetap mengikuti implementasi lama. Shared stepper mendapat opsi enabled/alasan batas untuk Detail; default perilaku keranjang dipertahankan.

## Bukti viewport dan kontras

Pada fixture katalog yang sudah ada, viewport 360×800dp dengan text scale 1,0 menghasilkan:

| Elemen | Batas atas | Batas bawah | Hasil |
| --- | --- | --- | --- |
| Kartu produk pertama | 370dp | 614,5dp | PASS, seluruh kartu terlihat |
| Kartu produk kedua | 370dp | 594,5dp | PASS, seluruh kartu terlihat |
| Navigasi bawah | 720dp | 800dp | Tidak menutupi kedua kartu |

Angka ini berasal dari WidgetTester, bukan screenshot ponsel nyata. Data panjang dan ukuran teks lain tetap dapat menambah tinggi isi; teks tidak dipotong demi target viewport.

Tes Detail mencakup text scale 1,3 dan 2,0. Suite lama tetap menguji berbagai ukuran layar, autentikasi, galeri, keranjang, profil dan pesanan. Tema tidak mengganti palet: abu-abu `#606780` pada putih 5,60:1 dan panel `#F4F4F8` 5,11:1; putih pada teal `#234F65` 8,83:1. Assertion kontras dari Tahap 1 tetap lulus dalam suite penuh.

## Pemeriksaan per elemen

PASS interaksi berikut berarti tap/klik melalui Flutter WidgetTester. Tidak ada klik browser aktual.

| Elemen | Hasil dan bukti |
| --- | --- |
| Lihat alat pada banner | PASS: membuka DetailsScreen produk terkait. Label/tujuan nyata; kode tidak lagi memakai panah hias. |
| Kartu produk | PASS: membuka detail; harga berada di bawah nama dan stok seragam. Dua kartu utuh terbukti pada viewport uji. |
| Pencarian Katalog | PASS: hasil kosong ditampilkan tanpa data rekaan; Hapus filter memulihkan daftar. |
| Pintu Filter | PASS: hanya satu ikon tune dan satu tombol Filter di layar Katalog; sheet terbuka. |
| Kategori dan urutan | PASS: tes regresi kategori, pencarian dan harga terendah tetap lulus. |
| Ambil/Kembali di sheet | PASS: tanggal dipilih melalui kalender, ditampilkan pada tombol, dan diteruskan ke API. |
| Toggle Stok tersedia | PASS: callback null sebelum periode; setelah periode valid, memanggil API bertanggal dan memakai daftar hasil server. |
| Tampilkan alat | PASS: menutup sheet dan mempertahankan hasil filter. Nonaktif selama pemeriksaan, disertai teks bantu. |
| Hapus filter | PASS: menghapus pencarian/kategori/periode/filter stok dan mengabaikan respons permintaan lama yang baru selesai. |
| Loading Beranda/Katalog | PASS: indikator bersama terlihat ketika permintaan pending. |
| Error Beranda/Katalog | PASS: state error muncul; Coba lagi memuat data dan memulihkan kartu. |
| Kosong Beranda/Katalog | PASS: state tanpa data jujur; hasil filter kosong memiliki Hapus filter. |
| Ambil di Detail | PASS: menunggu data tanggal penuh; tanggal penuh tidak dapat dikonfirmasi oleh date picker. |
| Kembali di Detail | PASS: batas awal sama dengan Ambil; pemilihan kedua memicu pemeriksaan seluruh rentang. |
| Rentang melewati hari penuh | PASS: endpoint minimum nol menghasilkan pesan yang menyebut tanggal penuh; estimasi tidak tampil dan tambah tetap nonaktif. |
| Stepper | PASS: penambahan berhenti pada tersedia 2 unit pada fixture; tap tombol nonaktif tidak menambah jumlah. Diuji pada skala 1,3/2,0. Ikon tetap ber-tooltip dan mengikuti target tema 48dp. |
| Estimasi | PASS: hanya muncul setelah periode valid; jumlah dan durasi tetap sinkron dengan keranjang. |
| Tambah ke keranjang | PASS: nonaktif sebelum valid dengan alasan; sesudah valid menambahkan jumlah yang dipilih melalui metode lama. |
| Loading Detail | PASS: periode pending menampilkan indikator, tanpa estimasi dan tanpa izin menambah. |
| Coba lagi kalender/rentang | PASS: kegagalan masing-masing dapat dipulihkan tanpa menebak stok. |
| Kalender penuh seluruh horizon | PASS: tidak membuka picker dengan initialDate yang tidak valid; tampil state kosong dan retry dapat memuat kalender baru. |

## Kontrak Tahap 0 yang dipakai

Source backend dibaca karena pesan pengguna masih berisi placeholder laporan kontrak. Tidak ada kontrak baru yang dibuat.

| Method/path, awalan `/api/v1` | Pemakaian dan data |
| --- | --- |
| `GET /products/{id}/unavailable-dates?month=YYYY-MM` | Membaca `data.product_id`, `data.month`, `data.unavailable_dates` (tanggal ISO). |
| `GET /products/{id}/availability?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` | Membaca `product_id`, `start_date`, `end_date`, `minimum_available`, dan `days[{date,available}]`. |
| `GET /products?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD&page=N` | Filter stok tersedia sepanjang rentang; tetap mengikuti pagination Laravel. |

Ketiganya publik dan hanya baca. Rentang inklusif; Ambil minimal hari ini, Kembali minimal Ambil dan maksimal satu tahun dari hari ini. Pengamanan transaksi/idempotensi `POST /orders` Tahap 0 tetap menjadi pemeriksaan akhir stok saat pesanan dibuat; pemeriksaan Detail bukan reservasi stok.

## Delivery Gate dan batas pemeriksaan

- R-03/R-25/R-39 PASS terbatas tes/source: reflow dan target yang dicakup tes, token kontras lama, tooltip ikon, label tanggal dan alasan nonaktif.
- R-17/R-18/R-23/R-36/R-38 PASS proses: data produk/stok berasal dari state/API; nilai sintetis hanya berada pada fixture tes. Tidak ada aset, ulasan atau statistik rekaan baru.
- R-24/R-26/R-27 PASS tes/source: tujuan banner/kartu/filter nyata dan state loading/error/kosong terpasang pada lingkup tahap ini.
- R-33 PASS: edit langsung melalui patch source; tidak memakai skrip penggantian massal. Formatter resmi hanya untuk file yang berubah.
- R-35 FAIL verifikasi browser: aplikasi dikompilasi/disajikan, interaksi diuji melalui WidgetTester; browser dan console aktual belum diperiksa.
- R-37/R-31 PASS arah/alasan: motif foto, satu warna aksi, font dan ikon dipertahankan dengan alasan di atas. Tidak menambah pengalih tema di luar lingkup R-21.
- R-01/R-04/R-05/R-06/R-07/R-08/R-09/R-10/R-11/R-12/R-13/R-14/R-19/R-20/R-22/R-29/R-30: tidak menambah dekorasi; carousel manual seluruhnya produk; susunan kartu mengikuti isi dan kebutuhan sewa. Radius/warna/tipografi baru mengacu tema.
- R-28/R-40: tidak menambah FAQ atau klaim performa. Tidak ada angka performa yang dinyatakan telah diukur.
- C-1/C-3/C-5: keputusan dan isi memiliki sumber/alasan. C-2/C-4 dibuktikan dalam cakupan tes; tidak dinyatakan sebagai QA manual seluruh perangkat.

## Temuan yang tidak diperbaiki

1. Tiga info nama file model lama tetap ada; tidak dilakukan pemindahan model/import dalam tahap layar ini.
2. Browser/console, screen reader dan keyboard nyata belum diuji karena kendali Chrome sebelumnya tidak disetujui.
3. Ketersediaan dapat berubah setelah dibaca. Server Tahap 0 tetap memvalidasi stok ketika pesanan dibuat. Tidak dibuat reservasi sementara atau perubahan bisnis baru.
4. Kalender memerlukan maksimal 13 pembacaan bulanan sebelum pemilihan pertama. Tidak dibuat fallback stok lokal bila jaringan gagal; pengguna mendapat retry.
5. Penyuntingan tanggal dalam keranjang masih memakai alur lama; ini sengaja tidak diubah karena termasuk Tahap 3. Detail sudah memakai dua showDatePicker terpisah.
6. Pilihan bayar dan info pengambilan dari Tahap 0 tidak dihubungkan ke layar lain pada tahap ini.

## File berubah

```text
lib/components/product_card.dart
lib/helper/display_format.dart
lib/helper/global_state.dart
lib/helper/product_api_service.dart
lib/models/product_availability.dart
lib/screens/details/details_screen.dart
lib/screens/details/components/rental_quantity_selector.dart
lib/screens/home/home_screen.dart
lib/screens/home/components/home_header.dart
lib/screens/home/components/popular_product.dart
lib/screens/home/components/rental_banner.dart
lib/screens/products/products_screen.dart
test/availability_api_test.dart
test/cart_flow_test.dart
test/catalog_availability_widget_test.dart
test/shop_responsive_test.dart
test/widget_test.dart
docs/laporan-tahap-2.md
```

Tes lama diperbarui hanya pada fixture API baru dan ekspektasi UI yang sengaja berubah (kartu bukan horizontal, Hapus filter, tombol tambah sebelum periode valid). Assertion harga, jumlah, tanggal dan persistensi keranjang tetap dipertahankan.

Tahap 2 berhenti setelah laporan ini. Tidak ada pekerjaan Tahap 3 yang dimulai.
