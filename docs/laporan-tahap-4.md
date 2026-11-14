# Laporan Tahap 4 CAMPNESIA

Tahap ini hanya mengubah Flutter untuk Pesanan saya, rincian pesanan, dan unggah bukti. Backend, database, kontrak API, aturan harga/pembayaran, Policy, dependency, dan aset tidak diubah. Provider/ChangeNotifier, named routes, package HTTP, ImagePicker, serta formatter dan tema yang ada dipertahankan.

## Hasil

| Pemeriksaan | Status | Bukti |
| --- | --- | --- |
| Seluruh tes Flutter | PASS | `flutter test --no-pub --reporter expanded`: 155 tes lulus, termasuk 28 tes baru. [Log](../.dart_tool/stage4-all-tests.log). |
| Status, pembayaran, dan unggah | PASS | Tes baru mencakup pemetaan, sembilan kombinasi pada text scale 1,3/2,0, izin kirim ulang, refresh, pengambilan, file, progres, retry, dan tenggat. |
| Analyze | FAIL exit 1 | Tiga info lama `file_names`: Cart.dart, Order.dart, Product.dart. Tidak ada error, warning, atau lint baru. [Log](../.dart_tool/stage4-analyze.log). |
| Format | PASS | Formatter Dart resmi dijalankan pada file yang diubah. |
| Menjalankan aplikasi | PASS kompilasi/server | `flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8095 --no-pub`. Halaman dan bootstrap HTTP 200. Source akhir dikompilasi ulang. |
| Endpoint backend lokal | FAIL runtime | Backend awalnya tidak berjalan. Setelah `artisan serve` dijalankan, GET `/api/v1/pickup-info` menjawab HTTP 500; log mencatat SQLSTATE[HY000] dan koneksi database ditolak. Tidak diperbaiki dengan perubahan backend. |
| Uji status melalui panel admin dan aplikasi nyata | FAIL verifikasi | Belum dilakukan: kendali Chrome sebelumnya tidak disetujui dan database backend lokal tidak dapat dihubungi. Tidak ada pesanan database yang diubah. Bukti status di bawah adalah WidgetTester dengan respons fixture, bukan uji panel admin. |
| Screenshot/console browser/perangkat nyata | FAIL verifikasi | Server web berhasil berjalan, tetapi tidak ada bukti klien browser terhubung atau klik manual. Tidak diklaim lolos. |

## Status dan kontrak yang digunakan

Backend yang diperiksa: Laravel 13.40.0, Filament 5.11.2, Sanctum 4.3.3. Sumber: `composer show --direct`, `app/Models/Order.php`, `app/Http/Resources/OrderResource.php`, `PaymentResource.php`, dan `app/Services/PaymentService.php`.

| Status backend | Padanan model Flutter |
| --- | --- |
| `pending` | `OrderStatus.pending` |
| `confirmed` | `OrderStatus.approved` |
| `ongoing` | `OrderStatus.rented` |
| `completed` | `OrderStatus.completed` |
| `cancelled` | `OrderStatus.cancelled` |

Label pelanggan menggunakan kombinasi status pembayaran dan bukti. Status pembayaran yang digunakan: `unpaid`, `review`, `partial`, `paid`, `expired`. Status bukti: `pending`, `approved`, `rejected`. Tidak ditambah status pesanan baru.

Pemetaan tampilan, dengan status akhir didahulukan:

