# Campnesia UAS — Stage 4A.3: Full Lifestyle Demo Scope & End-to-End Flow Audit

23 November 2026, Asia/Jakarta. Workspace: `C:/hehe/campnesia/integration-workspace`.

## 1. Ringkasan eksekutif

Campnesia menyediakan aplikasi pelanggan Flutter untuk rental, rekomendasi perlengkapan, serta panel Laravel untuk operasional dan fitur lifestyle/workspace. Target audit adalah demo lokal Android Emulator → Laravel laptop → MySQL 8.0.30. Seluruh paket **D0, A1, A2, B, C, D, E1, E2, F, G tetap masuk scope**; tidak ada paket yang dikeluarkan demi memperkecil privilege.

**Belum siap dinyatakan sebagai demo lengkap yang berjalan.** Alur rental utama sebagian besar selaras secara statis, tetapi kandidat belum memiliki environment/dependency backend. Launcher masih menarget backend Dart lama. Lupa password Flutter belum mengirim request, anonymization belum memiliki client/UI, dan beberapa halaman admin disembunyikan dari navigasi. Ada perbedaan aturan stok dashboard terhadap availability API serta kegagalan konkret pada pemulihan sesi dan order berharga nol.

Temuan terpenting:

- Default URL Flutter Android sudah `http://10.0.2.2:8000/api/v1/`; masalah backend Dart berada pada launcher, bukan default repository Flutter.
- Favorit, tugas, kontak dan inbox adalah **fitur panel admin/staff**, bukan modul pelanggan Flutter yang sudah tersambung. Tidak perlu membuat REST API baru untuk mendemonstrasikan fitur panel yang memang memakai Livewire.
- Favorit dan inbox memiliki menu panel. Tugas, Kontak dan Identitas Usaha mempunyai UI/query, tetapi `shouldRegisterNavigation=false`; tidak ditemukan tautan masuk pengganti dari kode navigasi yang diperiksa.
- Anonymization memakai UPDATE users dan DELETE token/sesi, **bukan DELETE users**. Histori orders/order_items/payments harus dipertahankan.
- Runtime seluruh fitur membutuhkan hak per tabel yang berbeda-beda: delapan tabel membutuhkan DELETE, bukan seluruh schema. UPDATE reset-token dan DELETE histori tetap tidak mempunyai dasar.
- Pembuktian runtime, database kandidat, email, upload file dan visual emulator semuanya **UNVERIFIED**. Audit tidak menjalankan proses atau membuka koneksi.

Scope minimum D0 terpisah dari paket tambahan dalam Stage 4A.2 **tidak lagi menjadi usulan scope final**. Dokumen lama tetap dipertahankan sebagai jejak keputusan; laporan ini menggabungkan kebutuhan semua paket existing, sambil membedakan UI pelanggan dan UI panel.

## 2. Batasan dan metode audit

Hanya membaca workspace integrasi: frontend, backend, metadata file dan dokumen. Tidak membaca direktori sumber asli, backup, credential `.env`, data pengguna, vault atau bukti pembayaran. Tidak ada koneksi database/HTTP, browser, aplikasi, test, migration, seeder, Composer/npm, atau operasi Git. Tidak membaca log email atau reset link aktual.

Inventaris dokumen yang diminta **semuanya tersedia** dengan nama sesuai:

| Dokumen | Pemakaian dalam audit |
|---|---|
| `docs/baseline-audit.md` | Kontrak F+L, launcher, gap sesi/checkout/lifecycle; diperiksa kembali terhadap kode |
| `docs/mysql-metadata-audit-stage-3c-3.md` | Bukti historis 21 tabel, 15 migration, 14 FK pada schema existing; bukan status schema integrasi saat ini |
| `docs/database-preflight-stage-3e.md` | Bukti historis target baru belum terlihat, identitas instance dan risiko grant; tidak di-query ulang |
| `docs/provisioning-plan-stage-4a.md` | Usulan akun/migrator, host dan secret handling |
| `docs/provisioning-verification-stage-4a-1.md` | Pemeriksaan forward migration dan kebutuhan DELETE |
| `docs/provisioning-final-design-stage-4a-2.md` | Paket hak, risiko test, spesifikasi executor; scope paket direvisi oleh keputusan terbaru |

Corpus statis yang dibaca/dipindai berisi **223 file teks, 28.930 baris**: 89 Dart frontend non-demo-auth, 82 PHP app backend, 3 route, 15 migration, 8 view Filament/auth/mail, serta 26 dokumen/config/manifest/lock/launcher/test-bootstrap terpilih. Penelusuran mendalam berfokus pada rantai fitur yang dijelaskan di bawah. Angka corpus tidak berarti setiap dependency/asset/binary telah diaudit semantik. File demo-auth yang mungkin memuat nilai autentikasi contoh tidak dibaca untuk menyalin nilai tersebut.

Status file sekarang: `backend/.env`, `.env.testing`, `vendor/autoload.php`, `node_modules`, dan `public/storage` tidak tersedia menurut pemeriksaan keberadaan path; tidak dibuat. `.env.example` hanya diperiksa untuk nilai nonrahasia seperti host/database/driver/mail/APP_URL. Tidak menganggap template sebagai konfigurasi efektif.

Status memakai definisi pengguna: READY berarti rantai UI/transport/backend/model/migration/respons selaras **secara statis untuk konteks UI yang disebut**, bukan bukti runtime. PARTIAL berarti rantai belum lengkap; UI_ONLY berarti interaksi tampilan belum menjalankan layanan; BACKEND_ONLY berarti layanan tidak punya client/UI terkait; BROKEN memerlukan contoh ketidaksesuaian konkret; UNVERIFIED berarti bukti tidak cukup. Semua READY pada modul masih tunduk gerbang environment P0.

Referensi `F:` adalah `frontend/`; `L:` adalah `backend/`. Nomor baris merujuk source saat audit. Method/property disebut agar rujukan tetap dapat ditemukan bila nomor baris bergeser.

## 3. Inventaris fitur dan halaman

### Flutter

