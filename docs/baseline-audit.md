# Campnesia: audit baseline Flutter F + Laravel L

Tanggal: 22 November 2026, Asia/Jakarta. Tahap 2, audit statis.

## 1. Kesimpulan dan batas pembuktian

Campnesia menyediakan aplikasi penyewaan alat camping Flutter dengan katalog, keranjang lokal, pesanan, transfer manual, dan panel Laravel untuk operasional. Audit mengasumsikan demo UAS lokal oleh pelanggan dan admin dengan sedikit pengguna bersamaan. Reservasi stok dan nominal pembayaran tetap diperiksa karena dua permintaan dapat terjadi bersamaan meskipun demo lokal.

**Baseline F+L memiliki kontrak utama yang selaras secara statis, tetapi belum siap dinyatakan berhasil untuk demo.** Entry point Flutter memakai Laravel secara default, bukan backend Dart. Penghambat persiapan yang terverifikasi adalah dependency/environment Laravel kandidat yang belum tersedia dan launcher salinan yang masih menggunakan backend Dart lama. Ada celah sesi, checkout beberapa periode, pesanan tanpa pembayaran, serta produk berharga nol.

Makna bukti:

- **Terverifikasi statis:** dibaca langsung pada file kandidat atau diperiksa dengan hash/path. Ini membuktikan bentuk implementasi, bukan hasil eksekusi.
- **Inferensi alur:** akibat yang diturunkan dari cabang kode tertentu. Skenario pemicu dijelaskan; belum direproduksi dengan aplikasi.
- **Belum diverifikasi:** koneksi/isi/skema database, migration yang telah dijalankan, HTTP/CORS aktual, keberhasilan build/test, email, akses storage, dan tampilan visual.
- Status kontrak **cocok** hanya berarti pengirim dan penerima menggunakan bentuk yang kompatibel pada alur yang disebut. Tidak berarti fitur lulus pengujian runtime.

Audit tidak menjalankan Flutter, Dart application, Artisan, Composer scripts, test, migration, seeder, server, HTTP request, atau koneksi database. Tidak memasang dependency, mengambil kode G-F, menghubungi remote, atau mengubah konfigurasi. Satu file yang dibuat adalah laporan ini.

## 2. Identitas baseline dan integritas

Workspace: C:/hehe/campnesia/integration-workspace.

| Area | Basis | Bukti |
|---|---|---|
| frontend/ | F: C:/hehe/CAMPNESIA-main | Seluruh 379 file pada inventory/frontend-copied.json masih cocok SHA-256; tidak ada file salinan hilang |
| backend/ | L: C:/laragon/www/campnesia | Seluruh 392 file pada inventory/backend-copied.json masih cocok SHA-256; tidak ada file salinan hilang |
| legacy/dart-backend/ | Backend Dart G yang dipisahkan pada tahap 1 | Bukan backend aktif; tidak diintegrasikan atau dijalankan |
| Histori kandidat | integration/stage-1 pada 93723b6 | Laporan tahap 1 mempertahankan 89d58f4 dan 93723b6; tidak ada commit tahap 2 |
| Working tree G | 15 modified, 6 entri untracked | Ledger tahap 1 tetap merupakan inventaris, bukan daftar perubahan yang telah diaktifkan |

Ada empat file runtime Flutter tambahan dibanding manifest penyalinan tahap 1: .flutter-plugins-dependencies, .dart_tool/package_config.json, .dart_tool/package_graph.json, dan .dart_tool/version. Semuanya sudah ada pada awal audit ini; audit tidak membuatnya. Metadata menyebut Dart 3.13.3, Flutter 3.47.4, dan 98 package. rootUri package shop_app menunjuk frontend kandidat; tidak ditemukan referensi direktori F/L/G pada dua metadata konfigurasi tersebut. Metadata tersebut bukan bukti build/test berhasil.

backend/.env.example adalah tambahan yang dibuat tahap 1, dengan kredensial kosong. backend/.env dan backend/vendor/autoload.php tidak ada. backend/public/storage tidak ada. Sumber asli dan backup tidak ditulis selama audit; sumber .env tidak dibuka.

Pemeriksaan import/export/part lokal Dart pada frontend tidak menemukan target hilang atau ketidakcocokan kapitalisasi nama file. Semua literal path aset pada lib yang dapat diperiksa tanpa interpolasi tersedia. Delapan font aktif yang dideklarasikan pubspec tersedia; contoh TrajanPro berada dalam komentar, bukan aset wajib yang hilang.

## 3. Flutter

### 3.1 Struktur, startup, dan navigasi

- frontend/lib/main.dart:21–43 melakukan initialization AuthController sebelum AppSessionScope.
- main.dart:23–26 memilih ApiAuthRepository secara default. DemoAccount.enabled di auth/demo/demo_account.dart:5–8 hanya aktif bila CAMPNESIA_DEMO diberikan true secara eksplisit.
- main.dart:59–79 menyusun Provider untuk AuthController dan GlobalState. Produk dimuat dari API; pesanan dimuat setelah identitas sesi ditetapkan. GlobalState menghapus keranjang/pesanan saat ID pengguna berganti dan memakai versi sesi untuk menolak respons terlambat milik akun sebelumnya.
- routes.dart:21–49 memetakan halaman dan membungkus route privat dengan AuthGate. Route publik: splash, login, register, forgot password.
- screens/init_screen.dart:19–45 memakai empat tab: Beranda, Katalog, Pesanan, Profil. Keranjang dan detail produk memakai named routes; konfirmasi/detail pesanan juga dibuka melalui MaterialPageRoute.
- Route complete profile, OTP, dan login success masih terdaftar. Alur registrasi aktif di sign_up_form.dart:49–61 langsung kembali ke login; tidak boleh menganggap OTP/email verification aktif hanya karena layarnya tersedia.
- main.dart:105–122 membatasi lebar aplikasi menjadi maksimum 430 piksel. Cabang desktop lebih lebar pada beberapa halaman tidak otomatis terjangkau dari shell utama. Dampak visual perlu screenshot/pengujian viewport; audit ini tidak mengusulkan perubahan navigasi/Home.

Inventaris source: 92 file dalam lib, sekitar 8.567 baris; 20 file test utama dan 2 helper. Pemeriksaan mendalam berfokus pada entry point, seluruh model API, repository/transport, state keranjang, katalog/availability, checkout, pembayaran, order, profile/auth, dan routing. Seluruh tampilan dekoratif, animasi, dan pixel layout tidak direview baris demi baris.

### 3.2 Dependency

pubspec.yaml:21–55 mendeklarasikan Dart >=3.1.0 <4.0.0. pubspec.lock bagian sdks menetapkan kebutuhan hasil resolusi Dart >=3.13.0 <4.0.0 dan Flutter >=3.47.0.

| Dependency langsung | Versi pada lock |
|---|---|
| cupertino_icons | 1.0.9 |
| flutter_svg | 2.3.2 |
| provider | 6.1.5+1 |
| shared_preferences | 2.5.6 |
| http | 1.6.0 |
| flutter_secure_storage | 11.2.0 |
| image_picker | 1.2.4 |
| flutter_lints | 2.0.3 |
| flutter, flutter_localizations, flutter_test | Package SDK, versi lock 0.0.0 |

Lockfile dipertahankan. Tidak dilakukan pub get, analyze, build, atau validasi kecocokan dependency native pada mesin ini. Metadata package yang tersedia belum membuktikan seluruh plugin/native toolchain siap.

### 3.3 URL, auth, dan sesi

api_config.dart:4–28 menggunakan CAMPNESIA_API_BASE_URL dari compile-time Dart define. Tanpa override:

| Platform | URL default |
|---|---|
| Web | http://<host halaman>:8000/api/v1/ |
| Android | http://10.0.2.2:8000/api/v1/ |
| Desktop/platform lainnya | http://127.0.0.1:8000/api/v1/ |

URL harus absolut HTTP/HTTPS tanpa user-info, query, atau fragment; trailing slash dinormalisasi. Path /api/v1 tidak ditambahkan otomatis jika pengguna memberi override hanya origin. Port/path override yang salah tetap perlu dicegah melalui launcher/panduan.