| Pesanan | Pembayaran | Bukti terakhir | Badge/pesan dan aksi |
| --- | --- | --- | --- |
| `completed` | Apa pun | Apa pun | Selesai; ringkasan tanpa tindakan pembayaran. |
| `cancelled` | Apa pun | Apa pun | Dibatalkan; ringkasan tanpa tindakan pembayaran. |
| `ongoing` | Apa pun | Apa pun | Sedang disewa; tanggal kembali menonjol; tanpa unggah. |
| `pending` | `expired` | Apa pun | Batas pembayaran berakhir; perbarui status, tanpa mengklaim pembatalan otomatis. |
| `pending`/`confirmed` | `review` | `pending` | Menunggu verifikasi admin; tidak perlu mengirim ulang; tanpa unggah. |
| `pending`/`confirmed` | `unpaid`/`partial` | `rejected` | Bukti perlu diperbaiki; alasan dari review_note; pesanan belum dibatalkan. Kirim ulang hanya bila can_pay. |
| `pending`/`confirmed` | `partial` | `approved` | DP diterima; jumlah diterima dan sisa tercantum; pelunasan jika can_pay. |
| `confirmed` | `paid` | `approved` | Siap diambil; info pengambilan dari API. |
| `pending` | `paid` | `approved` | Pembayaran lunas; menunggu konfirmasi pengambilan, tidak dianggap siap hanya karena lunas. |
| `pending`/`confirmed` | `unpaid` | Belum ada | Menunggu pembayaran; transfer dan unggah jika can_pay. |

`can_pay` adalah izin dari server. UI juga menutup tindakan untuk status akhir, sedang disewa, diperiksa, lunas, atau kedaluwarsa. Bukti ditolak berbeda dari pesanan ditolak. `review_note` yang tidak tersedia diberi keterangan jujur, tanpa alasan rekaan.

Endpoint yang digunakan tetap:

- `GET /api/v1/orders` dan `GET /api/v1/orders/{id}` untuk daftar/rincian.
- `POST /api/v1/orders/{id}/payments`, multipart existing: amount, request_key, proof. Header autentikasi tetap mengikuti repository yang ada.
- `GET /api/v1/pickup-info`: pickup_address, operating_hours, pickup_notes, admin_contact. Flutter memakai client/base URL yang sama melalui repository, tanpa endpoint pengganti.

Flag simulasi banner memakai `bank.is_demo == true`; setiap baris riwayat memakai `payment.is_demo == true`, sesuai snapshot pembayaran tersebut. Tidak menebak flag dari nomor rekening, nama bank, build mode, atau teks lain.

## Perubahan perilaku

