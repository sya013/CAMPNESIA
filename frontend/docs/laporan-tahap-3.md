# Laporan Tahap 3 CAMPNESIA

Lingkup: keranjang, checkout, konfirmasi pesanan, dan penghapusan pilihan cara bayar dari rincian pesanan. Provider/ChangeNotifier, named routes, HTTP client, formatter, serta tema yang ada dipertahankan. Tidak ada paket, aset, kontrak API, aturan harga, skema database, Policy, atau kode backend yang diubah.

## Hasil pemeriksaan

| Pemeriksaan | Hasil | Bukti |
| --- | --- | --- |
| Seluruh tes Flutter | PASS | `flutter test --no-pub --reporter expanded`: 127 tes lulus. [Log](../.dart_tool/stage3-all-tests.log). |
| Tes checkout baru | PASS | Sembilan tes baru lulus, termasuk stok kurang, jaringan mati, ketuk ganda, hapus lalu batal, retry, perubahan cara bayar, navigasi, dan ukuran teks. [Log](../.dart_tool/stage3-checkout-tests.log). |
| Analyze | FAIL exit 1 | Tiga info lama `file_names` pada Cart.dart, Order.dart, Product.dart. Tidak ada error, warning, atau info baru. [Log](../.dart_tool/stage3-analyze.log). |
| Format | PASS | Formatter Dart resmi dijalankan pada file yang diubah. |
| Aplikasi dijalankan | PASS kompilasi/server | `flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8094 --no-pub`; source terakhir berhasil hot restart. Halaman dan bootstrap menjawab HTTP 200. |
| Klik browser, screenshot, console aktual | FAIL verifikasi | Kendali Chrome sebelumnya tidak disetujui. Server melaporkan `No client connected`. Tidak ada klaim pengujian manual browser atau perangkat nyata. Interaksi di bawah dijalankan melalui WidgetTester. |

## Perubahan

- Motif identitas: foto alat tetap menjadi fokus dan teal menandai aksi; font Lato, Raleway, Montserrat, dan ikon yang ada dipertahankan untuk hierarki serta pengenalan. ENERGY 2 / RHYTHM 2 / MOTION 1. Tidak ada dekorasi baru.
- Keranjang kosong memakai tombol utama “Pilih alat”, tanpa jumlah nol atau subjudul pengisi.
- Cara bayar hanya dipilih di keranjang. State pilihan ikut menentukan “Bayar sekarang” dan “Sisanya”, serta dikirim sebagai `payment_option` saat pembuatan pesanan.
- Sheet “Periksa rincian biaya” dihapus karena mengulang periode, formula biaya, dan total yang sudah tersedia pada kartu serta bar bawah.
- Bar bawah menjadi bagian layout Scaffold, bukan overlay daftar. Isi tetap dapat digulir dengan jarak bawah; bar juga dapat digulir pada layar pendek dan teks besar.
- “Ubah periode” dan “Hapus alat” dipisahkan secara vertikal. Penghapusan memerlukan konfirmasi. Swipe penghapusan tidak dipertahankan; aksi hapus menggunakan tombol berlabel dan dialog yang sama untuk semua ukuran layar.
- Ketersediaan minimum dimuat saat masuk dan setiap isi/jumlah/periode berubah. Respons lama diabaikan. Gagal memuat tidak dianggap sebagai stok nol. Item kosong atau jumlah melebihi tersedia diberi teks jelas dan checkout dinonaktifkan.
- Stepper dibatasi stok terbaru; pengguna tetap dapat menurunkan jumlah yang berlebih. Pemeriksaan ulang sementara menonaktifkan stepper dengan alasan. Loading, error dengan “Coba lagi”, dan kosong memakai komponen bersama.
- Checkout menonaktifkan tombol, pilihan bayar, dan kontrol item selama permintaan berjalan. Pengaman pada state juga mencegah pengajuan kedua sebelum respons pertama selesai.
- `request_key` yang sudah didukung backend dipakai sebagai idempotency key. Retry dengan isi sama mempertahankan kunci. Mengubah isi atau cara bayar membatalkan kunci lama. Tidak ditambahkan header kedua yang dapat bertentangan dengan body.
- HTTP 422 `stock_unavailable` dipetakan menjadi kegagalan bertipe dengan data produk, jumlah dan tanggal. Dialog menampilkan pesan server utuh serta tanggal masalah pertama. “Kurangi jumlah” membuka editor dengan batas baru; perubahan baru disimpan setelah “Simpan”. “Ubah tanggal” membuka editor periode item terkait. Stok nol menonaktifkan pengurangan dengan alasan. Item lain tetap utuh.
- Error koneksi dan error server memiliki pesan berbeda serta “Coba lagi”. Keduanya mempertahankan isi keranjang dan pilihan bayar.
- Keranjang hanya dikosongkan sesudah respons pesanan berhasil dipetakan dan diperiksa kepemilikan/sesinya. Konfirmasi menampilkan nomor, item/jumlah, periode, total, jumlah bayar, batas kirim bukti dari server, dan langkah berikutnya. Rekening simulasi tetap diberi peringatan jangan transfer uang.
- Konfirmasi menggantikan jalur checkout. “Bayar sekarang” membuka rincian pesanan; “Lihat pesanan saya” membuka daftar. Tombol kembali sistem dan ikon beranda menuju beranda dengan membersihkan rute sebelumnya. Tidak kembali ke keranjang kosong atau mengirim ulang pesanan.
- Rincian pesanan menampilkan pilihan tersimpan sebagai teks, tanpa kontrol memilih ulang. Sesudah DP diterima, jumlah pembayaran berikutnya memakai sisa tagihan. Pesanan lama tanpa `payment_option` diberi keterangan bahwa pilihan tidak tercatat; perilaku jumlah bayar penuh lama dipertahankan.
- Warna kartu keranjang dipetakan ke `ColorScheme.surfaceContainerLow` dari token panel yang sudah ada. Radius, tipografi, warna aksi, dan jarak menggunakan tema/token bersama.