ApiAuthRepository secara default memakai bearer, useCookies=false. Native menyimpan token melalui FlutterSecureStorage; web memakai MemorySessionTokenStore sehingga token tidak bertahan setelah reload. BrowserClient.withCredentials=false. Komentar mengenai HttpOnly cookie bukan perilaku auth web baseline ini.

Transport mengirim Accept JSON, Content-Type JSON untuk body biasa, Authorization bearer jika token tersedia, timeout 30 detik, pemetaan field errors 4xx, dan pesan generik untuk 5xx/network/format error. Multipart upload menghapus header JSON dan memakai field proof.

restoreSession menangani 401 dan menghapus token. Permintaan lain tidak memiliki callback invalidasi sesi terpusat. AuthController.initialize menganggap seluruh kegagalan restore sebagai user null, termasuk koneksi putus. Logout menunggu server berhasil sebelum membersihkan sesi lokal. Lihat BA-03 dan BA-10.

### 3.4 Model dan alur utama

| Model/layanan | Kondisi aktual |
|---|---|
| models/Product.dart:29–50 | Membaca id/name/description/price_per_day/stock/category/image_url/recommended_for; harga diubah ke double, dibulatkan ke integer Rupiah ketika masuk Cart |
| models/Cart.dart:11–54 | Selection immutable, ID berdasarkan produk+periode, minimal 1 unit, batas stok katalog, tanggal inklusif dengan aritmetika UTC, snapshot dailyRate |
| models/Order.dart:149–195 | Memakai integer id server sebagai string lokal, snapshot item, total_price server, payment fields; menerima lima status Laravel |
| models/auth_user.dart | id/name/email/phone. role/address dari resource Laravel tidak disimpan; UI profil hanya mengedit nama/telepon |
| ProductApiService | Semua halaman produk diambil sampai meta.last_page; filter pencarian/kategori biasa dilakukan di state lokal. Filter tanggal menggunakan API |
| GlobalState | Keranjang dalam memori, validasi overlap lokal, penjumlahan integer, DP ceil(total/2), request_key stabil selama isi keranjang tidak berubah |
| RentalRepository/PaymentRepository/PickupInfoRepository | Implementasinya ada pada ApiAuthRepository; tidak ada endpoint keranjang server dalam baseline |

Detail produk menggunakan objek katalog yang telah dimuat; tidak ada pemanggilan endpoint detail produk khusus dari Flutter. Kalender memuat unavailable-dates per bulan, lalu availability harian sebelum menambah selection. Keranjang memeriksa availability kembali; validasi akhir stok dan harga tetap dilakukan server.

Checkout menolak beberapa periode berbeda pada ApiAuthRepository:145–151. Untuk satu periode, kuantitas produk yang sama digabung dan hanya ID, quantity, tanggal, payment_option, request_key dikirim. Total/harga dari klien tidak dipercaya backend. Setelah berhasil, state menyimpan order server dan mengosongkan keranjang.

Rincian pesanan memuat ulang dari server saat dibuka/resume dan saat refresh manual. Timer satu menit hanya me-redraw deadline lokal, bukan polling server. History dimuat saat sesi masuk, refresh, resume, dan kembali dari detail; pindah tab saja bukan jaminan refresh. Perubahan admin perlu refresh pada alur demo.

Upload bukti menerima JPG/JPEG/PNG maksimum 5 MiB pada validasi Flutter; signature awal file juga diperiksa. Server melakukan validasi file sendiri. Retry memakai request_key dan nominal tagihan; status review/expired/paid mencegah pengiriman yang tidak tersedia. Tidak ada pembayaran gateway atau verifikasi transfer otomatis.

## 4. Laravel

### 4.1 Dependency, routing, dan auth

Versi berikut dibaca dari composer.lock, **bukan dependency yang sudah terpasang pada kandidat**:

| Package | Constraint composer.json | Lock |
|---|---|---|
| PHP | ^8.3 | Platform constraint ^8.3; executable tidak dijalankan |
| laravel/framework | ^13.17 | v13.40.0 |
| filament/filament | ~5.0 | v5.11.2 |
| laravel/sanctum | ^4.0 | v4.3.3 |
| laravel/tinker | ^3.0 | v3.0.2 |
| phpunit/phpunit | ^12.5.12 | 12.5.43 |
| laravel/boost | ^2.10 | v2.10.4 |
| laravel/pint | ^1.27 | v1.32.1 |
| fakerphp/faker; mockery/mockery | ^1.23; ^1.6 | v1.24.1; 1.6.15 |
| laravel/pail; laravel/pao; nunomaduro/collision | ^1.2.5; ^1.0.6; ^8.6 | v1.2.7; v1.1.5; v8.9.5 |

package.json memakai Vite ^8, Tailwind ^4, laravel-vite-plugin ^3.1, concurrently ^10.0.3, optional @laravel/multiplex ^0.4.1. Tidak ada package-lock.json pada backend kandidat. Versi JS terpasang belum diverifikasi.

bootstrap/app.php:9–14 mendaftarkan routes/api.php; file tersebut memakai prefix v1. Maka route yang diharapkan adalah /api/v1, sesuai konvensi routing bootstrap ini. Route collection efektif tidak di-boot; route:list tidak dijalankan karena vendor kandidat belum tersedia dan audit tidak menjalankan aplikasi.

API publik mencakup register/login, forgot/reset password, kategori/produk/availability, pickup-info. Grup auth:sanctum memuat logout, account deletion, user/profile, order, dan payment upload. Login/register dibatasi 5/menit; grup terautentikasi 60/menit; upload juga 10/menit. Password recovery memakai limiter IP khusus 5/menit.

AuthController membuat Sanctum token saat register dan login. UserResource tidak mengirim password/remember token. User model menggunakan hash password. Login mengecualikan anonymized_at. Logout menghapus currentAccessToken. sanctum.php:53 tidak memberikan expiration global; createToken tidak memberikan expiry eksplisit. Token tetap perlu penanganan pencabutan, walaupun tidak ada timeout token default.

Profile/update/order/payment memakai resource/request/service. Ownership order API dibatasi dengan relasi request user -> orders; bukan mengandalkan ID yang dikirim klien. Bukti transfer hanya dapat dibaca melalui route web ber-auth dengan role admin.

### 4.2 OrderService, stok, dan workflow pembayaran

OrderService.php:24–32 memvalidasi ulang payload, lalu menjalankan transaksi. User dikunci untuk mencegah order dari akun yang sudah dianonimkan; produk dikunci berurutan. request_key unik per pengguna, isi retry dicocokkan, dan transaksi memiliki retry untuk deadlock/unique collision. Harga dari produk server dan hari inklusif membentuk snapshot order_items serta total. Kegagalan salah satu produk membatalkan seluruh transaksi. Total dibatasi 9.000.000.000.000.000.

StockAvailability menghitung puncak reservasi per hari. Status pending/confirmed/ongoing menahan stok, dengan pengecualian pending yang deadline-nya lewat tanpa pembayaran pending/approved. Tanggal akhir termasuk periode reservasi. Hal ini cocok dengan perhitungan Cart dan OrderService.

Workflow aktual:

1. Order dibuat pending dengan deadline kirim bukti 24 jam.
2. Bukti disimpan privat; payment berstatus pending, order berstatus review pada resource.
3. Admin menerima bukti: payment approved, order confirmed, payment_due_at dihapus. DP menghasilkan partial; pelunasan menghasilkan paid.
4. Alat hanya dapat diserahkan setelah paid >= total_price. Status confirmed -> ongoing.
5. Pengembalian mengubah ongoing -> completed.
6. Pembatalan hanya dibolehkan tanpa pembayaran approved dan tanpa bukti yang menunggu review.
7. Penolakan bukti memerlukan alasan. Jika belum ada uang diterima, deadline baru 24 jam.

Pilihan full/deposit_50 disimpan. Namun batas minimum backend adalah 50% pada pembayaran pertama untuk kedua opsi; full bukan aturan wajib nominal penuh di PaymentService. Flutter normal mengirim nominal penuh ketika memilih full. Keputusan apakah opsi full harus dipaksakan server belum disepakati; ini perlu keputusan bisnis sebelum mengubah validasi.