- Satu badge pada setiap kartu, memakai OrderStatusColors dari Tahap 1. Seluruh kartu memiliki InkWell menuju rincian; tidak perlu mengetuk tombol kecil saja.
- Tab Semua menampilkan seluruh pesanan pengguna. Berlangsung mengecualikan completed/cancelled dan pembayaran expired; Selesai tetap khusus completed, mempertahankan cakupan filter lama. Cancelled/expired tetap terlihat pada Semua. Setiap hasil kosong bertajuk “Belum ada pesanan”.
- RefreshIndicator memakai AlwaysScrollableScrollPhysics sehingga daftar pendek/kosong tetap dapat ditarik. Daftar dimuat ulang saat foreground dan setelah kembali dari rincian. Data tetap disaring berdasarkan pemilik.
- Pesan status dan tindakan mendahului ringkasan. Blok transfer memuat jumlah, bank, nomor salin, dan atas nama. Tombol kirim bukti berada pada bottomNavigationBar yang mendapat SafeArea dan dapat digulir pada layar pendek/teks besar.
- Saat diperiksa, pesan tidak perlu mengirim ulang muncul di bagian atas; tidak ada kontrol unggah. Angka sisa tagihan memakai ukuran teks isi pada ringkasan, bukan angka utama besar.
- Cara bayar selalu berupa teks pilihan tersimpan. Tidak ada pilihan bayar kedua di rincian.
- Siap diambil memuat API info pengambilan. Field kosong disembunyikan; bila hanya kontak ada, muncul “Hubungi admin untuk info pengambilan”. Seluruh field kosong menyembunyikan blok. Loading/error/retry disediakan. Refresh manual/foreground memuat ulang data pengambilan.
- Sedang disewa menonjolkan tanggal Kembali. Tidak dihitung keterlambatan atau denda di klien. API pesanan saat ini tidak menyediakan data denda yang dapat ditampilkan.
- Hitung mundur memakai formatter bersama, diperbarui setiap menit selama layar ada. Tenggat berasal dari payment_due_at. Ketika hitungan lewat, UI meminta refresh, tanpa mengganti status, menetapkan pembatalan, atau mencabut izin can_pay sendiri. Jam perangkat memengaruhi hitungan informasional; keputusan tetap dari API.
- Pemilihan file memeriksa batas 5×1024×1024 byte, ekstensi JPG/JPEG/PNG dan signature JPEG/PNG. Pesan ukuran dan tipe berbeda. Pemeriksaan backend tetap berlaku untuk validitas gambar sebenarnya.
- Nama file dinormalisasi agar jalur lokal Windows atau pemisah campuran tidak ikut ditampilkan/dikirim sebagai nama file. Nama, pratinjau kecil, dan tombol ganti muncul setelah memilih file. File lama tidak diganti jika pilihan baru gagal validasi.
- Tombol nonaktif tanpa file menjelaskan “Pilih bukti transfer dulu”. Selama pilih/muat/unggah, kontrol dinonaktifkan dengan teks tunggu. Refresh gagal mencegah pengiriman menggunakan snapshot lama sampai refresh berhasil.
- Callback progres menghitung byte multipart yang dibaca client. Pada BrowserClient http 1.6.0, seluruh body dibaca sebelum request jaringan dikirim. Karena itu persentase diberi label “Menyiapkan unggahan”, lalu indikator tanpa persentase dan “Mengunggah bukti. Menunggu konfirmasi…”. Angka 100% tidak diklaim sebagai data sudah diterima server.
- Berhasil unggah memperbarui pesanan dan menampilkan umpan balik. Gagal unggah mempertahankan file dan request_key; “Coba lagi” mengirim file yang sama. Mengganti file atau perubahan jumlah tagihan saat refresh membatalkan key lama. Callback progres yang terlambat tidak memperbarui layar setelah proses berakhir/dispose.
- Salin nomor rekening menampilkan “Nomor disalin”. Riwayat menggunakan badge Diperiksa/Diterima/Ditolak, formatter tanggal/WIB tanpa detik, catatan admin jika ada, dan label simulasi hanya dari flag pembayaran.

Motif identitas tetap foto alat dan aksen teal pada tindakan; Lato/Raleway/Montserrat serta ikon yang ada dipertahankan untuk hierarki dan pengenalan. Tidak ada dekorasi, warna hardcode baru, atau aset baru. ENERGY 2 / RHYTHM 2 / MOTION 1.

## Bukti per status dan elemen

Semua PASS pada tabel ini merupakan tes otomatis atau pemeriksaan source yang disebutkan, bukan perubahan status pada panel admin nyata.