## Kontrak backend yang dipakai

Kontrak Tahap 0 tidak ditempel pada prompt, sehingga diverifikasi langsung dari kode backend yang tersedia. Tidak dibuat endpoint atau field baru.

| Method dan path | Pemakaian |
| --- | --- |
| `GET /api/v1/products/{id}/availability?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` | Ketersediaan minimum dan harian per produk/periode; menggunakan service ketersediaan Flutter Tahap 2 yang sudah memvalidasi kelengkapan respons. |
| `POST /api/v1/orders` | Body existing: `request_key`, `payment_option` (`full`/`deposit_50`), `start_date`, `end_date`, `items` berisi `product_id` dan `quantity`. Autentikasi mengikuti repository Sanctum yang ada. |
| `GET /api/v1/orders` dan `GET /api/v1/orders/{id}` | Riwayat dan rincian melalui repository yang ada. |

Respons sukses memakai `data.order_number`, `items`, `start_date`, `end_date`, `total_price`, `paid_amount`, `minimum_payment`, `payment_option`, `payment_due_at`, `can_pay`, dan `bank`. Batas kirim bukti ditampilkan dari respons, tidak dihitung ulang di aplikasi. Jika batas tidak ada, aplikasi menyatakan belum tersedia.

Respons stok gagal memakai HTTP 422, `code: stock_unavailable`, pesan server, dan `data`: `product_id`, `product_name`, `requested_quantity`, `available_quantity`, `start_date`, `end_date`, `first_unavailable_date`. Respons tidak lengkap dianggap tidak dapat dibaca, tanpa mengarang stok atau tanggal pengganti.

Sumber aturan bayar: backend `app/Http/Requests/StoreOrderRequest.php` menerima kedua pilihan dan `request_key`; `app/Http/Resources/OrderResource.php:19` menyediakan minimum setengah total dibulatkan ke atas saat belum membayar; `app/Services/OrderStatusService.php:36` menolak penyerahan alat sebelum lunas. Tidak dibuat aturan batas pelunasan tambahan. Satu pengajuan tetap memakai satu periode untuk semua alat, sesuai pembatasan repository dan kontrak yang sudah ada.

## Interaksi per elemen