PaymentService memakai transaksi dan kunci produk/order/payment serta unique key (order_id, request_key). Retry dengan nominal berbeda ditolak. Pada kegagalan transaksi setelah file tersimpan, file baru dibersihkan oleh service. Pemeriksaan ini adalah penelusuran statis, bukan uji atomisitas filesystem/DB.

Menu Pesanan hanya memiliki ViewAction untuk record. Perubahan status berada pada baris menu Pembayaran, termasuk Serahkan alat, Alat dikembalikan, dan Batalkan pesanan. Lihat BA-05 untuk order tanpa payment.

Tidak ada API workflow denda, timestamp pengambilan/pengembalian aktual, atau refund terintegrasi yang ditemukan pada model/migration/service inti ini. Field/kalkulator legacy di model Order Flutter tidak membuktikan fitur tersebut aktif. Jangan memasukkannya ke klaim demo tanpa keputusan dan implementasi terpisah.

### 4.3 AccountController dan PasswordResetController

- AccountController: password saat ini wajib, hanya customer, semua status reserving memblokir penghapusan, termasuk pending yang deadline-nya lewat tetapi belum dibatalkan. Keberhasilan menganonimkan identitas, mempertahankan histori, mencabut seluruh token, menghapus session DB dan reset token. Tidak melakukan hard delete order/user.
- PasswordResetController: request link memberikan pesan generik 202, broker expiry 60 menit, reset menggunakan token+email+password confirmed. Reset mencabut token/session dan menghasilkan pesan 200 atau invalid_reset_token 422. Kegagalan transport mail ditangkap agar akun tidak terungkap.
- Notifikasi membangun origin dari app.url, bukan Host request. GET /reset-password/{token} menampilkan form; POST /reset-password menyimpan password. Header no-store/no-referrer tersedia.
- MAIL_MAILER pada template kandidat adalah log. Email sungguhan belum tersedia sebagai bagian environment kandidat; link hanya akan dicatat bila konfigurasi ini kelak dipakai. Link dan log tersebut merupakan data sensitif yang tidak boleh masuk Git.
- Flutter baseline belum memanggil forgot/reset atau DELETE account.

## 5. Matriks kontrak Flutter ↔ Laravel

Semua path di bawah memakai prefix /api/v1 kecuali baris web reset. JSON memakai envelope data dari resource Laravel. Error validasi umumnya 422 dengan message/errors; auth ditolak 401; order asing dibatasi 404. Semua penilaian di tabel adalah statis.

| Fitur dan endpoint / method | Request Flutter | Validasi/otorisasi Laravel | Response Laravel | Parsing/perilaku Flutter | Status |
|---|---|---|---|---|---|
| Login POST /login | email trim/lowercase, password | email wajib valid; password string; optional device_name; hash diverifikasi; akun non-anonim | 200 data.user, data.token, token_type | _user membaca data.user; signIn wajib token non-kosong dan menyimpannya | cocok |
| Register POST /register | name, email, phone dinormalisasi, password, password_confirmation | name <=255; email unik <=255; password 8–128 confirmed; phone optional <=30; address optional | 201 data.user + token + token_type | User diparse; token diabaikan; navigasi kembali login | sebagian cocok: user cocok, lifecycle token berbeda |
| Profile GET /user | bearer tanpa body | auth:sanctum | data.id/name/email/phone/address/role | _user menyimpan empat field identitas, phone null menjadi string kosong | cocok untuk field yang dipakai |
| Profile PUT /profile | name dan phone | auth; sometimes name/email/phone/address; unique email; akun belum anonim | data user terbaru | updateProfile memeriksa ID sama dan memperbarui state | cocok; email/address tidak diedit oleh F |
| Logout POST /logout | bearer, tanpa body | auth:sanctum; revoke current token | 200 message | Body bukan sumber state; token lokal dibersihkan hanya jika request sukses | sebagian cocok: jalur sukses cocok, 401/offline tidak mengakhiri sesi |
| Katalog GET /products | page; optional start_date/end_date saat filter availability | category optional exists; status active/inactive; search <=100; per_page 1–100; pasangan tanggal valid | data[] ProductResource, links/meta.last_page | Seluruh page dibaca; Product.fromJson; image_url disusun ulang dari host API + /storage/image | cocok pada query yang dipakai |
| Detail GET /products/{id} | Tidak ada request khusus dari F; detail memakai Product katalog | Produk dan kategori aktif; numeric id | data ProductResource | Tidak ada parser/fetch detail tersendiri; parser produk tersedia | sebagian cocok: endpoint L belum dipakai F; freshness detail belum terjamin |
| Kategori GET /categories | Tidak dipanggil F | Publik, kategori aktif, paginate 50 | data[] category + meta | productCategories diturunkan dari nama kategori produk yang termuat | sebagian cocok; kategori kosong tidak tampil dan ID/slug kategori tidak disimpan |
| Availability GET /products/{id}/availability | start_date/end_date YYYY-MM-DD | start >= hari ini; end >= start dan <= hari ini +1 tahun; produk/kategori aktif | data.product_id/start_date/end_date/minimum_available/days[{date,available}] | Memeriksa ID, rentang, kelengkapan hari dan minimum | cocok |
| Kalender GET /products/{id}/unavailable-dates | month YYYY-MM, request setiap bulan rentang picker | month 2000-01 sampai sebelum 2100-01; produk aktif | data.product_id/month/unavailable_dates[] | Memeriksa ID/bulan/tanggal dan membentuk set DateTime | cocok |
| Keranjang | Tidak ada endpoint; state lokal | Tidak ada persistensi keranjang L | Tidak berlaku | Cart immutable, overlap lokal dan pemeriksaan availability; hilang saat restart/akun berganti | cocok sebagai desain lokal; bukan keranjang server |
| Checkout POST /orders | request_key 32 karakter hex, payment_option full/deposit_50, start/end, items[{product_id,quantity}] | bearer; key optional regex 16–80; 1–50 item; product distinct exists; qty 1–10000; tanggal; stok/aktif; harga server | 201 data OrderResource; stock_unavailable 422 berstruktur; key conflict 409 | Order.fromApi; StockUnavailableFailure; cart dikosongkan hanya setelah sukses | cocok untuk satu periode; sebagian cocok untuk kemampuan cart beberapa periode |
| Order list GET /orders?page=n | bearer, page 1 sampai last_page | Milik user; paginate 15 | data[] order + meta.last_page | Memuat seluruh halaman; memfilter userId kembali pada state | cocok; cancellation_reason tidak dipakai |
| Order detail GET /orders/{id} | bearer | Order milik user atau 404 | data order, item, bank, payments, computed payment fields | Order.fromApi; paid/partial/review/expired serta lima status utama | sebagian cocok: field cancellation_reason terbuang; field denda/aktual legacy tidak tersedia |
| Pembayaran POST /orders/{id}/payments | Multipart proof, amount integer, request_key; bearer; progress | Own order; JPG/JPEG/PNG image <=5120 KiB; amount >=1 lalu cek minimum/sisa; key regex; status/deadline/review | data order yang dimuat ulang; payment history tanpa proof_path | Order.fromApi; riwayat status dan alasan penolakan; retry key | cocok untuk order nominal positif dan jalur normal |
| Verifikasi pembayaran admin | Tidak ada request Flutter untuk verifikasi | Action Filament -> PaymentService.review, admin saja | State DB kemudian terlihat pada GET order | Flutter perlu refresh, bukan realtime/polling otomatis | cocok sebagai workflow admin terpisah; runtime belum diverifikasi |
| Pickup GET /pickup-info | Via ApiAuthRepository, tanpa body; bearer dapat ikut meski publik | Publik; business_settings id 1 | data.pickup_address/operating_hours/pickup_notes/admin_contact, boleh null | PickupInfo.fromJson; ditampilkan hanya jika order.isReady dan data tidak kosong | cocok; isi setting belum diverifikasi |
| Forgot POST /forgot-password | Tidak dikirim; form placeholder | email wajib valid <=255; limiter IP/broker | 202 message generik, 429 rate_limit_exceeded | Tidak ada metode repository atau submit request | tidak cocok: belum terintegrasi |
| Reset POST /reset-password | Tidak dikirim Flutter | email/token, password 8–128 confirmed | 200 message / 422 invalid_reset_token | Tidak ada parser/alur Flutter | tidak cocok di Flutter; jalur reset web L tersedia |
| Web GET /reset-password/{token}; POST /reset-password | Di luar Flutter, melalui link notifikasi | Form web; CSRF route web; ResetPasswordRequest | HTML form/pesan, no-store/no-referrer | Flutter belum membuka/memulai recovery | belum dapat diverifikasi runtime; kode web tersedia |
| Delete DELETE /account | Tidak ada UI/repository; transport F belum mendukung DELETE | bearer; password; customer; tidak ada active order; checks transaksi | 200 message; 403 forbidden, 409 active order, 422 invalid password | Tidak dipanggil; tidak ada mekanisme invalidasi setelah deletion | tidak cocok: belum terintegrasi |

