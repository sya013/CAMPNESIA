# Audit autentikasi dan integrasi CAMPNESIA

Tanggal pemeriksaan: 10 November 2026. Audit berdasarkan kode dan pengujian pada workspace ini, bukan asumsi bahwa seluruh fitur sudah memakai API.

## 1. Backend autentikasi lokal

Sudah tersedia dan dapat digunakan: `backend/bin/server.dart` menjalankan server HTTP Dart; `backend/lib/auth_server.dart` menyediakan autentikasi dan SQLite. Backend yang ada dipertahankan tanpa perubahan kode runtime, skema, atau dependency.

| Method | Endpoint | Perilaku yang tersedia |
| --- | --- | --- |
| GET | `/health` | Status layanan dan versi API |
| POST | `/api/v1/auth/register` | Validasi lima field, simpan akun, tanpa membuat sesi |
| POST | `/api/v1/auth/login` | Periksa akun/password, buat sesi |
| GET | `/api/v1/auth/session` | Pulihkan profil dari sesi yang valid |
| POST | `/api/v1/auth/logout` | Cabut sesi dan hapus cookie |
| POST | `/api/v1/auth/profile` | Perbarui nama dan nomor telepon |
| GET/POST | `/api/v1/auth/orders` | Ambil/simpan pengajuan sewa milik akun |

Pemeriksaan awal `http://127.0.0.1:8081/health` gagal tersambung: server pada port bawaan sedang tidak berjalan. Ini berbeda dari tidak tersedianya implementasi API. Pengujian backend menjalankan HTTP sungguhan pada port sementara dengan database pengujian; hasil tersebut bukan klaim bahwa server pengembangan port 8081 sedang aktif.

## 2. Penggunaan API oleh Flutter

Sudah diimplementasikan. `lib/main.dart` memakai `ApiAuthRepository` secara bawaan. Form Register/Login memanggil `AuthController`, lalu repository mengirim JSON ke endpoint yang sesuai. Tidak ada fallback otomatis ke akun demo saat API gagal dihubungi.

Registrasi berhasil mengarahkan ke Login dengan email terisi dan password kosong. `AuthController.register` tidak memasang pengguna sebagai sesi aktif. Login yang berhasil membuka aplikasi; logout menunggu pencabutan sesi dan penghapusan penyimpanan sebelum menghapus riwayat navigasi dan membuka Login. `AuthGate` melindungi halaman privat.

## 3. Penyimpanan akun dan sesi

Registrasi yang dikonfirmasi API tersimpan pada tabel `users` di SQLite server. Lokasi bawaan, jika server dijalankan dari `backend/`, adalah `backend/.data/auth.sqlite`; file tersebut sudah ada pada workspace. Akun tetap tersedia setelah server dimulai ulang selama database dipertahankan. Audit ini tidak membaca identitas akun pribadi atau mendaftarkan akun uji ke database tersebut. Persistensi diverifikasi menggunakan database sementara yang ditutup dan dibuka kembali.

- Email dinormalisasi dengan trim/lowercase, tidak dibatasi ke Gmail. Constraint `UNIQUE` dan validasi server menolak duplikasi, termasuk permintaan bersamaan.
- Pengguna memilih password pada registrasi, dengan konfirmasi dan panjang 8–128 karakter. Password salah maupun email yang belum terdaftar menghasilkan HTTP 401; login tidak membuat akun.
- Server menyimpan hash PBKDF2-HMAC-SHA256 dengan salt acak dan 600.000 iterasi pada runtime. Password plaintext tidak disimpan permanen pada Flutter maupun database.
- Native menyimpan bearer token melalui `flutter_secure_storage`. Web memakai cookie HttpOnly/SameSite Strict melalui HTTP client dengan credentials; bukan token di localStorage/shared_preferences.
- Sesi server berlaku tujuh hari dan menyimpan hash token. Logout mencabut sesi. Bila request logout atau penghapusan penyimpanan gagal, UI menampilkan kegagalan dan tidak mengklaim logout sudah selesai.

## 4. Data yang masih lokal atau simulasi

| Bagian | Sumber sebenarnya | Batasan |
| --- | --- | --- |
| Akun, login, sesi | API dan SQLite | Perlu server aktif dan konfigurasi koneksi sesuai perangkat |
| Profil | Data sesi/API; edit melalui API | Edit saat ini untuk nama/telepon |
| Pesanan/checkout | API, tabel `rental_orders`, terpisah per akun | Pengajuan sewa sudah tersimpan; belum alur pembayaran/admin lengkap |
| Katalog, gambar, rating, stok di Flutter | `demoProducts` pada `lib/models/Product.dart` | Belum diambil dari endpoint katalog/inventaris |
| Produk pada server | Empat data contoh di `rental_products` | Server memeriksa tarif, tetapi belum reservasi stok berdasarkan tanggal |
| Keranjang, pencarian, filter | `GlobalState` dalam memori | Hilang saat restart; keranjang dibersihkan saat akun berganti/logout |
| Pembayaran dan pemeriksaan admin | Belum ada integrasi lengkap | Status pengajuan awal menunggu admin; belum pembayaran terverifikasi |
| Pemulihan password/verifikasi email/OTP | Belum terhubung sebagai autentikasi lengkap | Validasi format email bukan verifikasi kepemilikan alamat |
| Demo autentikasi lama | `lib/auth/demo/`, opt-in `CAMPNESIA_DEMO=true` | Akun presentasi tetap, bukan registrasi. Hanya marker/profil demo disimpan di preferences; bukan akun database |