Semua PASS berikut adalah pengujian interaksi WidgetTester dengan fixture terisolasi, bukan transaksi database atau klik browser nyata.

| Elemen/skenario | Hasil dan bukti |
| --- | --- |
| “Pilih alat” pada kosong | PASS: tombol FilledButton aktif; tes alur keranjang membuka katalog dan detail. |
| “Bayar penuh” / “DP 50%” | PASS: pilihan state berubah, jumlah bayar dan baris sisanya mengikuti pilihan. Request sukses mengandung pilihan DP. |
| Tambah/kurangi jumlah | PASS: tes alur menghitung ulang subtotal/total; batas dari ketersediaan diteruskan ke stepper; tombol plus editor konflik nonaktif pada batas baru. |
| “Ubah periode” | PASS: editor menerima tanggal baru, subtotal dan total dihitung ulang, kemudian ketersediaan diperiksa ulang. |
| “Hapus alat”, “Batal”, “Hapus” | PASS: batal mempertahankan item; konfirmasi menghapus item dan menampilkan state kosong. |
| “Lanjut ke pembayaran”, stok cukup | PASS: satu request menghasilkan konfirmasi, nomor pesanan dan batas bukti dari respons tampil, keranjang kosong. |
| Ketuk ganda | PASS: dua ketukan sebelum pump menghasilkan satu POST; loading tampil, tombol nonaktif, keranjang tetap berisi sampai respons selesai. |
| Stok kurang 422 | PASS: pesan produk/jumlah/periode server tampil spesifik; tanggal masalah ditampilkan; tidak ada pesanan tersimpan pada fixture gagal. |
| “Kurangi jumlah”, “Simpan” | PASS: editor dibatasi jumlah server, item tidak langsung berubah ketika dialog dibuka, penyimpanan hanya mengubah item terkait; item lain identik. |
| Stok nol / “Ubah tanggal” | PASS: pengurangan nonaktif dengan alasan; tombol tanggal membuka DateRangePicker; tutup tidak menghapus item. |
| Jaringan mati / “Coba lagi” checkout | PASS: ClientException dipetakan menjadi pesan koneksi, keranjang dan DP utuh; retry memakai body dan key sama lalu berhasil. |
| Server 503 | PASS: tes alur sebelumnya mempertahankan keranjang, menampilkan pesan server bermasalah, dan retry memakai key sama. |
| Ubah cara bayar sesudah gagal | PASS: request berikutnya menggunakan key baru dan `deposit_50`. |
| Loading/error/kosong ketersediaan | PASS: request tertunda menampilkan indikator dan menonaktifkan checkout; error dapat diulang; respons nol ditandai tanpa menghapus item. |
| “Bayar sekarang” pada konfirmasi | PASS: membuka rincian dengan jumlah DP tersimpan, tanpa pilihan cara bayar kedua. |
| “Lihat pesanan saya” | PASS: membuka OrderHistoryScreen sesudah sukses. |
| Kembali sistem / ikon “Kembali ke beranda” | PASS: konfirmasi dan keranjang keluar dari tampilan, jumlah POST tidak bertambah. |
| Ukuran teks | PASS: tes baru 360×800dp pada 1,3 dan 2,0 tanpa exception layout; tes regresi keranjang 320×568, 844×390, 1024×600, 1440×900 pada 1,0 dan 2,0 lulus. |
| Tooltip/target ikon | PASS pemeriksaan kode/tema: ikon beranda ber-tooltip; stepper ber-tooltip; IconButtonTheme menetapkan target minimal 48dp. Tombol memakai target tema 48dp. |

Kontras dihitung oleh tes tema dengan luminansi relatif: putih pada teal **8,83:1**; teks abu-abu pada putih **5,60:1**, pada panel **5,11:1**, pada latar nonaktif **4,53:1**. Tidak ada warna status baru pada tahap ini.

## Delivery gate Anti Slop