| Halaman/menu | Aksi dan kondisi aktual | Rujukan |
|---|---|---|
| Splash, Masuk, Daftar | Validasi form, submit async, busy/errors; registrasi kembali ke login, bukan auto-login | F:lib/screens/sign_in/components/sign_form.dart; sign_up/components/sign_up_form.dart:40–65 |
| Shell | Empat tab Beranda, Katalog, Pesanan, Profil; route privat dibungkus AuthGate | F:lib/screens/init_screen.dart:20–62; lib/routes.dart:21–49 |
| Beranda | Search/kategori, banner, rekomendasi Gunung/Pantai/Piknik dari field produk, panduan, produk | F:lib/screens/home/home_screen.dart:30–120; components/destination_recommendations.dart:24–113 |
| Katalog | Search, kategori, sort, filter ketersediaan tanggal, loading/error/empty | F:lib/screens/products/products_screen.dart:_loadAvailable/build |
| Detail produk | Gambar, deskripsi, kalender tanggal penuh, periode/jumlah, availability, tambah keranjang | F:lib/screens/details/details_screen.dart:38–178 |
| Pilih perlengkapan | Multi-select barang, satu periode, batch availability, tambah keranjang. Entry Home bergantung compile-time CAMPNESIA_SHOW_CHECKLIST yang default false | F:lib/screens/home/components/equipment_checklist.dart:29–91; home_screen.dart:19,56 |
| Keranjang/checkout | Ubah periode/jumlah, hapus, cek stok, pilihan penuh/DP, submit dan konflik stok | F:lib/screens/cart/cart_screen.dart:_refreshAvailability/_checkout/build; components/cart_card.dart |
| Konfirmasi, Riwayat, Detail pesanan | Filter/list, refresh/resume, detail/status, bank, pilih foto bukti, upload/progress/retry, pickup | F:lib/screens/orders/*.dart; order_detail_screen.dart:86–194,436–500 |
| Profil | Nama/email/telepon, edit nama/telepon, pesanan, panduan, dialog logout | F:lib/screens/profile/profile_screen.dart:35–119,149–211 |
| Lupa kata sandi | Route dan form email ada; validator selalu return null; tombol tidak mengirim request. Tidak ditemukan tautan dari sign-in form | F:lib/routes.dart:25,42; screens/forgot_password/components/forgot_pass_form.dart:41–70; sign_form.dart:105–128 |
| Favorit lama | FavoriteScreen hanya mengembalikan ProductsScreen; bukan daftar favorit. Tidak ada tab favorit pada shell | F:lib/screens/favorite/favorite_screen.dart:5–10; init_screen.dart:20 |
| CompleteProfile, OTP, LoginSuccess | Route/template kompatibilitas masih ada; bukan rantai registrasi aktif yang langsung kembali ke login. Tidak menjadi bukti SMS/OTP aktif | F:lib/routes.dart:26–29; sign_up/components/sign_up_form.dart:59–62 |

Kategori Flutter berasal dari nama kategori produk yang dimuat, bukan request GET categories tersendiri (`F:lib/helper/global_state.dart:124–128`). Kategori kosong yang baru dibuat admin tidak otomatis menjadi chip; ini konsekuensi implementasi, bukan kehilangan row database.

### Panel Laravel

| Halaman/menu | Akses/entry dan fungsi |
|---|---|
| `/admin/login`, Dashboard | Sesi web; admin/staff. Dashboard statistik, jadwal, link resource, refresh/CSV; L:app/Providers/Filament/AdminPanelProvider.php:28–84; Pages/Dashboard.php |
| Produk, Kategori | Resource dengan modal create/edit/delete, filter/empty state. Produk juga bintang favorit dan recommended_for |
| Pesanan | Create oleh admin, list/filter/detail; row action hanya View. Bukan tempat aksi cancel/handover existing |
| Pembayaran | Admin saja; bukti, approve/reject, handover/return/cancel melalui row payment |
| Stok Produk, Favorit, Invoice, Kotak Masuk | Page subclass WorkspaceTablePage, menu terdaftar; data/query menggunakan WorkspacePage |
| Rekening | Admin saja, menu terdaftar; edit bank/payment_demo |
| Pengguna | Admin saja, create/edit role/profil, menolak demote diri sendiri. Tidak ada hard delete atau toggle is_active |
| Tugas, Kontak, Identitas Usaha | UI tersedia, tetapi navigasi disembunyikan: Todo.php:7, Contacts.php:7, Settings.php:7. Settings hanya admin |
| Kalender, Tarif Sewa, Tim, Tabel, Komponen UI | Page existing juga menyembunyikan navigasi. Kalender/read-only laporan memakai orders; Tim membaca admin/staff; Komponen UI merupakan showcase interaksi lokal |

Discovery resource/page tercantum di AdminPanelProvider, tetapi route slug final dan middleware package belum dibuktikan lewat route:list karena aplikasi/dependency tidak dijalankan. Nama URI tersembunyi yang diturunkan dari nama class hanya dugaan, bukan URL terverifikasi. Tidak ditemukan link ke Todo/Contacts/Settings dari app/resources/routes yang diperiksa. Tidak menyarankan mengetik URL langsung sebagai alur demo final yang mudah dipahami.

## 4. Matriks status seluruh paket

| Paket | Status audit statis | Penjelasan dan batas |
|---|---|---|
| D0 rental | PARTIAL | Rantai mayoritas cocok; launcher/environment P0, sesi 401, multi-periode, harga nol dan cancel tanpa payment mempunyai masalah konkret |
| A1 forgot/reset | PARTIAL | Flutter UI_ONLY; backend dan form reset web tersedia. Permintaan email belum tersambung; mailer template log bukan inbox |
| A2 anonymization | BACKEND_ONLY | API lengkap secara statis, tetapi tidak ada UI/client Flutter dan transport belum mendukung DELETE |
| B kategori/produk | PARTIAL | CRUD panel dan API katalog tersedia; alur harga nol dapat macet dan perubahan katalog belum mempunyai jalur refresh sukses yang jelas di Flutter |
| C pengaturan | PARTIAL | Rekening dapat dikelola; identitas/pickup UI tersambung ke tabel/API tetapi menu disembunyikan. Pickup kosong disembunyikan Flutter |
| D favorit | READY untuk panel | Add/remove/list per admin/staff tersambung. Favorit pelanggan Flutter belum merupakan fitur terhubung; bukan bukti data bintang admin tersinkron ke pelanggan |
| E1 tugas | PARTIAL | CRUD/per-owner lengkap dalam UI page; entry menu disembunyikan, tidak terhubung kartu Dashboard |
| E2 kontak | PARTIAL | CRUD buku kontak bersama lengkap; entry menu disembunyikan, bukan kontak pelanggan Flutter |
| F inbox | READY untuk panel | UI compose, dua mailbox, read/star/archive dan validasi penerima tersambung. Bukan email/SMS/chat pelanggan |
| G pengguna | READY untuk create/list/edit role | Policy admin, password hashed, larangan demote diri dan hard delete terhubung. Status aktif/nonaktif user tidak tersedia; jangan mengklaimnya sebagai fitur existing |

Rantai database aktual pada schema integrasi untuk seluruh paket tetap UNVERIFIED. Bukti tabel pada dua schema existing tidak boleh dipakai untuk menandai database kandidat siap. READY modul juga tidak menyatakan library/UI rendering sudah lulus test.

## 5. Peta alur end-to-end per fitur

### 5.1 Infrastruktur dan sesi bersama

`F:main.dart:23–26 → ApiAuthRepository → AuthApiService → api_config.dart:4–28`. Default Android 10.0.2.2:8000/api/v1 cocok rancangan. Dart-define dapat mengubahnya; pilihan demo-auth adalah mode terpisah, bukan bukti MySQL. Client native menyimpan token melalui SecureSessionTokenStore (`F:lib/auth/api/session_token_store.dart:9–19`). AuthGate hanya membaca state isSignedIn, bukan memverifikasi server pada setiap navigasi.

Laravel prefix `/api` berasal dari routing bootstrap, `/v1` dari routes/api.php:15. Grup private menggunakan auth:sanctum dan throttle 60/menit; register/login 5/menit, payment tambahan 10/menit, recovery limiter IP 5/menit di AppServiceProvider. Panel memakai sesi web/CSRF/Filament Authenticate, **bukan bearer Flutter**. UI panel melakukan action Livewire yang dihasilkan framework; tidak ada REST `/api/v1/tasks` atau `/favorites` dalam routes kandidat. Jalur Livewire aktual/method routing package belum diperiksa runtime.

### 5.2 D0 — registrasi/login/profil/logout

| Langkah UI → client | Route/middleware → controller/query | Tabel/kolom, response dan hasil UI |
|---|---|---|
| SignUpForm._submit → AuthController.register → ApiAuthRepository.register(input.toJson) | POST register, public/throttle → RegisterRequest → AuthController.register:18–25, transaction | INSERT users(name,email,password,phone,address), default role customer; DELETE password_reset_tokens untuk email; INSERT personal_access_tokens. 201 data.user/token. Flutter hanya mengambil user dan kembali login dengan pesan akun dibuat |
| SignForm._submit → AuthController.signIn → repository.signIn | POST login public/throttle → LoginRequest → AuthController.login:31–38; query email dan anonymized_at null, lock, Hash check | SELECT users, INSERT token. 422 invalid credentials/validation; sukses token disimpan dan user dipasang, shell terbuka. Tidak mencetak nilai token |
| Restore app → repository.restoreSession | GET user bearer → ProfileController.show | SELECT user; 401 pada restore menghapus token lokal. Error jaringan berbeda dari invalid credential |
| Profil → EditProfileDialog → AuthController.updateProfile | PUT profile bearer → UpdateProfileRequest → ProfileController.update:21–24 | UPDATE users name/phone yang dikirim client; backend juga memiliki aturan fieldnya. UserResource → parser _user → state → UI. 422 ditampilkan pada form |
| Profil → dialog Keluar → signOut | POST logout bearer → AuthController.logout:43 | DELETE currentAccessToken. Repository baru clear token lokal setelah HTTP sukses. Sukses kembali login; 401 pada token yang sudah dicabut menahan logout, lihat temuan FL-04 |

RegisterRequest memvalidasi email unique, password confirmed 8–128 karakter, panjang nama/phone/address. Role tidak diterima dari payload register (`L:app/Models/User.php Fillable`, AuthController safe fields). Register menghasilkan token yang tidak disimpan client register; login berikutnya menghasilkan token lain. Ini sisa lifecycle yang perlu ditinjau, bukan alasan membaca token aktual.

### 5.3 D0 — katalog/detail/availability

`Home/ProductsScreen → GlobalState.loadProducts:145 → ProductApiService._fetchProducts:25 → GET products?page... → ProductIndexRequest → ProductController.index:16–32 → Product with category → ProductResource → Product.fromJson → grid/filter lokal`.

Query default active product dan active category; SELECT products(id,category_id,name,slug,description,price_per_day,stock,image,is_active,recommended_for), categories(id,name,slug,is_active). Response paginated data/meta.last_page diproses seluruh halaman. Tanggal opsional menyaring produk yang tersedia menggunakan StockAvailability. API GET products/{id} tersedia, tetapi detail Flutter memakai `ProductDetailsArguments.product` dari katalog (`details_screen.dart:180–192`), **tidak request detail baru**.

`DetailsScreen._selectDate/_checkAvailability → GlobalState.availability/unavailableDates → ProductApiService → GET products/{id}/availability?start_date&end_date dan /unavailable-dates?month → ProductAvailabilityController → StockAvailability.daily/reservationEvents`.

Validasi Y-m-d, tanggal mulai tidak sebelum hari ini, akhir >= awal dan <= satu tahun; month untuk kalender. Query SELECT order_items JOIN orders, EXISTS payments, status reserving pending/confirmed/ongoing dan aturan deadline. JSON minimum_available/days diverifikasi terhadap product/range; kalender memakai tanggal available=0. Error/retry ada; request stok bukan reservasi, final checkout tetap menghitung ulang. Stok fisik tidak dikurangi permanen saat checkout: quantity yang sedang reservasi dihitung dari orders/items; completed/cancelled tidak lagi mereservasi.

### 5.4 D0 — keranjang/checkout/order

`Details/EquipmentChecklist → GlobalState.addToCart/addSelectionsToCart → Cart lokal → CartScreen refresh availability → CheckoutCard → GlobalState.submitOrder:210 → ApiAuthRepository.submitOrder:143–171 → POST orders`.

Cart menyimpan product/quantity/start/end di memori; **tidak ada tabel atau API cart**. Remove cart hanya perubahan state Flutter, bukan DELETE database. Client mengirim request_key, payment_option full/deposit_50, satu start/end, items(product_id,quantity), tanpa mempercayakan total harga pada client. Request key dipertahankan saat retry dan direset ketika cart berubah.

`auth:sanctum → StoreOrderRequest → OrderController.store:20 → OrderService.create:22–87 → transaction/lock user dan products → StockAvailability → INSERT orders + order_items`. Validasi quantity 1–10000, distinct product, tanggal, active catalog, batas jumlah item dan nilai total. Hari inklusif; harga snapshot dari database, bukan total Flutter. Unique user_id/request_key dan per-order product mendukung idempotensi. Stok tak cukup menghasilkan 422 code stock_unavailable dan data konflik → StockUnavailableFailure → dialog pengurangan jumlah/periode; cart tidak dihapus saat gagal.

201 OrderResource memuat id/order_number/user_id/tanggal/total/status/items serta paid_amount, minimum_payment, can_pay, bank, payments. Order.fromApi memetakan lima status server, bukan seluruh status legacy. GlobalState menolak hasil owner/session berbeda, menambah order dan mengosongkan cart saat sukses. OrderConfirmation → OrderDetail. Masalah multi-periode: cart lokal menerima beberapa periode berbeda, repository baru menolak saat submit; tidak membuat order parsial, tetapi merupakan dead end UX (FL-07).

### 5.5 D0 — pembayaran/verifikasi/status

`OrderDetail._pick/_select/_submit → image_picker → validasi helper transfer_proof → GlobalState.pay → ApiAuthRepository.submitPayment:47–56 → AuthApiService UPLOAD menjadi POST multipart orders/{id}/payments`.

Body amount/request_key/proof. Middleware bearer/throttle → StorePaymentRequest: proof image JPG/JPEG/PNG <=5 MiB, amount integer >=1, key 16–80 karakter → PaymentController.store:18–23, order milik request user → PaymentService.submit:25–57. Service lock product/order, cek outstanding, minimum 50% untuk pembayaran pertama/sisa berikutnya, tidak menerima pembayaran paralel yang masih pending, status order dan deadline. Simpan file ke local disk `payment-proofs` dan INSERT payments(order_id,request_key,amount,proof_path,status,bank snapshot,is_demo). Cleanup file bila transaksi gagal bukan SQL DELETE payment.

Sukses mengembalikan OrderResource refreshed beserta payments; Flutter memetakan review/partial/paid/expired, progress/retry, catatan penolakan, dan menahan upload bila refresh gagal. Admin membuka Payments resource, melihat bukti melalui GET admin/payment-proofs/{payment} dengan auth web dan pemeriksaan role admin di PaymentController.proof:26–30. File berada di disk private, tidak dimaksudkan masuk public storage.

`PaymentResource approve/reject → PaymentService.review:66–91`: hanya admin, status pending dan nominal konsisten; rejection reason wajib; UPDATE payments status/reviewer/note/time dan UPDATE orders confirmed/deadline sesuai hasil. DP 50% cukup untuk confirmed tetapi **handover mensyaratkan lunas**. Pelanggan refresh lalu mengirim pelunasan, admin approve. `PaymentResource handover/returnEquipment → OrderStatusService.change → OrderPolicy.changeStatus → UPDATE orders.status`. Urutan normal pending → confirmed → ongoing → completed; pengembalian tidak menghapus order/item/payment atau mengubah stok fisik menjadi row baru.

Cancel dibatasi paid=0 dan tidak ada payment pending. **Aksi cancel berada pada row pembayaran**, sementara Orders resource hanya View. Order tanpa satu pun row payment tidak memiliki tombol cancel manual tersebut; scheduler cancel-unpaid adalah proses terpisah yang belum diizinkan. Produk harga nol juga tidak dapat menghasilkan payment sah, sehingga handover UI macet meskipun angka tampak lunas (FL-05/06).

### 5.6 D0/C — pickup/riwayat/dashboard

`PickupInfoSection._load → GlobalState.pickupInfoRepository → GET pickup-info → PickupInfoController → BusinessSetting id=1 → data pickup_address/operating_hours/pickup_notes/admin_contact → PickupInfo.fromJson → section`. Semua nilai null menghasilkan section tidak ditampilkan, bukan error. Alamat identitas usaha dan alamat pickup adalah kolom berbeda; mengisi address saja tidak mengisi pickup_address.

`OrderHistory/Detail → repository.loadOrders/loadOrder → GET orders atau orders/{id} bearer → OrderController.index/show → user.orders with items/payments → OrderResource → Order.fromApi → badge/history`. List hanya owner; unknown/other-owner detail 404 melalui relation query. List memproses pagination; detail dan history punya refresh, termasuk app resume. Setelah perubahan admin perlu refresh; tidak ada bukti push/WebSocket. OrderResource mengirim cancellation_reason tetapi model Flutter belum memetakannya.

`Dashboard.report → DashboardReport.build:34 → SELECT/aggregate orders/items/products/categories/users → Blade rental-desk/dashboard-overview`. Angka nilai pesanan selesai bukan saldo transfer bank. Ada link order/product/filter, empty/error/retry dan ekspor CSV. Tugas/kontak/inbox tidak otomatis menjadi kartu dashboard ini; hasilnya dibuktikan pada halaman masing-masing. Perhitungan unit tersedia dashboard belum memakai filter deadline/payment yang sama dengan StockAvailability, sehingga dapat berbeda pada pending kedaluwarsa (FL-08).

### 5.7 A1 — forgot/reset

Rantai aktual terputus pada `F:ForgotPassForm.onPressed:66–70`: hanya validate tanpa save/request, validator return null, tidak ada repository recovery, dan SignForm tidak menautkan route forgot. **Tombol belum bisa didemonstrasikan sebagai permintaan reset berhasil**.

Rantai backend existing: POST forgot-password → ForgotPasswordRequest email → PasswordResetController.store:22–38 → lock nonanonymized User → Password broker → password_reset_tokens DELETE/INSERT/SELECT → ResetCustomerPassword notification mail. Respons generik 202 tidak mengungkap keberadaan akun, limiter 429, transport email gagal ditangani tanpa menyatakan email benar-benar diterima.

Notification:27–31 membentuk link dari config app.url menuju GET reset-password/{token}; web form ada pada resources/views/auth/reset-password.blade.php, POST reset-password dengan CSRF, atau API POST reset-password untuk JSON. ResetPasswordRequest menguji token dan password confirmed; broker validasi expiry/consumption → UPDATE users.password/remember_token, DELETE personal_access_tokens/sessions/reset token, event PasswordReset → sukses 200 atau invalid_reset_token 422. Flutter belum mempunyai consumer/reset-link/deep-link handler yang terbukti.

Template `.env.example:28` memilih MAIL_MAILER=log, bukan layanan pengiriman inbox; config/mail.php:17 fallback sama. APP_URL template `127.0.0.1:8000` adalah laptop loopback; link dibuka di browser emulator memerlukan host yang dapat dijangkau dari emulator. Tidak membaca log yang berisi reset link atau mengubah URL. Rencana demo email lokal/inbox dan tempat membuka form harus disepakati; bukan alasan membuat OTP/SMS baru.

### 5.8 A2 — anonymization dan lifecycle

Tidak ditemukan halaman/menu/metode delete-account pada Flutter; AuthApiService switch:36–41 hanya GET/POST/PUT/UPLOAD. Route Laravel DELETE account ada di api.php:28, bearer/throttle. `DeleteAccountRequest` memerlukan password; `AccountController.destroy:16–37` transaction/lock, customer saja, password benar, belum anonymized, tidak ada pending/confirmed/ongoing order; active order diblok 409, password salah 422, admin/staff 403.

Query: SELECT users/orders, DELETE reset token menurut email, UPDATE users nama/email anonim/phone/address/password/remember_token/anonymized_at, DELETE seluruh personal_access_tokens dan row sessions. **Tidak DELETE users**, sehingga FK orders.user_id dan history tetap utuh; email lama dapat digunakan akun baru. Logout hanya menghapus token aktif; reset mengganti password dan mencabut token/sesi; anonymization mengganti identitas serta kredensial dan mempertahankan history. Tiga aksi ini tidak boleh dipresentasikan sebagai hal yang sama.

Sukses API 200 belum memiliki jalur membersihkan state client/router/carts. Menambah grant tidak akan menyediakan UI/DELETE transport. Demi demo tanpa intervensi database, integrasi existing endpoint dan konfirmasi pengguna perlu tahap implementasi yang disetujui; tidak menguji via SQL manual.

### 5.9 B/C — CRUD katalog dan settings

`Panel Categories/Products → CreateAction/EditAction/DeleteAction → policy → Eloquent → categories/products → API katalog Flutter`. Form kategori memakai validasi schema Filament: name required, slug regex unique, description dan is_active. Products form category required, name/slug, description, recommended_for whitelist, integer price/stock, image JPEG/PNG/WebP <=4 MiB/public disk. Update stock mengunci product dan menolak stok di bawah reservasi existing. Role admin/staff dapat create/update katalog; delete admin saja dan hanya kategori tanpa produk/produk tanpa order history. Unique/FK menjadi lapisan kedua. Tidak ada endpoint REST CRUD admin yang dipanggil Flutter; management melalui panel.

Image path database bukan isi file. `ProductApiService:78–89` menyesuaikan origin storage ke base URI emulator; public storage link/route dan file perlu tersedia. Candidate public/storage belum ada; tidak dibuat. Detail Flutter snapshot dapat stale setelah admin edit. GET products?status=inactive masih diizinkan request publik dan query mengembalikan inactive products; detail/availability justru 404 untuk inactive, lihat FL-13.

`Panel Rekening → PaymentSettings.save:81–93 → validate → BusinessSetting.updateOrCreate(id=1)` menyimpan bank/payment_demo; hanya admin. `Identitas Usaha → WorkspacePage.mount/saveForm:199–224` menyimpan bisnis, footer dan pickup melalui upsert id=1; Settings.canAccess hanya admin, tetapi menu tersembunyi. SELECT API/order bank memakai settings terkini; payment row menyimpan snapshot bank saat upload. Tidak memberikan contoh rekening nyata atau konten bisnis baru.

### 5.10 D — favorit

`Panel Produk bintang → ProductResource:98–109 → Favorite query(user_id auth,product_id) → DELETE bila ada atau firstOrCreate bila belum → SELECT pada Favorites page/WorkspaceTablePage`. Composite unique user/product, FK cascade user/product. Favorit hanya untuk user panel yang menandai, tidak dipindahkan ke customer. `WorkspaceTablePage.toggleFavorite:53–57` flush cache tabel setelah perubahan. Page punya empty state dan link Produk.

Flutter FavoriteScreen adalah alias katalog dan Product.isFavourite default false tidak diparsing dari API; ProductCard tidak memanggil endpoint favorite. **Tidak ada REST favorites pada routes/api.php.** Kesimpulan demo existing: demonstrasikan fitur ini di panel. Jika tim menghendaki favorit customer Flutter, itu keputusan perluasan integrasi yang harus disetujui; jangan mengarang bahwa API/model yang diperlukan sudah ada.

### 5.11 E1/E2 — tugas dan kontak

`Todo/Contacts page → workspace.blade.php form/button wire:* → WorkspacePage.guard → saveForm/openForm/toggleTask/deleteRecord → Task/Contact → tabel → rows/pagination/notice`.

Tasks: SELECT per user_id; create title required <=255 dan nullable date-format due_date; UPDATE title/date/flags is_completed/is_starred; DELETE record per owner. Form edit menormalkan due_date, delete dikonfirmasi pada Blade. Hasil tidak masuk DashboardReport; buka daftar tugas pemilik untuk membuktikan state. Menu Todo disembunyikan.

Contacts: SELECT buku kontak bersama; name required <=255, email nullable email, company/phone/address/notes batas panjang; INSERT created_by=auth; UPDATE/DELETE tidak dibatasi pemilik, hanya guard panel admin/staff. UI menyebut buku kontak bersama; **bukan bug owner leak yang disimpulkan tanpa konteks**. Delete memiliki wire:confirm; sukses memberi notice, search/pagination/empty tersedia. Menu Contacts disembunyikan. Tidak ada Flutter/API contacts/tasks existing untuk pelanggan.

### 5.12 F — inbox internal

`Inbox.getHeaderActions → openForm → recipient/subject/body → saveForm:225–228 transaction → INSERT internal_messages + dua mailbox_entries`. Penerima Rule::exists users role admin/staff dan bukan pengirim; customer tidak valid. Subject required <=255, body required <=10000; UI menampilkan error. Pengirim memiliki folder sent/read_at saat kirim, penerima received/read_at null.

Rows membatasi mailbox user_id milik auth; relasi message.sender/recipient → users. `openMessage:257–264` UPDATE read_at pada mailbox sendiri; `updateMessage:269–278` star/archive/unread adalah UPDATE, **tidak menghapus pesan**. Guard module mencegah pemanggilan action pada page lain. Pilih dua akun admin/staff untuk demo kirim/baca; tidak membutuhkan SMTP. Status Dibaca pada mailbox sent bukan bukti penerima telah membaca: row pengirim sudah read_at sejak compose. Jangan mempresentasikannya sebagai read receipt penerima.

### 5.13 G — manajemen pengguna

`Dashboard Kelola pengguna / resource Pengguna → UserPolicy admin → ManageUsers CreateAction → UserResource.createUser:90–99 / EditAction:67–80 → users`. Fields name/email unique/password min 8/phone/address/role; cast password hashed; role ditetapkan eksplisit di server. Admin tidak dapat menurunkan peran sendiri, staff/customer tidak dapat manage. Tabel list/filter role dan tanggal, modal edit menjadi detail praktis; tidak ada halaman detail terpisah yang harus diasumsikan.

Tidak ada field is_active user atau toggle suspend/deactivate. Anonymized_at bukan status aktif yang dikelola resource ini. No hard delete oleh UserPolicy. Panel Tim, yang navigasinya tersembunyi, hanya membaca users role admin/staff dan memberi admin link resource user. Dashboard menampilkan hitungan customer/staff/admin; role update akan tampak setelah refresh. Menambah fitur active/inactive bukan implementasi yang otomatis diotorisasi oleh audit.

### 5.14 Pendukung lifestyle lain yang sudah ada

- Rekomendasi tujuan: ProductResource.recommended_for → JSON products → API ProductResource → Product.recommendedFor → DestinationRecommendations filter lokal tujuan dan stock>0. Bukan daftar destinasi wisata/database destinasi. Ketersediaan tanggal baru diperiksa setelah pemilihan rental.
- Checklist: per-page selection, availability per produk dan tambah ke cart; pilihan sementara hilang ketika page ditutup, diterangkan UI. Bukan tabel tasks admin. Gate compile-time membuat entry tersembunyi secara default; perlu keputusan aktivasi existing feature, tanpa membuat konten baru.
- Kalender: WorkspacePage.calendarDays:315–330 membaca confirmed/ongoing start/end, link ke order; empty state tersedia. Invoice: selected order with user/items.product + business settings, harga dari snapshot items; tidak menciptakan transaksi baru.
- Tarif Sewa/Tim/Tabel: tampilan query produk/users/orders, beberapa merupakan variasi data yang sama. Komponen UI: tombol notifikasi, status/checkbox contoh dan tombol disabled **sengaja showcase**, bukan update order/tugas yang diam-diam gagal. Jangan menyebutnya modul bisnis persisten.

## 6. Matriks operasi database per tabel

Matriks berikut mencakup **seluruh paket**. Ya menunjukkan operasi runtime yang mempunyai caller sekarang, termasuk backend endpoint yang client-nya belum terhubung. Hak direncanakan, belum diberikan. P=pelanggan/API, A=admin, S=staff. Tidak ada SQL provisioning pada laporan ini.

| Tabel | Fitur | Runtime SELECT | INSERT | UPDATE | DELETE | Alasan/kolom dan konteks |
|---|---|---|---|---|---|---|
| users | D0/A1/A2/G/F | Ya P/A/S sesuai query | Ya register/admin | Ya profil/password/anonymization/role | Tidak | id,name,email,password,role,phone,address,remember_token,anonymized_at; owner/recipient/lock. Fillable/policy membatasi caller; table grant bukan row guard |
| password_reset_tokens | Register/A1/A2 | Ya | Ya A1 broker | Tidak | Ya | email/token/created_at; cleanup register dan consume/reset/anonymize. Broker mengganti token lewat DELETE+INSERT |
| personal_access_tokens | Auth/A1/A2 | Ya | Ya | Ya | Ya | token lookup/tokenable, createToken, last_used_at, logout/revoke; bukan hard delete user |
| sessions | A1/A2 | Ya predicate | Tidak pada driver file | Tidak pada driver file | Ya | Hapus berdasarkan user_id, walau sesi web normal file. Driver database memerlukan review I/U tambahan |
| categories | D0/B | Ya P/A/S | Ya A/S | Ya A/S | Ya admin | name,slug,description,is_active; delete hanya jika tanpa products |
| products | D0/B/rekomendasi/D | Ya P/A/S | Ya A/S | Ya A/S; locking query | Ya admin | category_id,name,slug,description,price_per_day,stock,image,is_active,recommended_for. Riwayat order melarang delete |
| orders | D0/A2/dashboard/invoice | Ya owner P atau panel A/S | Ya P/admin | Ya payment/status/admin service | Tidak | user_id,order_number,request_key,start/end,total,status,notes,payment_due_at,payment_option,cancellation_reason |
| order_items | D0/dashboard/invoice | Ya | Ya OrderService | Tidak | Tidak | order_id,product_id,product/category snapshot,quantity,price,rental_days,subtotal |
| payments | D0 | Ya owner/operasional sesuai caller | Ya owner upload | Ya admin review | Tidak | order_id,request_key,amount,proof_path,status,bank snapshot,is_demo,review_note,reviewed_by,reviewed_at |
| business_settings | C/D0/invoice | Ya | Ya admin | Ya admin | Tidak | id=1, identity/footer, bank/payment_demo, pickup fields; API publik hanya field yang diekspos resource |
| favorites | D panel | Ya A/S | Ya A/S owner | Tidak | Ya A/S owner | user_id/product_id; toggle adalah DELETE/INSERT, bukan UPDATE |
| tasks | E1 | Ya owner panel | Ya owner panel | Ya owner panel | Ya owner panel | user_id,title,due_date,is_completed,is_starred |
| contacts | E2 | Ya panel | Ya panel | Ya panel | Ya panel | name,company,email,phone,address,notes,created_by; shared book |
| internal_messages | F | Ya via mailbox/relasi | Ya panel compose | Tidak | Tidak | sender_id,recipient_id,subject,body; tidak ada edit/hapus pesan existing |
| mailbox_entries | F | Ya owner panel | Ya compose dua row | Ya owner panel | Tidak | user_id,internal_message_id,folder,read_at,is_starred,archived_at |
| migrations | Schema installation | Tidak runtime | Tidak runtime | Tidak runtime | Tidak runtime | Hanya framework migrator. INSERT log/SELECT batch bukan pekerjaan akun app |
| cache/cache_locks | Infrastruktur | Tidak pada target driver file | Tidak | Tidak | Tidak | Driver database dapat memerlukan operasi lain; tidak diberikan berdasarkan asumsi |
| jobs/job_batches/failed_jobs | Infrastruktur | Tidak pada jalur demo yang dipetakan | Tidak pada jalur tersebut | Tidak | Tidak | Template queue sync; batching/failed-job/worker database bukan otomatis bebas query. Review sebelum aktivasi |

Perbedaan runtime/migration: 15 up() membuat 20 tabel, framework membuat migrations, menambah kolom/index/FK, dua rename kolom, MODIFY phone dan satu UPDATE backfill deadline. Tidak ada DROP/DELETE forward yang ditemukan Stage 4A.1. Operasi itu **bukan hak runtime**, dan belum dieksekusi. Suite test fresh/rollback memerlukan izin destruktif berbeda pada database testing baru.

Relasi dan cascade terverifikasi dari migration:

- products→categories RESTRICT; orders→users RESTRICT; order_items→products RESTRICT; payments→orders/reviewed_by users RESTRICT.
- order_items→orders CASCADE; favorites→users/products CASCADE; tasks→users CASCADE; mailbox_entries→users/internal_messages CASCADE.
- contacts.created_by dan internal_messages sender/recipient SET NULL pada parent delete. Anonymization tidak melakukan parent delete, sehingga cascade ini tidak dijalankan olehnya.
- sessions.user_id dan polymorphic tokenable bukan FK users pada migration terkait; pembersihan token/sesi memang dilakukan kode, bukan diasumsikan cascade.
- Composite unique orders(user_id,request_key), items(order_id,product_id), payments(order_id,request_key), favorites(user_id,product_id), mailbox(user_id,message_id). Dibuktikan dari source schema, belum dari schema integrasi aktual.

## 7. Matriks peran dan hak akses

| Aksi | Tamu API | Customer | Staff panel | Admin panel |
|---|---|---|---|---|
| Register/login/forgot/reset | Ya dengan limiter | Ya sesuai lifecycle | Login/recovery sesuai akun | Login/recovery sesuai akun |
| Katalog/availability/pickup API | Ya, walau UI Flutter utama dilindungi AuthGate | Ya | Ya jika membuka API publik | Ya |
| Profil/order/payment API | Tidak | Milik user bearer | API tidak dibatasi customer-only, tetap milik user bearer | Sama; akses panel berbeda |
| Anonymization API | Tidak | Password benar dan tanpa active order | Tidak | Tidak |
| Dashboard/stock/invoice | Tidak | Tidak | Ya | Ya |
| Create/edit kategori/produk | Tidak | Tidak | Ya menurut policy | Ya |
| Delete kategori/produk | Tidak | Tidak | Tidak | Ya bila policy/FK mengizinkan |
| Lihat daftar/detail order panel | Tidak | Tidak | Ya | Ya |
| Create order panel/changeStatus | Tidak | Tidak | Tidak | Ya |
| Bukti payment/approve/reject | Tidak | Hanya upload API owner | Tidak | Ya |
| Rekening/Identitas Usaha save | Tidak | Tidak | Tidak | Ya |
| Favorites/tasks/inbox panel | Tidak | Tidak | Ya, per owner | Ya, per owner |
| Contacts panel | Tidak | Tidak | Ya buku bersama | Ya buku bersama |
| Manage pengguna | Tidak | Tidak | Tidak | Ya; tidak demote diri/hard delete |

Bukti: L:Models/User.php:30–33 canAccessPanel, Policies/{User,Category,Product,Order}Policy.php, PaymentResource.canViewAny, PaymentService.review, PaymentController.proof, Settings.canAccess, WorkspacePage.guard. Belum menyimpulkan authorization dependency bebas bypass hanya dari visibility; efek role/CSRF/session nyata tetap UNVERIFIED.

## 8. Skenario demonstrasi pengguna

Skenario di bawah adalah prosedur **setelah** environment/data/fitur diperbaiki dan diizinkan. Data sintetis harus disepakati tim; tidak menambahkan katalog/artikel/destinasi baru otomatis. Password/link/token tidak dicatat dalam naskah atau laporan. Setiap skenario menyebut perubahan DB agar hasil dapat dibuktikan melalui UI, bukan edit SQL.

| ID/paket | Aktor dan halaman awal | Aksi/data yang dimasukkan | Respons yang diharapkan | Perubahan backend dan layar bukti | Potensi gagal; kesulitan |
|---|---|---|---|---|---|
| U1 D0 | Customer baru, Daftar | Nama/email sintetis belum dipakai, phone, password+konfirmasi di form; kemudian login | Validasi/sukses akun dibuat → login → Beranda | users/token dibuat dan reset-token dibersihkan; Profil dan Pengguna admin menampilkan user | Backend/DELETE rights, duplicate email, token storage; sedang |
| U2 D0 | Customer, Profil | Edit nama/phone, simpan | Toast berhasil, identitas berubah | UPDATE users; Profil + resource Pengguna admin | 422 atau sesi 401; rendah |
| U3 D0/B | Customer, Katalog/Detail | Search produk existing, tanggal hari ini atau ke depan, quantity tersedia | Availability valid, masuk cart dengan subtotal inklusif hari | SELECT stock/orders/items/payments; cart lokal. Katalog/detail/cart menjadi bukti sebelum reservasi | Cached catalog, unavailable dates, beberapa periode; sedang |
| U4 D0 | Customer, Cart | Satu periode untuk semua item, pilih full atau DP50, ajukan | 201 → nomor order/detail; cart kosong | INSERT orders/items, pending/deadline; order tampil di panel Pesanan | Stok berubah, idempotency conflict, harga nol; sedang |
| U5 D0 | Customer, Detail Order | Pilih gambar bukti sintetis JPG/PNG dari galeri emulator, unggah | Progress, status menunggu verifikasi; retry aman | INSERT payments + private file; panel Pembayaran melihat row | Galeri kosong, tipe/ukuran, path permissions; sedang/tinggi |
| U6 D0 | Customer, Detail sesudah admin review | Refresh; jika DP diterima, unggah pelunasan dan tunggu admin approve | DP → siap diambil setelah lunas; ongoing/completed setelah aksi admin | Payment/status diupdate admin; Riwayat, Detail dan Dashboard saling memperlihatkan state | Tidak refresh, penolakan/deadline, token dicabut; sedang |
| U7 D0 | Customer, Profil | Logout via dialog, lalu kembali login | Session lokal dibersihkan sesudah server revoke | DELETE token aktif; kembali Masuk | Token sudah dicabut membuat logout 401 saat ini; rendah setelah FL-04 |
| U8 A1 | Customer, Masuk → Lupa password | Email sintetis terdaftar, request, buka inbox lokal yang disetujui, ikuti form dan password baru | 202 generik, form reset sukses; password baru bekerja, sesi lama ditolak | reset token dibuat/dikonsumsi, users U, tokens/sessions D. Login ulang menjadi bukti, tidak membaca DB | Entry/request Flutter belum ada; mail log, APP_URL emulator, 401 recovery; tinggi, belum dapat diselesaikan sekarang |
| U9 A2 | Customer tanpa active order, Profil | Buka konfirmasi anonymization dan password di UI yang kelak disetujui | API 200, client keluar; akun lama tidak login, history admin anonim | users dianonimkan, tokens/sessions/reset-token D; orders/items/payments utuh | UI/DELETE transport belum ada; active order 409 harus ditampilkan; tinggi, belum dapat diselesaikan sekarang |
| U10 lifestyle | Customer, Beranda | Pilih tujuan existing Gunung/Pantai/Piknik, buka rekomendasi; gunakan checklist bila flag disetujui | Produk bertag sesuai, pilih beberapa barang dan satu periode → cart | SELECT catalog/availability; rekomendasi dan cart, bukan tasks DB | Tag belum terisi, checklist entry default tersembunyi; sedang |

Tidak memerlukan intervensi SQL untuk rental normal setelah persiapan. U8/U9 belum dapat selesai dari UI source sekarang; mengetik SQL atau memanggil endpoint manual tidak memenuhi demonstrasi UI yang diminta.

## 9. Skenario demonstrasi admin

| ID/paket | Aktor dan halaman awal | Aksi/data yang dimasukkan | Respons yang diharapkan | Perubahan backend dan layar bukti | Potensi gagal; kesulitan |
|---|---|---|---|---|---|
| M1 G | Admin, Pengguna | Buat akun staff sintetis, edit role/profil; coba self-demote sebagai kasus validasi | Create/edit berhasil, self-demote ditolak | I/U users; daftar/filter role dan hitungan Dashboard setelah refresh | Admin awal belum tersedia; bukan toggle active/inactive; sedang |
| M2 B | Admin/staff, Kategori/Produk | Buat kategori dan produk dummy yang disetujui; harga positif/stok/gambar/tag, edit; admin hapus produk dummy tanpa histori lalu kategori kosong | Validasi slug/relasi/stok, create/edit/delete sesuai role | I/U/D catalog, public image; panel dan Flutter setelah reload katalog | FK, rights, storage link, stale Flutter, harga nol; sedang |
| M3 C | Admin, Rekening dan Identitas Usaha | Isi data usaha/pickup yang disepakati dan mode simulasi transfer | Notice simpan, Flutter bank/pickup berubah setelah refresh | I/U business_settings id=1; Detail Order/Pickup + invoice | Identitas Usaha tidak punya entry menu, pickup boleh null, bank nyata jangan dipakai untuk simulasi; sedang |
| M4 D0 | Admin, Pembayaran | Buka bukti sintetis, reject dengan alasan; customer upload ulang, approve DP/pelunasan | Catatan koreksi → approved; order confirmed, lalu handover ketika lunas, returnEquipment | U payment/order; Flutter Detail/History, Orders, Dashboard dan Stock | Cancel tanpa payment tidak punya tombol; transfer nyata tidak diuji; sedang/tinggi |
| M5 D | Admin/staff, Produk | Klik bintang, buka Favorit, lepas favorit | Bintang/list konsisten untuk akun itu, empty state setelah dihapus | I/D favorites; panel Produk/Favorit, bukan Flutter customer | Hak kurang, salah akun/harapan sinkron pelanggan; rendah |
| M6 E1 | Admin/staff, Tugas | Tambah title/tanggal, edit, toggle selesai/star, hapus konfirmasi; cek akun staff lain | Record hanya pemilik; list/notice berubah | I/U/D tasks; halaman Tugas pemilik | Menu tersembunyi, due-date validasi, belum ada kartu Dashboard; sedang setelah entry diperbaiki |
| M7 E2 | Admin/staff, Kontak | Tambah kontak sintetis, edit email/phone, cari, hapus konfirmasi | Shared book sesuai label, validasi form dan empty state | I/U/D contacts; halaman Kontak dibuka akun panel lain | Menu tersembunyi; data bersama jangan dipresentasikan private; sedang |
| M8 F | Dua akun admin/staff, Kotak Masuk | A compose ke B dengan subject/body; B membaca/star/archive/unread; A melihat sent | Dua mailbox, read milik B berubah; arsip dapat dipulihkan | I internal_messages/mailbox, U mailbox; Inbox A/B | Hanya satu akun panel, customer recipient invalid, salah klaim read receipt; sedang |
| M9 pendukung | Admin/staff, Kalender/Invoice/Stock | Pilih periode, buka order/invoice terkait dan refresh Dashboard | Schedule start/end benar, snapshot harga, stock sesuai availability | SELECT saja; Calendar/Invoice/Stock/Dashboard | Menu kalender tersembunyi, mismatch expired pending, info usaha belum terisi; sedang |

Data awal wajib: satu administrator yang dapat login, akun panel kedua untuk inbox, katalog existing yang aktif beserta harga positif/stok dan tag bila rekomendasi didemokan, business settings/pickup yang disepakati, gambar produk, serta gambar bukti **sintetis** di galeri emulator. Admin pertama harus disiapkan melalui tindakan bootstrap berizin; jangan mempromosikan akun lewat edit DB manual pada saat presentasi. Row tasks/contacts/messages dapat dibuat lewat UI yang sudah ada setelah entry dapat diakses. Tidak mengimpor data pribadi/transaksi/bukti sumber.

## 10. Temuan UX dan integrasi

| ID | Fakta terverifikasi dan kasus konkret | Dampak/rekomendasi berbasis bukti | Rujukan |
|---|---|---|---|
| FL-01 | Launcher memakai sibling frontend/backend yang tidak ada, Dart bin/server.dart, port8081; run-local memakai Chrome; prepare-android memaksa8081 | P0 jalur demo keliru. Rancang launcher kandidat Laravel+Android port8000 setelah izin; pertahankan default api_config yang sudah sesuai | F:tool/start-local-api.ps1:3–25; run-local.ps1:7–10; prepare-android.ps1 bagian akhir; lib/config/api_config.dart:9–14 |
| FL-02 | Lupa password hanya validate/no-op dan validator return null; login tidak menautkannya | P1 A1 tidak selesai. Hubungkan route/repository/submit/validasi dan feedback ke endpoint existing; tidak membuat OTP baru | F:screens/forgot_password/components/forgot_pass_form.dart:41–70; sign_form.dart:105–128; L:routes/api.php:18–19 |
| FL-03 | DELETE account tersedia backend, tidak ada UI/repository/client DELETE | P1 A2 tidak dapat didemokan dari pelanggan. Perlu keputusan konfirmasi/anonymization UI existing profile dan invalidasi state setelah sukses | F:lib/screens/profile/profile_screen.dart menu; auth/api/auth_api_service.dart:36–41; L:AccountController.destroy |
| FL-04 | 401 request biasa tidak memutakhirkan AuthController; signOut clear lokal hanya setelah POST sukses | P1 setelah reset/revoke, user tetap tampak login dan logout berulang gagal. Tangani invalid token lintas request dan kasus logout token sudah tidak sah | F:auth/api/api_auth_repository.dart:89–101,203–206; auth_api_service.dart:54–71; auth_controller.dart:60–74; auth_gate.dart:12–18 |
| FL-05 | Produk boleh price=0; OrderService membuat order total0/pending; can_pay false, StorePaymentRequest min1, handover UI hanya row approved payment | P1 order gratis tidak punya jalur handover normal. Tim pilih apakah harga0 dilarang atau alur gratis disepakati; jangan menambah payment palsu/SQL manual | L:ProductResource form:62; OrderService:70–82; Http/Resources/OrderResource:22–26; StorePaymentRequest:29–31; PaymentResource:91–101 |
| FL-06 | Orders hanya View; cancel action berada di PaymentResource per row payment | P1 order pending tanpa payment tidak bisa dibatalkan manual lewat UI tersebut, dapat menghalangi A2. Tinjau penempatan pemanggilan service cancel existing; jangan bergantung menjalankan scheduler tanpa izin | L:OrderResource.table recordActions; PaymentResource cancelOrder:103–108; OrderStatusService:14–23 |
| FL-07 | Cart mengizinkan beberapa periode; repository menolak saat submit | P2 UX dead end checkout. Samakan aturan satu periode lebih awal atau sepakati split-order; jangan mengarang split sekarang | F:GlobalState._validateSelection/addToCart; ApiAuthRepository.submitOrder:148–151; CartScreen:204–230 |
| FL-08 | Dashboard reserved query tidak menyaring deadline/payment; StockAvailability menyaring expired pending tanpa payment | P1 konsistensi: order pending hari ini, deadline lewat, tanpa payment masih menekan dashboard available tetapi API sudah melepas stok. Gunakan satu aturan reservasi, bukan mengedit status manual agar angka cocok | L:DashboardReport:47–58; StockAvailability:68–79 |
| FL-09 | Todo/Contacts/Settings serta Calendar/Pricing/Team/DataTable/UiElements menyembunyikan navigasi; tidak ditemukan entry pengganti | P1 untuk E1/E2/C yang wajib, P2 pendukung lainnya. Sepakati entry menuju page existing; jangan membuat halaman baru atau mengubah navigasi saat audit | L:app/Filament/Pages/{Todo,Contacts,Settings,Calendar,Pricing,Team,DataTable,UiElements}.php:7; AdminPanelProvider discovery/navigation |
| FL-10 | Katalog dimuat saat komposisi app; pemanggilan loadProducts langsung tidak ada refresh sukses periodik di layar normal; detail memakai snapshot | P1 untuk demo B→pelanggan: edit/create product admin dapat tidak muncul/harga lama sampai katalog dimuat ulang. Ada retry ketika error dan query filter availability, tetapi bukan invalidasi umum. Tentukan refresh data setelah perubahan; jangan menyebut sinkron real-time | F:main.dart:71–72; GlobalState.loadProducts:145; ProductsScreen build/onRetry; DetailsScreen:180–192 |
| FL-11 | Checklist Home gated flag default false, sedangkan implementasi sudah ada | P2 untuk demonstrasi seluruh source existing. Setujui aktivasi gate yang sudah tersedia pada tahap konfigurasi terpisah; tidak menciptakan konten Home baru | F:home_screen.dart:19,56; DestinationRecommendations:66–78; EquipmentChecklist._addSelections |
| FL-12 | FavoriteScreen Flutter adalah alias katalog; API tidak mempunyai favorite routes | P2 batas produk: jangan menjanjikan favorit pelanggan atau sinkron bintang admin. Fitur favorit existing dapat didemo panel; customer extension perlu keputusan tim | F:favorite_screen.dart:5–10; Product.fromJson; L:routes/api.php |
| FL-13 | Request publik mengizinkan status=inactive dan index mengembalikannya, tetapi detail/availability inactive ditolak | P2 status aktif tidak konsisten untuk API publik. Tentukan kebijakan visibilitas; jangan menyimpulkan inactive tersembunyi hanya karena default active | L:ProductIndexRequest.rules:19; ProductController.index:18–19/show:36; ProductAvailabilityController.show:18 |
| FL-14 | OrderResource mengirim cancellation_reason, Flutter Order.fromApi tidak menyimpannya | P2 pengguna melihat dibatalkan tanpa alasan yang tersedia. Tinjau pemetaan/display informasi existing | L:Http/Resources/OrderResource.toArray; F:models/Order.dart:149–196 |
| FL-15 | Template mailer log, APP_URL loopback laptop; 202 tidak membuktikan email terkirim | P1 A1 butuh inbox/transport lokal yang dapat didemo dan link reachable dari perangkat pembuka. Jangan membaca reset link dari log sebagai solusi presentasi | L:.env.example:6,28; config/mail.php:17; Notifications/ResetCustomerPassword:27–31 |
| FL-16 | Reg backend menerbitkan token, client register membuangnya dan kembali login | P2 lifecycle token tidak terpakai tersisa sampai pencabutan menyeluruh. Putuskan kontrak register-session; bukan bukti serangan atau kebocoran token nyata | L:AuthController:25; F:ApiAuthRepository.register:105–112; SignUpForm:59–62 |

State yang **sudah tersedia dan perlu dipertahankan**: loading/error/retry/empty katalog, cart kosong, invalid detail arguments, history tanpa data, placeholder gambar, conflict-stock dialog, submit busy, payment retry/progress, empty mailbox/favorites, panel query-error fallback, validasi form dan konfirmasi delete. Tidak ditemukan dasar untuk menuduh seluruh halaman kosong tanpa empty state.

Evaluasi layout emulator, keyboard, scroll, kontras, clipping teks, ukuran tap dan focus visual belum dilakukan. F:main.dart:105–120 membatasi kanvas ke lebar430; ini fakta constraint, bukan bukti semua responsive layout benar. Tidak membuat desain, mockup, halaman atau screenshot baru.

## 11. Keamanan dan risiko data

- **Isolasi belum aktif.** Tidak ada `.env`/vendor kandidat; template DB integrasi bukan bukti koneksi. Bukti MySQL existing hanya dari dokumen. Tidak menggunakan campnesia/campnesia_testing untuk memvalidasi UI. Jangan menjalankan launcher/seeder/test sebelum target dan privilege disetujui.
- **Testing masih salah sasaran.** phpunit.xml:26–33 dan tests/TestCase.php:14–15 mengunci nama testing lama; concurrency worker/fixture yang telah diaudit Stage4A.2 juga demikian. Hasil itu dipakai sebagai konteks, tidak menjalankan atau membaca data test. campnesia_integration_testing tetap target terpisah yang direncanakan.
- **Bukti pembayaran private.** PaymentController.proof memeriksa admin dan response no-store/nosniff; storage local berada app/private. Tidak membaca file bukti. Verifikasi path, izin filesystem, temporary upload dan perilaku image picker memerlukan tahap berizin.
- **Data pribadi tidak diperlukan untuk demo.** Gunakan user/kontak/pesan sintetis. CRUD shared contacts adalah akses operasional yang perlu dijelaskan; grant app per tabel tidak membatasi row/role sendiri.
- **Anonymization bukan hard delete/purge semua data.** Riwayat dipertahankan melalui FK; jangan menjanjikan penghapusan seluruh record ataupun kepatuhan privasi yang belum diaudit.
- **Native lokal memakai HTTP yang direncanakan.** Debug network XML mengizinkan 10.0.2.2,localhost,127.0.0.1 serta satu alamat LAN; release/profile tidak memiliki konfigurasi debug yang sama. Bukan bukti semua mode build bisa HTTP. Tidak membuka port/firewall atau menambah host di audit.
- **Secret executor tetap desain.** Tidak ada helper/vault verification baru. Blocker/no-overwrite/TLS/identitas pada Stage4A.2 belum terselesaikan oleh perluasan scope lifecycle. Jangan menaruh secret provisioning pada source, laporan, argv, reset log atau fixture.
- **No delete histori tetap tidak sama dengan kebal data rusak.** UPDATE orders/payments/users dapat memodifikasi data penting; runtime tidak mendapat DDL dan semua tindakan tetap lewat validation/policy/transaction. Cascade FK masih harus dipahami sebelum mengizinkan parent delete.

## 12. Prioritas P0–P3

| Prioritas | Kelompok | Dasar dan tindakan yang perlu direncanakan |
|---|---|---|
| P0 | Environment kandidat belum runnable | `.env` dan vendor/autoload tidak ada; provisioning/schema/dependency belum diizinkan. Selesaikan desain secret/isolasi dan persetujuan langkah persiapan, bukan mencoba aplikasi pada schema lama |
| P0 | FL-01 launcher | Jalur backend/port/perangkat salah untuk demo Android+Laravel |
| P1 | FL-04 sesi | Reset/revoke dapat membuat UI terjebak login/logout; menjadi dependensi A1/A2 |
| P1 | FL-02,03,15 lifecycle | Permintaan reset, email/link dan anonymization belum tersambung ke UI pelanggan |
| P1 | FL-05,06 order/payment | Harga nol dan pembatalan tanpa payment menghambat penyelesaian rental/lifecycle |
| P1 | FL-08,10 konsistensi | Angka stok antarhalaman dan katalog setelah admin edit tidak mempunyai satu perilaku data yang sama |
| P1 | FL-09 entry C/E1/E2 | Fitur wajib ada di source tetapi tidak dapat ditemukan dari menu normal |
| P2 | FL-07 checkout | Tolak/samakan periode lebih awal berdasarkan keputusan aturan bisnis |
| P2 | FL-11,12,13,14,16 | Gate checklist, batas favorit, inactive catalog, alasan cancellation, kontrak token register |
| P2 | G/status user dan inbox receipt | Jelaskan role/anonymization versus active toggle; status mailbox sendiri versus read receipt penerima. Tidak otomatis menambah fitur |
| P3 | Pendukung tampilan/dokumentasi | Inventaris template OTP/complete-profile dan showcase, petunjuk demo/refresh, penamaan mode simulasi. Visual detail belum diberi vonis tanpa pengujian |

P1 tidak berarti semua fitur panel rusak. CRUD tugas/kontak/pesan memiliki jalur query yang jelas; prioritasnya mengatasi entry, environment dan hak tepat agar seluruh scope dapat dibuktikan. Fitur pendukung tidak dibuang hanya untuk mengurangi pekerjaan.

## 13. Dependensi dan urutan implementasi

1. **Keputusan scope existing dan permukaan UI:** semua paket tetap ada; tentukan panel sebagai UI favorit/tugas/kontak/inbox existing, serta apakah ada harapan customer yang melampaui source. Setujui gate checklist, entry menu tersembunyi, aturan harga nol/satu periode dan tempat cancel.
2. **Pengamanan environment:** selesaikan blocker executor/secret/transport dan preflight terpisah. Setujui dependency, environment, provisioning dua schema/akun dan migration forward secara berurutan; jangan menjalankan test lama. Migrator tidak dipakai runtime.
3. **Launcher Android+Laravel:** satukan sibling frontend/backend, port8000, URL10.0.2.2, debug networking dan startup yang tidak memicu install/migration/seeder otomatis. Jalankan hanya setelah izin aplikasi.
4. **Auth/session lebih dahulu:** FL-04, kontrak register, sanitasi error; baru A1/A2 agar revoke tidak meninggalkan state client salah. Reset transport/URL dipilih tanpa membaca secret dari log.
5. **Rental dan data konsisten:** stock rule dashboard/API, harga/period, cancel service access, refresh katalog, payment retry dan status. Pertahankan perhitungan server, locks, idempotency, private proof dan histori.
6. **Panel lifestyle lengkap:** entry C/E1/E2 dan pendukung existing, hak seluruh paket, role fixtures sintetis, uji manual fitur D/F/G pada akun berbeda setelah izin. Tidak membuat modul baru.
7. **Isolasi test:** ganti seluruh target/guard/worker secara konsisten setelah persetujuan; bahas DELETE/DDL/DROP testing tersendiri. Test dan concurrency hanya schema baru disposable, tidak paralel dengan demo.
8. **Data dan rehearsal:** siapkan admin/staff/katalog/settings/gambar sintetis yang disepakati, lakukan skenario U/M berurutan dengan verifikasi UI+metadata yang diizinkan, kemudian audit visual emulator. Catat hasil runtime nyata, bukan mengubah label audit statis menjadi “lulus”.

Setiap kelompok memerlukan: penjelasan masalah/file/risiko → persetujuan → implementasi → pengujian berizin → laporan. Tidak memindahkan semua temuan menjadi satu perubahan besar.

## 14. Rekomendasi revisi privilege runtime

Dengan seluruh paket wajib, kebutuhan praktis final pada **campnesia_integration saja**, akun app terpisah, adalah matriks berikut. Ini **bukan SQL executable** dan bukan grant yang telah ada:

| Kelompok tabel | Hak yang diusulkan |
|---|---|
| users, orders, payments, business_settings | SELECT, INSERT, UPDATE |
| password_reset_tokens | SELECT, INSERT, DELETE |
| personal_access_tokens | SELECT, INSERT, UPDATE, DELETE |
| sessions | SELECT, DELETE untuk cleanup A1/A2 pada driver file |
| categories, products | SELECT, INSERT, UPDATE, DELETE sesuai policy admin/staff |
| order_items | SELECT, INSERT |
| favorites | SELECT, INSERT, DELETE |
| tasks, contacts | SELECT, INSERT, UPDATE, DELETE |
| internal_messages | SELECT, INSERT |
| mailbox_entries | SELECT, INSERT, UPDATE |

Delapan kebutuhan DELETE: personal_access_tokens, password_reset_tokens, sessions, categories, products, favorites, tasks, contacts. Tidak ada UPDATE reset-token/favorites, DELETE users/orders/order_items/payments/internal_messages/mailbox_entries, atau runtime access migrations. sessions I/U dan cache/queue tables hanya bila driver efektif database benar-benar dipilih dan diaudit; tidak diberikan otomatis. Hak UPDATE products juga mendukung locking read sehingga tidak dihapus hanya karena stok tidak sedang diedit.

Tidak ada hak global, DDL, role, GRANT OPTION, akses schema existing/testing atau DROP runtime. Akun migrator tetap pada rencana forward Stage4A.1 tanpa DROP. Akun test tetap hanya schema campnesia_integration_testing; SELECT/INSERT/UPDATE awal tidak cukup untuk suite fresh/rollback dan DELETE lifecycle. Hak destruktif testing perlu persetujuan terpisah; tidak meminjam akun migrator demo.

Grant yang lebih lengkap **tidak** menyelesaikan FL-02/03/08/09 atau kekurangan environment. Backend endpoint A1/A2 yang sudah ada tetap membutuhkan privilege di atas bila diaktifkan, meskipun UI belum tersambung. Tidak ada perintah provisioning disertakan atau dijalankan pada tahap ini.

## 15. Hal yang belum dapat diverifikasi

| Aspek | Alasan UNVERIFIED |
|---|---|
| MySQL hidup, instance/objects/grant aktual dan schema integrasi | Tidak membuka koneksi; metadata historis bukan preflight sekarang |
| Schema target memenuhi seluruh kolom/FK/index | Migration source diperiksa, belum diaplikasikan pada schema integrasi |
| Dependency, PHP/Flutter SDK, build/lint/test lulus | Tidak menjalankan binary/toolchain atau menginstal dependency |
| Route Livewire/Filament aktual, URL page tersembunyi, policy/package rendering | Dependency/aplikasi tidak dijalankan; tidak menggunakan route:list |
| Host8000, firewall, emulator, secure storage, cookie web dan native networking | Tidak menjalankan server/emulator atau request; debug manifest hanya bukti konfigurasi source |
| Kesesuaian gambar produk/bukti dan permissions/upload nyata | Tidak membaca bukti/data storage atau menjalankan image picker/upload |
| Email diterima, reset link reachable/expiry/timezone dan CSRF nyata | Tidak ada service email/browser/HTTP; log token tidak dibaca |
| No overwrite vault dan executor/TLS | Bukan ruang lingkup eksekusi, tetap blocker desain sebelumnya |
| UX visual/keyboard/scroll/accessibility/responsive | Audit statis tanpa screenshot/aplikasi, tidak mengarang hasil visual |
| Transaksi/locking/idempotency benar di MySQL saat concurrency | Source mendukung mekanisme, belum diuji di akun/schema terisolasi |

Pencarian metadata IDE frontend `.vscode/launch.json` dan `.run` tidak menemukan path tersebut; audit tidak menganggap konfigurasi IDE yang tidak ada itu siap. Launcher file yang memang tersedia sudah ditelusuri. Tidak membaca repository pembanding untuk menutup gap atau mengambil patch G-F.

## 16. Kesimpulan dan gerbang persetujuan

**Seluruh scope lifestyle existing dipertahankan dalam rencana; demo lengkap masih memiliki blocker P0/P1 dan belum boleh dinyatakan berhasil.** Bukti cukup untuk menyetujui kelompok perbaikan secara konkret, bukan menjalankan provisioning atau mengaktifkan semua perubahan sekaligus.

Keputusan berikut yang perlu persetujuan: permukaan demo panel versus pelanggan; entry halaman existing yang disembunyikan; aktivasi checklist; aturan harga nol/periode/cancel; kontrak sesi/A1/A2 dan email lokal; privilege seluruh paket; executor/secret/transport; isolasi testing dan data sintetis. Tidak mengusulkan konten destinasi/artikel/komunitas/event/paket rental baru atau redesign Home.

Rekomendasi tahap berikut: finalisasi keputusan tersebut, lalu satu kelompok **persiapan environment/launcher** dengan daftar file/risiko dan persetujuan terpisah; setelah itu auth/lifecycle dan rental sebelum rehearsal seluruh modul. Jangan memakai SQL manual untuk membuat demonstrasi seolah alur UI selesai.

### Verifikasi integritas

Snapshot awal mencakup **812 file kandidat sebelumnya**, mengecualikan `.git` dan path laporan baru, dengan gabungan path relatif serta SHA-256 isi:

`dde176600b02e53825c014b7685ff8cf8ee5391a3d5343b0f9d1c6e3eda5bdf0`

Pembandingan akhir berhasil: **812 file kandidat sebelumnya mempunyai digest gabungan identik dengan snapshot awal**. Hanya laporan baru ini ditambahkan. Laporan mencakup 16 bagian, 16 temuan integrasi, 10 skenario pengguna dan 9 skenario admin. Pemeriksaan teks tidak menemukan assignment credential, URI bercredential, private key atau blok SQL executable; review isi tidak menemukan nilai password/token/link reset aktual atau data pribadi yang disalin. Tidak mengubah source/config/migration/report lama/database/backup. Tidak ada koneksi MySQL, test, migration, seeder, aplikasi atau operasi Git.

**STOP: audit selesai secara statis; menunggu persetujuan eksplisit pengguna sebelum perubahan atau eksekusi tahap berikutnya.**