Bukti kontrak: frontend/lib/auth/api/api_auth_repository.dart:43–207; auth_api_service.dart:22–98; helper/product_api_service.dart:23–166; models/{Product,Cart,Order}.dart; backend/routes/api.php:15–35; seluruh 10 API controller, 10 request, dan 6 resource pada backend/app/Http.

## 6. Temuan berprioritas

Tingkat BLOCKER berarti prasyarat demo yang belum tersedia atau jalur launcher yang tidak dapat memakai kandidat dengan benar. Hal ini dibedakan dari bug source yang sudah dibuktikan runtime. HIGH berarti kegagalan alur utama pada skenario kode tertentu; MEDIUM berarti kompatibilitas/konsistensi; LOW berarti dokumentasi/reproduksibilitas minor. Rekomendasi di bawah belum dilaksanakan.

### BA-01 | BLOCKER | Backend kandidat belum memiliki environment dan dependency runtime

- **File/lokasi:** backend/artisan:9–13; composer.json:37–68; backend/.env.example:4,12–18; backend/vendor/autoload.php dan backend/.env tidak ada.
- **Aktual/bukti:** Autoload yang diwajibkan artisan belum tersedia. Template bukan environment aktif; APP_KEY dan kredensial DB kosong. Generated assets Filament juga dikecualikan tahap 1.
- **Dampak:** Menjalankan backend/panel saat ini akan terhambat sebelum menguji integrasi. composer setup bukan langkah aman otomatis karena mencakup migration --force dan instalasi lain.
- **Rekomendasi:** Setelah persetujuan khusus environment, rencanakan install dari lock dengan review hooks, environment kandidat, key baru, database terpisah, dan asset publishing/build. Jangan memakai vendor/.env dari sumber untuk menyiasatinya.
- **Keputusan tim:** Ya, izin persiapan environment dan database kandidat. Belum ada bukti database tersebut tersedia.

### BA-02 | BLOCKER | Launcher lokal masih untuk Dart backend dan path lama

- **File/lokasi:** frontend/tool/start-local-api.ps1:2–33,45–54; run-local.ps1:7–10; prepare-android.ps1:43–54.
- **Aktual/bukti:** Launcher mencari frontend/backend yang tidak ada, mencoba Dart pub get dan bin/server.dart, mengecek port 8081. Android override eksplisit memakai 8081. run-local menyiapkan 8081 sementara api_config default memakai 8000.
- **Dampak:** Memakai launcher salinan tidak menjalankan backend Laravel kandidat; dapat gagal pada direktori yang tidak ada atau terhubung ke service lama pada 8081.
- **Rekomendasi:** Ganti jalur launcher pada tahap tersendiri menjadi frontend + sibling backend Laravel dan satu base URL /api/v1. Jangan menjalankan launcher arsip sekarang.
- **Keputusan tim:** Ya, pilih target demo Chrome/emulator/HP dan cara menjalankan server.

### BA-03 | HIGH | Token dicabut saat aplikasi terbuka dapat membuat logout macet

- **File/lokasi:** frontend/lib/auth/api/api_auth_repository.dart:89–101,203–206; auth_api_service.dart:54–71; auth_controller.dart:60–73; helper/global_state.dart:195–201.
- **Aktual/bukti:** Hanya restoreSession membersihkan 401. Order/profile/upload 401 menjadi pesan biasa. Logout harus sukses HTTP sebelum token/user dibersihkan.
- **Pemicu/dampak (inferensi):** Setelah reset password mencabut token, order gagal 401 tetapi UI masih signed in; menekan logout menerima 401 lagi sehingga state tidak dilepas. Offline restore juga menurunkan user menjadi guest tanpa membedakan sesi invalid dengan server tidak terjangkau.
- **Rekomendasi:** Tangani invalidasi 401 autentikasi secara terpusat, pisahkan error jaringan dari token tidak sah, dan tetapkan perilaku logout lokal/idempoten. Setelah disetujui, uji seluruh caller termasuk upload dan restore, bukan hanya login.
- **Keputusan tim:** Ya untuk perilaku offline dan perlindungan keranjang; perbaikan teknis 401 tetap harus menjaga akun terpisah.

### BA-04 | HIGH | Harga nol menghasilkan order tanpa jalur penyerahan

- **File/lokasi:** backend/app/Filament/Resources/Products/ProductResource.php:62; Services/OrderService.php:70–84; Http/Resources/OrderResource.php:19–23; Services/PaymentService.php:40–49; OrderStatusService.php:14–17; Resources/Payments/PaymentResource.php:90–105.
- **Aktual/bukti:** Harga 0 dibolehkan form produk. Total order dapat 0, resource menghitung paid ketika 0 >= 0 dan can_pay=false, tetapi status tetap pending. Pembayaran nominal positif ditolak karena sisa 0; pending tidak bisa langsung ongoing.
- **Dampak (inferensi):** Produk gratis membuat order terlihat lunas tetapi tidak dapat menyelesaikan alur rental normal dari panel.
- **Rekomendasi:** Pilih aturan terkecil: larang harga nol untuk katalog rental berbayar, atau tetapkan workflow order gratis secara eksplisit. Jangan menambahkan transisi sepihak.
- **Keputusan tim:** Ya, apakah produk gratis memang diizinkan.

### BA-05 | HIGH | Admin tidak dapat membatalkan langsung order yang belum memiliki payment

- **File/lokasi:** backend/app/Filament/Resources/Orders/OrderResource.php:121–123; Orders/Pages/ManageOrders.php:18–33; Payments/PaymentResource.php:102–105; Services/OrderStatusService.php:14–25; routes/console.php:8.
- **Aktual/bukti:** Aksi status/pembatalan ada pada baris Payment. Order tanpa bukti belum memiliki baris Payment; tabel Pesanan hanya ViewAction. Service membolehkan pending -> cancelled, tetapi tidak ada aksi panel untuk kasus ini.
- **Dampak (inferensi):** Admin tidak bisa membatalkan salah pengajuan sebelum bukti diunggah melalui UI yang tersedia. Pembatalan otomatis bergantung scheduler, deadline, dan grace period; ketersediaan scheduler belum diperiksa.
- **Rekomendasi:** Sediakan akses pembatalan berotorisasi dari halaman Pesanan dengan aturan service yang sama; pertahankan larangan membatalkan uang yang sudah diterima/review.
- **Keputusan tim:** Ya, lokasi aksi dan kebijakan pembatalan. Tidak perlu perubahan navigasi utama.

### BA-06 | HIGH | Keranjang mengizinkan periode berbeda yang baru ditolak saat checkout

- **File/lokasi:** frontend/lib/helper/global_state.dart:296–372; models/Cart.dart:42–45; screens/cart/cart_screen.dart:190–214; auth/api/api_auth_repository.dart:145–151.
- **Aktual/bukti:** Selection/cart/date edit mendukung periode per item. Tombol checkout menguji stok, bukan keseragaman periode. Repository menolak jika tanggal antar-item berbeda.
- **Dampak (inferensi):** Pengguna berhasil menyusun keranjang valid secara stok tetapi tidak bisa membuat satu order; pesan meminta penyamaan tanggal muncul terlambat.
- **Rekomendasi:** Pertahankan kontrak satu periode Laravel dan jelaskan/validasi aturan sebelum submit; jangan otomatis memecah order atau mengubah skema.
- **Keputusan tim:** Ya, UX periode bersama atau penanganan beberapa order perlu disepakati.