Mode demo lama sudah ada sebelum audit, dinonaktifkan secara bawaan, dan tidak menggantikan autentikasi backend. Tidak dibuat simulasi baru karena API autentikasi tersedia. Untuk pengujian aturan wajib registrasi, gunakan `CAMPNESIA_DEMO=false`.

## 5. Perubahan minimum pada audit ini

Pemisahan yang sudah ada dipertahankan dan dilengkapi:

| Lapisan | File/peran |
| --- | --- |
| UI | Form Login/Register dan Profil yang ada; desain dipertahankan |
| Model pengguna | `lib/models/auth_user.dart`; tetap diekspor dari kontrak lama agar pemakai lama kompatibel |
| State management | `lib/auth/auth_controller.dart` dengan Provider |
| Repository | `lib/auth/auth_repository.dart` dan `lib/auth/api/api_auth_repository.dart`: kontrak, pemetaan model, pengelolaan sesi |
| API service | `lib/auth/api/auth_api_service.dart`: HTTP/JSON, timeout, pemetaan error server; dipisahkan dari repository |
| Konfigurasi server | `lib/config/api_config.dart`: satu base URL dari environment; tidak ditulis pada setiap halaman |
| Penyimpanan sesi | `lib/auth/api/session_token_store.dart` dan cookie web yang sudah ada |

Normalisasi URL kini juga berlaku pada URL yang diinjeksikan: `https://server/development/api/v1` tetap menuju `/development/api/v1/auth/...`, meskipun tanpa slash terakhir. Konfigurasi yang bukan URL HTTP/HTTPS absolut atau mengandung kredensial/query/fragment ditolak sebelum mengirim data login.

Backend runtime, desain Login/Register, Katalog, Keranjang, Checkout, dan Profil tidak dirombak. Tidak ada commit atau push Git.

## Menjalankan integrasi lokal

Cara yang sudah tersedia dari root proyek:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\run-local.ps1
```

Launcher menyiapkan backend dan membuka Chrome pada `http://localhost:8080`. CORS bawaan backend mengizinkan `http://localhost:8080` dan `http://127.0.0.1:8080`. Port web acak memerlukan penyesuaian allowlist backend.

Untuk mengganti server, gunakan Dart define Flutter pada saat aplikasi dijalankan/dibangun:

```text
--dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8081/api/v1/ --dart-define=CAMPNESIA_DEMO=false
```

Web secara bawaan mengikuti host halaman dengan port API 8081; gunakan host konsisten untuk cookie. Android Emulator secara bawaan memakai `10.0.2.2`. HP fisik dapat memakai `tool/prepare-android.ps1 -Run` dengan ADB reverse dan API `127.0.0.1`. Backend tetap bind loopback; alamat jaringan lain memerlukan konfigurasi host/origin yang sesuai. Lihat [panduan koneksi lokal](local-auth.md) untuk detail. Perubahan Dart define memerlukan restart penuh.

Environment backend yang sudah tersedia: `CAMPNESIA_HOST`, `CAMPNESIA_PORT`, `CAMPNESIA_DATA_DIR`, `CAMPNESIA_ALLOWED_ORIGINS`, dan `CAMPNESIA_SECURE_COOKIES`. Lokasi data relatif mengikuti working directory proses server. Backend lokal ini belum keseluruhan backend bisnis/produksi yang direncanakan.

## Verifikasi

- `flutter test --no-pub --reporter expanded`: **74 tes lulus**, termasuk regresi navigasi autentikasi, katalog, keranjang, checkout, pesanan, dan profil.
- `dart test --reporter expanded` dari `backend/`: **5 tes lulus**, termasuk persistensi akun dan sesi.
- `flutter analyze --no-pub`: **tanpa error/warning**, tersisa 8 lint informasional pada file lama di luar perubahan; exit code 1 karena lint tersebut.
- `dart analyze` dari `backend/`: **No issues found**.
- `git diff --check`: lulus.

Tes tambahan mencakup URL dengan prefix tanpa slash terakhir, penolakan konfigurasi URL tidak valid, kegagalan koneksi tanpa fallback, dan penolakan login tanpa sesi baru. Tes HTTP backend memeriksa registrasi tanpa cookie/token, duplikasi email case-insensitive, akun belum terdaftar, password salah, serta cookie/token dan logout. Email Gmail, Yahoo, Outlook, domain perusahaan, serta domain kampus diuji.

Tes Flutter menggunakan HTTP mock; tes backend menggunakan server HTTP sungguhan dan database sementara. Kombinasi ini tidak menggantikan uji manual end-to-end pada perangkat/browser dengan server pengembangan aktif.