| Elemen/skenario | Hasil |
| --- | --- |
| pending + unpaid | PASS widget: badge menunggu pembayaran, blok transfer dapat dijangkau sebelum ringkasan, tombol kirim nonaktif tanpa file. |
| pending + review + bukti pending | PASS widget: Menunggu verifikasi admin dan pesan tidak perlu mengirim ulang; tidak ada tombol kirim. |
| Bukti rejected | PASS widget: alasan admin tampil; can_pay false menyembunyikan kirim ulang, refresh ke can_pay true menampilkannya dengan syarat file. |
| confirmed + partial + approved | PASS widget: DP diterima; transfer memakai sisa; pembayaran diterima dan sisa ada pada ringkasan. |
| confirmed + paid + approved | PASS widget: Siap diambil; info dari endpoint pengambilan; tidak ada tombol kirim. |
| pending + paid | PASS pemetaan: Pembayaran lunas, tidak diberi label Siap diambil. |
| ongoing | PASS widget: Sedang disewa; Kembali menonjol; tanpa tindakan bayar. |
| completed dan cancelled | PASS widget dan pemetaan prioritas: ringkasan tanpa unggah meski data pembayaran/bukti lama mengandung status lain. |
| pending + expired | PASS widget: batas berakhir; tanpa unggah atau pembatalan pesanan rekaan. |
| Semua/Berlangsung/Selesai | PASS widget: filter mengubah hasil; seluruh tab kosong memakai Belum ada pesanan. |
| Seluruh kartu | PASS widget: mengetuk nama produk pada kartu membuka rincian. |
| Pull-to-refresh | PASS widget: menarik daftar kosong meningkatkan jumlah GET daftar. |
| Foreground | PASS widget: urutan lifecycle platform memicu GET daftar/rincian dan memuat ulang pengambilan. |
| Muat ulang dan Coba lagi | PASS widget: loading → error → retry → kosong/sukses untuk daftar dan rincian. |
| Info pengambilan | PASS widget: seluruh empat field tampil dari fixture; kontak saja memberi instruksi; kosong menyembunyikan blok; error dapat diulang; refresh mengambil catatan terbaru. |
| Salin nomor rekening | PASS widget: clipboard menerima nomor fixture persis, umpan balik Nomor disalin muncul. |
| Ikon | PASS pengukuran widget: IconButton pada rincian ber-tooltip dan ukuran lebar/tinggi minimal 48dp. |
| Pilih file dan pratinjau | PASS widget: file aset yang sudah ada dibaca sebagai fixture; nama success.png dan label pratinjau tampil, tanpa menyalin/mengubah aset. |
| Ganti file | PASS pemeriksaan source: memakai picker dan validasi yang sama; file/key baru hanya disimpan setelah validasi berhasil. Pembatalan picker mempertahankan pilihan. |
| Tipe dan ukuran | PASS unit: ekstensi salah, signature salah, dan lebih dari 5 MB ditolak dengan pesan spesifik; PNG/JPEG sesuai signature diterima untuk diteruskan ke validasi server. |
| Kirim/loading/progres | PASS widget: multipart dipanggil satu kali, persiapan selesai masuk indikator menunggu respons; kontrol kirim nonaktif. |
| Gagal unggah dan Coba lagi | PASS widget: HTTP 503 mempertahankan nama/pratinjau; retry memakai request_key sama, lalu sukses menjadi review dan menghapus pilihan file setelah berhasil. |
| Tenggat | PASS unit/widget: 23 jam, kurang dari 1 jam, dan tenggat lewat; hitungan lewat tidak mengarang status expired ketika respons tetap unpaid/can_pay true. |
| Riwayat pembayaran | PASS widget: tanggal dengan formatter WIB tanpa detik, badge status; flag false tidak menghasilkan label Pembayaran simulasi. Flag true pada banner diperiksa tes pembayaran regresi. |
| Teks besar | PASS: sembilan kombinasi pada 360×800dp dengan scale 1,3 dan 2,0 tanpa exception layout; regresi pembayaran enam kondisi pada 320×740dp dengan scale 1,0/2,0 lulus. |

Kontras dihitung oleh tes tema menggunakan luminansi relatif: menunggu pembayaran 7,84:1; diperiksa/sedang disewa 7,68:1; siap diambil/selesai 6,83:1; penolakan bukti 7,16:1; dibatalkan/expired 6,50:1. Teks abu-abu: putih 5,60:1, panel 5,11:1, latar nonaktif 4,53:1. Putih pada teal 8,83:1. Seluruhnya memenuhi 4,5:1. Banner simulasi memakai pasangan kuning menunggu pembayaran yang sama.

## Delivery gate Anti Slop

- Hard Gate: PASS source/tes untuk data jujur, tanpa aset rekaan, navigasi dan kontrol nyata (R-23/R-24/R-26), states (R-27), source diedit langsung (R-33), arah disetujui (R-37), label dan target ikon (R-39), serta kontras/layout pada viewport tes (R-25/R-03). Tidak ada klaim performa atau kredibilitas rekaan.
- R-35: FAIL verifikasi manual browser/panel admin; kompilasi dan interaksi WidgetTester lulus. R-32: verifikasi keyboard/focus pada browser nyata belum lengkap; kontrol Material dan focus theme yang sudah ada dipertahankan.
- Purpose-Gate: PASS pemeriksaan source; tidak menambah gradien, glow, ilustrasi, glass, panah dekoratif, shadow besar, atau animasi dekoratif. Ikon hanya refresh, upload, salin, peringatan dan state data dengan fungsi yang jelas.
- Liveliness: PASS komposisi source dan tes layout; dial 2/2/1, motif dipertahankan, badge menandai status, tindakan bayar menjadi fokus hanya bila diperlukan, tanggal kembali menjadi fokus saat disewa, jarak memisahkan tindakan dan ringkasan.
- Craftsmanship: PASS source/tes untuk token tema, radius kartu/kontrol, Bahasa Indonesia sentence case, format bersama dan konten API; verifikasi visual/perangkat/keyboard nyata belum selesai.