### BA-07 | MEDIUM | Forgot password tersedia di L tetapi F masih placeholder

- **File/lokasi:** frontend/lib/screens/forgot_password/forgot_password_screen.dart:27–32; components/forgot_pass_form.dart:41–70; sign_in/components/sign_form.dart:105–117; backend/routes/api.php:18–19; Notifications/ResetCustomerPassword.php:27–31.
- **Aktual/bukti:** Form hanya memvalidasi tanpa request; validator selalu return null. Login aktif tidak menampilkan link recovery. Laravel memiliki endpoint dan reset web, tetapi template memakai mail log.
- **Dampak:** Pengguna yang lupa sandi belum mempunyai alur pemulihan lewat aplikasi. Kode L saja tidak membuktikan email dapat diterima.
- **Rekomendasi:** Putuskan aktivasi recovery existing, integrasikan request generik/429, lalu verifikasi mail dan origin link di environment terpisah.
- **Keputusan tim:** Ya, termasuk cara demonstrasi email lokal. Tidak perlu mengambil G-F sekarang.

### BA-08 | MEDIUM | Delete account belum terhubung di Flutter

- **File/lokasi:** frontend/lib/auth/auth_repository.dart:36–53; auth/api/auth_api_service.dart:36–41; screens/profile/profile_screen.dart:63–105; backend/app/Http/Controllers/Api/V1/AccountController.php:16–37.
- **Aktual/bukti:** Tidak ada interface/metode/UI delete account; transport tidak menangani DELETE. Backend menyediakan anonymization dengan password dan blokir active order.
- **Dampak:** F tidak dapat menggunakan lifecycle account yang sudah tersedia pada L. Ini gap integrasi, bukan alasan menambah halaman tanpa persetujuan.
- **Rekomendasi:** Tentukan scope demo lebih dahulu; jika diaktifkan, lengkapi metode HTTP, konfirmasi password, 403/409/422, invalidasi token, dan state akun.
- **Keputusan tim:** Ya, aktivasi UI dan aturan account deletion.

### BA-09 | MEDIUM | Token hasil registrasi tidak digunakan atau dicabut oleh F

- **File/lokasi:** backend/app/Http/Controllers/Api/V1/AuthController.php:25; frontend/lib/auth/api/api_auth_repository.dart:105–112; sign_up_form.dart:49–61; backend/config/sanctum.php:53.
- **Aktual/bukti:** L membuat token saat register; F hanya mengambil user lalu kembali login. Token itu tidak disimpan dan tidak direvoke oleh client. Login berikutnya membuat token lain; logout hanya mencabut token login aktif.
- **Dampak:** Ada token server yang tidak dipakai dan bertahan tanpa expiry global. Tidak ditemukan bukti token bocor; ini masalah lifecycle dan akumulasi token.
- **Rekomendasi:** Sepakati registrasi otomatis masuk atau registrasi tanpa token untuk alur login terpisah; pertahankan kompatibilitas klien lain.
- **Keputusan tim:** Ya, pengalaman setelah registrasi dan kontrak respons.

### BA-10 | MEDIUM | Auth web memakai bearer memori dan reload memutus sesi

- **File/lokasi:** frontend/lib/auth/api/api_auth_repository.dart:26–30,181–197; session_token_store.dart:20–28; auth_http_client_web.dart:5; tests/api_auth_repository_test.dart:160–174.
- **Aktual/bukti:** Default web bukan cookie: token hanya dalam instance memori. Test bernama sesi web cookie menginjeksi useCookies=true dan mock, berbeda dari konfigurasi startup. Browser client default tidak mengirim credential cookie.
- **Dampak (inferensi):** Reload Chrome meminta login ulang; keranjang dalam memori juga hilang. Mengaktifkan useCookies=true begitu saja tidak menyediakan login cookie/CSRF Sanctum yang diperlukan.
- **Rekomendasi:** Untuk demo, tentukan ekspektasi reload dan beri test pada konfigurasi web default. Bila sesi persisten diperlukan, pilih desain auth terlebih dahulu; jangan menyimpan bearer di preferences sebagai jalan pintas.
- **Keputusan tim:** Ya, persistensi sesi web dan scope keamanan.

### BA-11 | MEDIUM | Alasan pembatalan server hilang di model pelanggan

- **File/lokasi:** backend/app/Http/Resources/OrderResource.php:21; app/Console/Commands/CancelUnpaidOrders.php:40; frontend/lib/models/Order.dart:149–195; screens/orders/order_detail_screen.dart:219–220.
- **Aktual/bukti:** L mengirim cancellation_reason; F tidak menyimpan/memetakannya. Pesan detail langsung kosong untuk closed order.
- **Dampak:** Pesanan otomatis dibatalkan tampil sebagai Dibatalkan tanpa alasan yang sudah diberikan backend.
- **Rekomendasi:** Tambahkan pemetaan nullable dan tampilkan alasan pada halaman existing jika disetujui; uji data lama tanpa field.
- **Keputusan tim:** Tidak untuk konsep fitur; persetujuan perubahan kode/UI tetap diperlukan.

### BA-12 | MEDIUM | Harga keranjang dapat berbeda dari order server tanpa pemberitahuan khusus

- **File/lokasi:** frontend/lib/models/Cart.dart:19,45,54; helper/global_state.dart:217–245,273–289; backend/app/Services/OrderService.php:70–81.
- **Aktual/bukti:** Cart menyimpan snapshot harga ketika dipilih. Submit memvalidasi selection/stok lokal tetapi tidak membandingkan ulang harga. Server benar-benar menggunakan harga produk terkini; konfirmasi kemudian menampilkan total baru.
- **Pemicu/dampak (inferensi):** Admin mengganti harga setelah alat masuk keranjang: angka checkout lama dapat berubah pada konfirmasi tanpa penjelasan perubahan harga.
- **Rekomendasi:** Pertahankan server sebagai sumber harga; sebelum commit order, sepakati cara menyegarkan/menjelaskan estimasi dan perubahan harga tanpa mempercayai total dari client.
- **Keputusan tim:** Ya, kapan harga dianggap final. Ini bukan bukti total server salah.

### BA-13 | MEDIUM | Foto publik memerlukan storage link dan strategi distribusi

- **File/lokasi:** backend/config/filesystems.php:41–45,76–78; frontend/lib/helper/product_api_service.dart:74–82; backend/.gitignore:50–52; .gitignore root bagian storage.
- **Aktual/bukti:** Ada 106 file foto products lokal; public/storage belum dibuat sesuai pengamanan tahap 1. File foto storage/app/public/products juga diabaikan Git.
- **Dampak (inferensi):** Melayani kandidat dengan route default tanpa link/proxy /storage menghasilkan foto tidak tersedia. Commit source saja nantinya tidak membawa foto ini ke laptop anggota tim.
- **Rekomendasi:** Setelah persetujuan environment, buat link hanya ke storage kandidat atau mekanisme serving yang disepakati. Tentukan paket aset/import lokal yang dapat direproduksi; jangan membuka storage privat.
- **Keputusan tim:** Ya untuk distribusi aset dan persiapan link. Kondisi sekarang merupakan hasil pemisahan tahap 1, bukan kerusakan file.

### BA-14 | MEDIUM | Pengujian menulis DB dan isolasi belum dibuktikan pada server nyata

- **File/lokasi:** backend/phpunit.xml:26–32; tests/TestCase.php:11–18; tests/Feature/ConcurrentApiOrderTest.php:15,28–36; tests/Integration/ConcurrentOrderTest.php:13,19–43; tests/Fixtures/concurrent-*.php:10–12.
- **Aktual/bukti:** Database testing dan DB_URL dipaksa; TestCase memeriksa driver mysql dan nama campnesia_testing. Worker juga memiliki guard. Konfigurasi test memakai akun root, dan guard tidak memeriksa hak akses akun maupun identitas instance MySQL aktual. Test refresh/migrations dapat menghapus/membangun tabel testing.
- **Dampak bersyarat:** Menggunakan instance yang salah dengan nama database yang sama atau mengubah guard/konfigurasi secara sembrono dapat merusak data pada database tujuan. Konfigurasi saat ini justru menolak default database bernama lain; tidak ditemukan bukti test saat ini menunjuk campnesia demo.
- **Rekomendasi:** Verifikasi koneksi efektif dan akun hanya berizin pada DB testing, tanpa data demo. Periksa worker/cached config dan jangan menjalankan fixture manual memakai environment demo. Install atau membuat DB memerlukan persetujuan terpisah.
- **Keputusan tim:** Ya, database/akun testing. Belum ada test dijalankan.