- Hard Gate: PASS untuk sumber data jujur, tidak ada aset baru, kontrol dengan perilaku nyata, state data, kontras tema, dan edit source langsung. R-03 PASS pada viewport/scale tes. R-35 FAIL untuk verifikasi klik/console browser nyata; kompilasi dan interaksi WidgetTester telah lulus. R-32 belum terverifikasi menyeluruh melalui keyboard browser; kontrol Material dan tema focus yang ada dipertahankan.
- Purpose-Gate: PASS berdasarkan pemeriksaan source: tidak ditambah gradien, glow, glass, ilustrasi, panah dekoratif, shadow besar, atau animasi dekoratif. Foto mengidentifikasi alat; ikon radio, kalender, hapus, dan beranda menjelaskan tindakan.
- Liveliness: PASS pada komposisi source dan tes layout: dial tetap 2/2/1; foto/identitas alat menjadi fokus isi keranjang, jumlah bayar menjadi fokus bar, nomor pesanan dan jumlah tagihan menjadi fokus konfirmasi. Jarak memisahkan tindakan hapus, rincian item, dan pilihan bayar.
- Craftsmanship: PASS pada konsistensi token, radius kartu/kontrol, label Bahasa Indonesia, format bersama, serta tidak ada konten operasional rekaan. Pemeriksaan visual perangkat dan keyboard browser tetap belum selesai.

Konflik: R-21 tidak menambah toggle tema karena di luar Tahap 3. R-27 diterapkan pada keranjang dan proses availability/checkout. R-35 dan aturan Delivery Gate yang melarang laporan FAIL mengikuti instruksi pengguna yang lebih tinggi untuk melaporkan keterbatasan apa adanya; tidak diganti klaim PASS. R-37 memakai arah desain yang sudah disetujui tanpa bertanya ulang.

## File berubah

Source:

- `lib/theme.dart`
- `lib/auth/api/auth_api_service.dart`
- `lib/auth/api/api_auth_repository.dart`
- `lib/helper/global_state.dart`
- `lib/helper/rental_repository.dart`
- `lib/helper/stock_unavailable.dart` (baru)
- `lib/models/Order.dart`
- `lib/screens/cart/cart_screen.dart`
- `lib/screens/cart/components/cart_card.dart`
- `lib/screens/cart/components/check_out_card.dart`
- `lib/screens/cart/components/payment_choice.dart` (baru, dipindahkan dari rincian pesanan)
- `lib/screens/orders/order_confirmation_screen.dart` (baru)
- `lib/screens/orders/order_detail_screen.dart`

Tes dan laporan:

- `test/cart_checkout_test.dart` (baru)
- `test/cart_flow_test.dart`
- `test/cart_browser_test.dart`
- `test/laravel_contract_test.dart`
- `test/order_profile_flow_test.dart`
- `test/rental_state_async_test.dart`
- `docs/laporan-tahap-3.md` (baru)

Tes lama yang disesuaikan mengikuti perubahan UI yang diminta: sheet duplikat dihapus dan sukses checkout kini membuka konfirmasi sebelum rincian. Pemeriksaan harga, kuantitas, tanggal, kepemilikan, kegagalan, dan idempotensi tetap dipertahankan. Fake repository menyesuaikan parameter internal pilihan bayar. Fixture hanya digunakan dalam tes.

## Temuan yang tidak diperbaiki

- Tiga info penamaan file model lama tetap ada; penggantian nama seluruh referensi di luar lingkup Tahap 3.
- Belum ada bukti klik manual stok cukup/kurang, jaringan perangkat mati, ketuk ganda, dan hapus-batal pada browser/perangkat nyata. Skenario itu sudah lulus sebagai tes widget, dengan kegagalan koneksi disimulasikan pada HTTP client.
- Kontrak membatasi semua item pada satu periode; keranjang dengan periode berbeda tetap ditolak dengan pesan yang sudah ada. Tidak dibuat kontrak multi-periode.
- Keranjang dan request key mengikuti state memori yang sudah ada; persistensi lintas penutupan aplikasi tidak ditambahkan. Batas ini tidak mengubah perlindungan ketuk ganda dan retry dalam sesi.
- Kebijakan pembatalan otomatis dan hapus akun tetap di luar lingkup; tidak ada job, scheduler, atau endpoint backend yang dibuat.

Tahap 3 dihentikan di sini. Tidak melanjutkan tahap berikutnya.