Konflik yang dinyatakan sebelum edit: R-21 tidak menambah toggle tema di luar lingkup. R-27 diterapkan pada proses data tahap ini. R-35 dan larangan skill menyerahkan laporan FAIL mengikuti instruksi pengguna yang lebih tinggi untuk melaporkan keterbatasan secara jujur. R-37 tidak ditanyakan ulang karena arah sudah disetujui.

## File berubah

- `lib/models/Order.dart`: prioritas label dan izin tampilan.
- `lib/models/pickup_info.dart` (baru): parsing field pengambilan tanpa data pengganti.
- `lib/components/order_status_badge.dart` (baru): badge bersama dari ThemeExtension.
- `lib/helper/display_format.dart`: hitung mundur bersama.
- `lib/helper/transfer_proof.dart` (baru): validasi tipe/ukuran bukti.
- `lib/helper/rental_repository.dart`: akses pengambilan dan callback progres internal.
- `lib/helper/global_state.dart`: delegasi pengambilan/progres sambil mempertahankan pemeriksaan sesi.
- `lib/auth/api/api_auth_repository.dart`: endpoint pengambilan existing dan penerusan progres.
- `lib/auth/api/auth_api_service.dart`: observasi stream multipart, tanpa mengubah body/header kontrak.
- `lib/screens/orders/order_history_screen.dart`: kartu, badge, tab dan refresh.
- `lib/screens/orders/order_detail_screen.dart`: susunan status, transfer, file, riwayat dan state proses.
- `lib/screens/orders/pickup_info_section.dart` (baru): state pengambilan.
- `test/payment_flow_test.dart`: menyesuaikan label dan posisi tombol kirim ulang yang diminta; validasi transport, nominal, dan keterbacaan tetap dipertahankan.
- `test/order_stage4_test.dart` (baru): 28 tes baru.
- `docs/laporan-tahap-4.md` (baru): laporan ini.

## Temuan dan keputusan tertunda

- Status pesanan Ditolak/Terlambat tidak dibuat, sesuai keputusan pengguna. Penolakan bukti tetap didukung. Token warna lama tidak berarti status backend baru.
- Data denda tidak tersedia dalam OrderResource. Fungsi perhitungan denda lama pada model tidak dipakai untuk membuat data atau status baru di tahap ini.
- Notifikasi push belum ada dalam cakupan implementasi ini.
- Backend menghitung paymentExpired untuk pending yang melewati tenggat, belum dibayar dan tidak ada bukti pending; aplikasi mengikuti payment_status/can_pay. Kebijakan pembatalan otomatis tidak diubah dan tidak diklaim ada.
- Koneksi database lokal ditolak; endpoint pengambilan 500. Konfigurasi, service database, schema, dan data operasional tidak diubah untuk memaksakan pengujian lulus.
- Klik manual panel admin/perangkat, perubahan status pesanan uji di database, screenshot, console browser dan pengujian keyboard browser belum terverifikasi.
- Progres byte stream tidak mengukur berapa byte sudah diterima jaringan/server, terutama pada BrowserClient yang membuffer body. UI menyatakan tahap persiapan dan menunggu konfirmasi, tanpa persentase jaringan rekaan atau paket tambahan.
- Tiga info penamaan file model tetap ada, sesuai batas lingkup.

Tahap 4 berhenti di sini. Tidak melanjutkan tahap berikutnya.