### BA-15 | MEDIUM | Jalur HP fisik HTTP dibatasi host debug dan launcher port lama

- **File/lokasi:** frontend/android/app/src/debug/res/xml/auth_network_security.xml:3–8; debug/AndroidManifest.xml:7; tool/prepare-android.ps1:44–54; lib/config/api_config.dart:9–14.
- **Aktual/bukti:** Debug mengizinkan cleartext untuk localhost, 127.0.0.1, emulator, dan satu IP LAN hardcoded. Host LAN baru tidak otomatis diizinkan; default Android 10.0.2.2 adalah alamat emulator. Launcher ADB meneruskan 8081.
- **Dampak bersyarat:** API_URL ke IP laptop berbeda bisa diblokir pada HP; memakai default emulator di HP juga tidak mengarah ke laptop. Release tidak menggunakan override debug tersebut.
- **Rekomendasi:** Pilih demo Chrome/emulator atau ADB reverse Laravel port 8000; jika LAN diperlukan, setujui host/HTTPS dan konfigurasi debug terbatas.
- **Keputusan tim:** Ya, perangkat dan jaringan demo. Tidak ada konfigurasi jaringan yang diubah.

### BA-16 | MEDIUM | Minimum SDK deklarasi lebih rendah daripada lockfile

- **File/lokasi:** frontend/pubspec.yaml:21–22; pubspec.lock bagian sdks.
- **Aktual/bukti:** Manifest menerima Dart 3.1, sedangkan lock membutuhkan Dart >=3.13 dan Flutter >=3.47.
- **Dampak bersyarat:** Anggota tim dengan SDK yang memenuhi pubspec tetapi terlalu lama untuk lock tidak dapat mereproduksi resolusi yang sama.
- **Rekomendasi:** Dokumentasikan SDK baseline dan selaraskan deklarasi minimum jika disetujui, tanpa upgrade dependency.
- **Keputusan tim:** Ya untuk versi SDK tim; kompatibilitas runtime belum diuji.

### BA-17 | LOW | Dokumentasi salinan masih menunjuk sumber/backend lama

- **File/lokasi:** frontend/docs/local-auth.md:19–33,69–98; frontend/docs/auth-integration-audit.md:7,84–87; frontend/docs/demo-auth.md:47; frontend/README.md:3; backend/docs/CAMPNESIA.md:3,20.
- **Aktual/bukti:** Ada instruksi Dart 8081, path absolut sumber asli, dan pernyataan demo default non-release yang bertentangan dengan DemoAccount.defaultValue=false. README/dokumen integrasi lain sudah menyebut Laravel 8000.
- **Dampak:** Anggota tim bisa menjalankan folder sumber atau launcher yang keliru. Path sumber yang ditemukan pada area ini merupakan dokumentasi/arsip, bukan base URL runtime utama.
- **Rekomendasi:** Tentukan panduan kandidat sebagai acuan, tandai arsip lama, lalu perbarui instruksi pada tahap dokumentasi yang disetujui. Jangan mengeksekusi contoh dari dokumen lama.
- **Keputusan tim:** Tidak untuk koreksi fakta; belum dilakukan karena audit hanya menulis laporan.

### BA-18 | LOW | Dependency build JS belum mempunyai lockfile kandidat

- **File/lokasi:** backend/package.json:9–17; backend/package-lock.json tidak tersedia.
- **Aktual/bukti:** Ada constraint versi, tanpa lockfile npm yang teridentifikasi pada backend kandidat. node_modules juga tidak disalin.
- **Dampak bersyarat:** Install berikutnya dapat memperoleh versi JS berbeda antaranggota tim dan menghasilkan hasil build panel yang berbeda.
- **Rekomendasi:** Setelah persetujuan instalasi, tentukan package manager dan lockfile yang dipakai tim; jangan melakukan npm install/update pada audit.
- **Keputusan tim:** Ya, aturan instalasi/reproduksibilitas.

## 7. Konfigurasi, Git, dan keamanan

### 7.1 Batas file rahasia

Root .gitignore, frontend/.gitignore, dan backend/.gitignore mengecualikan .env, variasi .env, credential files, private keys, dependency, cache/build, serta runtime storage. .env.example dikecualikan dari aturan pengabaian secara sengaja. Pemeriksaan check-ignore menunjukkan .env dan payment-proofs diabaikan; template .env.example mendapat pola pengecualian. Output verbose Git dengan pola ! berarti diizinkan, bukan file rahasia diabaikan.

Tidak ada .env asli pada kandidat yang diinventarisasi; tidak ada nama .env rahasia pada index Git dasar. Pemindaian signature private key dan beberapa format service token pada file teks frontend/backend tidak menemukan kecocokan. Ini **bukan sertifikasi bahwa seluruh histori/biner bebas secret**: tidak dilakukan secret-scanner lengkap atas semua objek Git, OCR gambar, atau pemeriksaan kredensial nyata. Nilai dummy demo/test tidak dilaporkan ulang.

File tracked pada index dasar tidak otomatis terlindungi oleh .gitignore jika kelak diubah. Kandidat belum di-stage sesuai tahap 1. Sebelum commit/push pada tahap mendatang harus ada pemeriksaan staged diff dan sejarah secret, dengan izin terpisah. Tidak ada staging/commit/push pada audit.

### 7.2 Storage dan upload

| Jenis | Penyimpanan/kontrol | Kondisi audit |
|---|---|---|
| Foto produk | public disk -> storage/app/public/products; API image/image_url | 106 file tersedia lokal, diabaikan Git, link public/storage belum ada |
| Bukti pembayaran | local disk -> storage/app/private/payment-proofs | Tidak disalin; path tidak dikirim PaymentResource |
| Baca bukti | GET /admin/payment-proofs/{payment}; auth session + pemeriksaan role admin | Response private/no-store dan nosniff; akses nyata belum diuji |
| Upload Flutter | JPG/JPEG/PNG, maksimal 5 MiB, filename basename dan signature awal | Validasi UX saja, bukan pengganti validasi server |
| Upload Laravel | file + image + mimes + max:5120, owner order, throttle | Config PHP upload_max_filesize/post_max_size tidak diperiksa, jadi ukuran efektif belum diketahui |
| Session/log/cache | File atau array sesuai environment/template/testing | Tidak dipublikasikan; token reset pada mail log perlu dijaga |

Tidak ditemukan link kandidat menuju source/backup pada validasi tahap 1; audit tidak membuat link. Pengaturan FILESYSTEM_DISK tidak mengubah disk eksplisit payment proof (local) atau foto (public).

Tidak ada config/cors.php pada kandidat. Ketiadaan file ini sendiri bukan bukti CORS rusak karena framework dapat menggunakan default. Response preflight, bearer header, host Chrome, mixed content, dan cookie aktual belum diperiksa. Tidak boleh menyimpulkan CORS berhasil dari mock HTTP.

## 8. Database yang diperlukan

### 8.1 Database dan isolasi

| Tujuan | Nama/konfigurasi statis | Status |
|---|---|---|
| Aplikasi kandidat | MySQL campnesia_integration dalam backend/.env.example | Usulan/template, bukan bukti database sudah ada; .env aktif belum ada |
| Pengujian Laravel | MySQL campnesia_testing, dipaksa phpunit.xml dan diperiksa TestCase/worker | Nama terverifikasi dari kode; koneksi, privilege, isi, dan schema belum diperiksa |
| Database demo/sumber | Dokumentasi sumber menyebut campnesia | Tidak diakses dan tidak diasumsikan menjadi database kandidat |
| Dart legacy | SQLite pada folder .data legacy menurut script/dokumen | Tidak disalin sebagai data aktif dan tidak diperlukan untuk F+L |

config/database.php:20 memakai fallback sqlite bila DB_CONNECTION tidak tersedia, sedangkan koneksi mysql memiliki DB_URL dan fallback nama tersendiri. Jangan mengandalkan fallback atau environment shell yang diwarisi. Tidak ada klaim bahwa MySQL kandidat sedang dipakai saat ini.

Untuk test aman pada tahap berikutnya: database testing terpisah tanpa data demo, akun dibatasi ke database itu, DB_URL kosong, host/port/driver/nama efektif diverifikasi sebelum proses yang dapat migrasi. Worker concurrency harus menerima konfigurasi identik. Jangan membuat campnesia_testing pada server bersama tanpa memastikan database tersebut memang disposable.

### 8.2 Tabel dan kolom berdasarkan migration final

Daftar ini merupakan kebutuhan skema dari source, **bukan hasil inspeksi database**. timestamps berarti created_at dan updated_at.

| Tabel | Kolom yang perlu tersedia |
|---|---|
| users | id, name, email unik, email_verified_at nullable, password, remember_token, phone nullable, role enum customer/staff/admin default customer, address nullable, anonymized_at nullable, timestamps |
| password_reset_tokens | email primary, token, created_at nullable |
| sessions | id primary, user_id nullable/index, ip_address, user_agent, payload, last_activity/index; tetap dibutuhkan kode reset/delete meskipun session driver file |
| personal_access_tokens | id, tokenable_type, tokenable_id, name, token unik, abilities nullable, last_used_at nullable, expires_at nullable/index, timestamps |
| categories | id, name, slug unik, description nullable, is_active/index, timestamps |
| products | id, category_id FK, name, slug unik, description nullable, price_per_day unsigned bigint, stock unsigned integer, image nullable, is_active/index, recommended_for JSON nullable, timestamps |
| orders | id, order_number unik, user_id FK, request_key nullable, start_date, end_date, total_price unsigned bigint, status enum pending/confirmed/ongoing/completed/cancelled, notes nullable, payment_due_at nullable/index, payment_option nullable, cancellation_reason nullable, timestamps |
| order_items | id, order_id FK cascade, product_id FK restrict, product_name, category_name, quantity, price unsigned bigint, rental_days, subtotal unsigned bigint, timestamps |
| payments | id, order_id FK restrict, request_key, amount unsigned bigint, proof_path, status/index, bank_name, bank_account, bank_holder, is_demo, review_note nullable, reviewed_by nullable FK restrict, reviewed_at nullable, timestamps |
| business_settings | id, name, email/phone/address/invoice_footer nullable, bank_name, bank_account, bank_holder, payment_demo, pickup_address/operating_hours/pickup_notes/admin_contact nullable, timestamps |
| favorites | id, user_id FK cascade, product_id FK cascade, timestamps |
| tasks | id, user_id FK cascade, title, due_date nullable, is_completed, is_starred, timestamps |
| contacts | id, name, company/email/phone/address/notes nullable, created_by nullable FK users, timestamps |
| internal_messages | id, sender_id nullable FK users, recipient_id nullable FK users, subject, body, timestamps |
| mailbox_entries | id, user_id FK cascade, internal_message_id FK cascade, folder, read_at nullable, is_starred, archived_at nullable, timestamps |
| cache | key primary, value, expiration/index; dipakai bila cache driver database |
| cache_locks | key primary, owner, expiration/index; dipakai bila lock/cache driver database |
| jobs | id, queue/index, payload, attempts, reserved_at nullable, available_at, created_at |
| job_batches | id primary, name, total_jobs, pending_jobs, failed_jobs, failed_job_ids, options nullable, cancelled_at nullable, created_at, finished_at nullable |
| failed_jobs | id, uuid unik, connection, queue, payload, exception, failed_at; index connection/queue/failed_at |
| migrations | Repository migration Laravel untuk mencatat batch/migration; dibuat mekanisme framework, tidak dideklarasikan sebagai create tabel domain pada 15 file ini |

Constraint penting: products.category_id dan orders.user_id restrict delete; order_items unik (order_id,product_id); orders unik (user_id,request_key); payments unik (order_id,request_key); favorites unik (user_id,product_id); mailbox_entries unik (user_id,internal_message_id). Engine/transaksi MySQL, FK/index aktual dan collation belum diperiksa.

### 8.3 Seluruh migration: status penerapan belum diketahui

Tidak ada migration yang boleh dianggap telah dijalankan pada database kandidat atau sumber berdasarkan keberadaan file saja.

| File dalam backend/database/migrations/ | Perubahan statis |
|---|---|
| 0001_01_01_000000_create_users_table.php | users, password_reset_tokens, sessions |
| 0001_01_01_000001_create_cache_table.php | cache, cache_locks |
| 0001_01_01_000002_create_jobs_table.php | jobs, job_batches, failed_jobs |
| 2026_11_10_000001_add_profile_fields_to_users_table.php | phone dan role users |
| 2026_11_10_000002_create_catalog_tables.php | categories/products; harga awal bernama rental_price |
| 2026_11_10_000003_create_order_tables.php | orders/order_items; harga item awal daily_rate |
| 2026_11_10_135654_add_role_phone_address_to_users_table.php | Isi aktual menambah address saja, meskipun nama file menyebut role/phone |
| 2026_11_10_140614_reconcile_campnesia_schema.php | rental_price -> price_per_day; daily_rate -> price; orders.notes; phone nullable |
| 2026_11_10_195003_create_personal_access_tokens_table.php | Token Sanctum |
| 2026_11_11_095728_create_dashboard_workspace_tables.php | favorites/tasks/contacts/internal_messages/mailbox_entries/business_settings |
| 2026_11_12_145500_add_transfer_payments.php | payments, orders.payment_due_at, bank settings |
| 2026_11_12_153347_backfill_unpaid_order_deadlines.php | UPDATE data order pending tanpa deadline/payment; down tidak membalikkan data |
| 2026_11_13_211142_add_mobile_rental_fields.php | orders.payment_option; pickup settings |
| 2026_11_19_161436_add_account_anonymization_and_order_cancellation_reason.php | users.anonymized_at; orders.cancellation_reason |
| 2026_11_22_163659_add_recommended_for_to_products_table.php | products.recommended_for JSON |

Nama kolom lama tidak kompatibel dengan service/resource terkini. Migration rekonsiliasi, pembayaran, lifecycle, dan recommended_for perlu diverifikasi terhadap skema nyata setelah izin. Jangan menjalankan ulang rename atau backfill dengan asumsi aman.

### 8.4 Seeder

Tersedia 10 seeder: DatabaseSeeder, FlutterCatalogSeeder, CarrierCatalogSeeder, BackpackCatalogSeeder, JaketCatalogSeeder, SepatuCatalogSeeder, CelanaCatalogSeeder, AlatPendukungCatalogSeeder, AksesorisCatalogSeeder, DestinationRecommendationSeeder.

- DatabaseSeeder.php:20–23 hanya membuat Test User. Tidak memanggil semua seeder katalog, tidak menjamin admin, bank setting id=1, atau pickup info tersedia.
- FlutterCatalogSeeder.php:64–90 dapat mengunduh foto eksternal dan menulis public storage sebelum insert transaksi; bukan operasi read-only.
- Seeder katalog lain memeriksa foto lokal, membuat kategori/produk baru, dan dapat memperbarui nama/harga/image/deskripsi produk yang sudah ada. Carrier/Backpack/Jaket memberi stok awal nol untuk produk baru; beberapa kategori lainnya memberi stok awal 4.
- DestinationRecommendationSeeder mengisi recommended_for pada produk tertentu yang nilainya masih null. Ini implementasi existing yang disalin; audit tidak menambah destinasi/konten.
- Status pernah dijalankan, jumlah produk aktual, stok, harga, admin, dan setting pickup/bank tidak diketahui. Jangan menjalankan seluruh seeder untuk “melengkapi demo” karena dapat mengubah katalog/data tim.

## 9. Inventaris dan batas cakupan test

### 9.1 Flutter: 20 file test utama

| File frontend/test/ | Cakupan yang dinyatakan/terlihat dari kode |
|---|---|
| api_auth_repository_test.dart | URL normalisasi, error server/network, register, token native, mode cookie mock, restore 401 |
| auth_session_test.dart | Repository/sesi demo opt-in, marker corrupt, penyimpanan gagal |
| auth_stage5_test.dart | Form auth, viewport/text scale, protected navigation dan proses sibuk |
| availability_api_test.dart | Range/day/minimum/calendar parsing dan pagination filter tanggal |
| cart_browser_test.dart | Skenario cart berbasis widget/browser test; bukan bukti Laravel HTTP nyata |
| cart_checkout_test.dart | Submit, retry/idempotency client, error dan alur checkout |
| cart_flow_test.dart | Pilihan alat, tanggal dan interaksi keranjang |
| cart_state_test.dart | Validasi stok/overlap, quantity, subtotal/DP dan state lokal |
| catalog_availability_widget_test.dart | Kalender, loading/error/retry, stok dan filter availability pada widget |
| destination_recommendations_test.dart | Rekomendasi existing dari data produk; tidak menambah konten |
| equipment_checklist_test.dart | Checklist existing dan pemilihan produk ke keranjang |
| laravel_contract_test.dart | Lima status, snapshot total, hari inklusif, request order, pagination, host foto, penolakan multi-periode |
| order_profile_flow_test.dart | Flow order/profile dan ownership/state melalui MockClient |
| order_stage4_test.dart | Rincian/status/pembayaran/konfirmasi/pickup dalam skenario widget/mock |
| payment_flow_test.dart | Multipart, amount/key, validasi bukti dan UI error/nominal |
| register_api_widget_test.dart | Registrasi dan field errors menggunakan MockClient |
| rental_state_async_test.dart | Respons terlambat dan pergantian akun |
| shop_responsive_test.dart | Katalog/search/sort/tab/order/detail, viewport dan teks besar |
| theme_foundation_test.dart | Kontras pasangan warna, kontrol/navigasi dan theme |
| widget_test.dart | Welcome/login/register, validator, navigasi, demo, responsivitas auth |

Helper: support/app_fonts.dart dan support/auth_test_support.dart. Tidak ada Flutter integration_test directory pada kandidat yang ditemukan dalam inventaris ini. Test kontrak memakai mock payload; nama “Laravel” atau “integration” di sebuah test tidak berarti komunikasi langsung Flutter ↔ Laravel.

Gap baseline yang terlihat: belum ada alur F untuk forgot/delete, invalidasi 401 lintas request tidak tersedia, test mode cookie tidak mewakili default web, tidak ada bukti end-to-end kedua proses/real upload/CORS/native secure storage. Test yang ada belum dijalankan sehingga tidak boleh disebut lulus atau gagal.

### 9.2 Laravel: 25 Feature, 1 Unit, 1 Integration

| Kelompok | File/cakupan |
|---|---|
| Auth/API | CampnesiaApiTest: register/login/profile/logout, katalog, response harga, ownership/validation |
| Lifecycle | PasswordRecoveryTest dan AccountLifecycleTest: broker/email mock/reset/revocation, anonim, active order dan rollback |
| Order/stok | FlutterOrderIntegrationTest, OrderSubmissionTest, MobileAvailabilityTest, StockAvailabilityTest, CancelUnpaidOrdersTest |
| Pembayaran | TransferPaymentTest: DP, pelunasan, validasi bukti, privacy, rejection/retry, admin handover/return |
| Concurrency Feature | ConcurrentApiOrderTest: worker proses terpisah, dua request API dan idempotency |
| Admin/dashboard/workspace | CampnesiaAdminTest, AdminNavigationTest, DashboardTest, ResourceTablesTest, WorkspaceTest, WorkspacePresentationTest, EmailTerminologyTest |
| Katalog/seeder | AksesorisCatalogSeederTest, AlatPendukungCatalogSeederTest, BackpackAndJaketCatalogSeederTest, CarrierCatalogSeederTest, SepatuAndCelanaCatalogSeederTest, DestinationRecommendationTest |
| Contoh | Feature/ExampleTest dan Unit/ExampleTest; unit contoh bukan cakupan domain bisnis |
| Integration eksplisit | Integration/ConcurrentOrderTest: dua proses service order dan reservasi unit terakhir |

22 Feature test memakai LazilyRefreshDatabase. ConcurrentApiOrderTest dan Integration/ConcurrentOrderTest memakai DatabaseMigrations. Seeder tests menulis data dan beberapa memanggil seeder dua kali untuk idempotency. Fixtures concurrent-order.php/concurrent-api-order.php melakukan boot aplikasi dan write order; flutter-browser.php/dashboard-browser.php membuat data fixture testing. Jangan menjalankannya manual pada database demo.

phpunit.xml hanya mendaftarkan Unit dan Feature; Integration tidak masuk suite default. TestCase memblokir mysql database selain campnesia_testing dan mencegah stray HTTP Laravel. Ini pengaman yang baik, tetapi bukan izin menjalankan test atau bukti koneksi aman.

Tidak ditemukan dasar yang cukup pada baseline kandidat ini untuk menyimpulkan seluruh test status saling bertentangan. Sebagai contoh, StockAvailabilityTest.php:98–103 menerima pembatalan pending dan menolak pembukaan ulang; TransferPaymentTest menggunakan confirmed setelah approval dan melarang handover sebelum lunas. Catatan lama “tests bertentangan” harus tetap menjadi hal yang perlu dibuktikan secara spesifik, bukan diulang sebagai fakta tanpa lokasi/assertion.

### 9.3 Urutan verifikasi setelah persetujuan

Ini rencana, bukan perintah yang telah dijalankan:

1. Sepakati environment/target demo dan dependency dari lock; review Composer hooks. Jangan memakai composer setup otomatis.
2. Siapkan database kandidat dan database testing secara terpisah dengan izin eksplisit; verifikasi koneksi efektif dan hak akses sebelum proses migration/test.
3. Uji parser/contract/state Flutter dengan mock, lalu test Laravel paling sempit untuk temuan yang disetujui. Semua test DB tetap pada database disposable.
4. Uji login -> katalog -> satu periode cart -> order -> upload -> admin approve DP/pelunasan -> handover -> return, melalui kedua aplikasi nyata.
5. Uji 401 token dicabut, offline/timeout/retry, stok unit terakhir, bukti invalid/besar, order asing, dan reload web.
6. Periksa screenshot/viewport/keyboard/text scale serta jaringan HP sesuai perangkat yang dipilih. Jangan mengubah Home/navigasi berdasarkan asumsi audit statis.

## 10. Rekomendasi keputusan tahap berikutnya

Prioritas pertama: BA-01 dan BA-02 untuk rencana environment/launcher yang aman. Setelah itu bahas BA-03 sampai BA-06 satu kelompok masalah per persetujuan. Gap account lifecycle, persistensi web, harga, aset, dan kebijakan pembayaran diputuskan sebelum memilih patch dari G-F.

G-F belum diperiksa sebagai calon patch pada audit ini dan tidak ada kode darinya diambil. Temuan ini menilai F+L yang benar-benar ada di kandidat. Perubahan Home, navigasi, modul lifestyle, isi katalog, database aktif, dan backup berada di luar pekerjaan tahap 2.

**Belum diperiksa/dijalankan:** database aktif atau testing, status migration nyata, build/analyzer/test, request API sungguhan, browser/perangkat, pengiriman email, aturan upload PHP efektif, filesystem permissions, seluruh objek histori/biner untuk secret, dan audit visual menyeluruh. Audit tidak mengklaim demo siap atau fitur berhasil berjalan.

Verifikasi akhir: digest gabungan path dan SHA-256 atas 801 file kandidat yang sudah ada sebelum audit tetap sama setelah penulisan laporan, yaitu adc8fc6921ce111f0f101a87d7acb6b1cd4dd6d8871498ccaf262a8248c35697. Pemeriksaan ini mengecualikan .git dan laporan baru ini. Seluruh file salinan F dan L juga masih cocok manifest tahap 1. Branch tetap integration/stage-1 dan HEAD tetap 93723b6155405ac1a22a0812d4410c518f309a14. Laporan baru berstatus untracked; tidak di-stage.

**Status akhir:** laporan selesai; berhenti pada tahap audit. Tidak ada perbaikan source/configuration, instalasi, migration/seeder, test, commit, atau remote operation.
