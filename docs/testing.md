# Status dan cakupan pengujian

Catatan diperbarui 23 November 2026. Pernyataan lama bahwa semua test hanya disalin dan belum ada pengujian kandidat tidak lagi dipakai sebagai status keseluruhan: Session Fix 1–4, perbaikan harness restore, dan audit layout sudah ditambahkan ke workspace.

Dalam permintaan pembaruan dokumentasi ini, pengguna melaporkan **hasil gabungan 43/43 test lulus** dan **layout audit 39/39 lulus**. Hasil tersebut dicatat sebagai eksekusi yang telah dijalankan menurut laporan pengguna, bukan sebagai eksekusi baru oleh penyunting dokumen. Pemeriksaan kali ini hanya membaca source/test; tidak menjalankan test, analyzer, build, aplikasi, migrasi, instalasi, atau operasi Git.

## Hasil yang sudah dijalankan dan lulus

| Kelompok | Hasil yang dilaporkan | Batas bukti |
| --- | --- | --- |
| Gabungan transport dan Session Fix 1–4 | **43/43 lulus** | Diberikan pengguna dalam percakapan pembaruan dokumentasi. Jumlah sesuai 43 kasus pada empat file di bawah. Transkrip perintah, waktu eksekusi, versi SDK, exit code, dan log mesin belum dicocokkan dalam audit dokumentasi ini. |
| Layout dan keyboard | **39/39 lulus** | Diberikan pengguna dalam percakapan yang sama. Matriks source adalah 13 route × 3 skala teks. Ini widget test dengan fixture, bukan QA seluruh aplikasi pada perangkat nyata. |

Jangan menganggap dua hasil tersebut sebagai kelulusan seluruh suite Flutter/backend. Tidak diasumsikan keduanya dijalankan dalam satu perintah atau environment yang identik.

Rincian kelompok gabungan 43 kasus, berdasarkan deklarasi dan parameterisasi test yang diperiksa:

| File | Jumlah kasus | Cakupan |
| --- | --- | --- |
| [auth_api_service_test.dart](../frontend/test/auth_api_service_test.dart) | 8 | Status 401 dan pesan/field errors; HTML/plain text, kosong, JSON rusak/non-object; keberhasilan JSON dan error format non-401. Beberapa variasi body diuji dalam satu kasus, bukan dihitung sebagai test terpisah. |
| [session_generation_test.dart](../frontend/test/session_generation_test.dart) | 10 | 401 bersamaan JSON/multipart, cleanup retry, antrean storage, stale response setelah login baru, mode bearer/cookie, profil terlambat, restore/logout, dan pagination. |
| [session_expiry_lifecycle_test.dart](../frontend/test/session_expiry_lifecycle_test.dart) | 8 | Initialization bersama, dispose/listener, expiry sekali, busy lock operasi baru, revision akun yang sama, logout terlambat, navigasi stack/dialog, pembatalan redirect, dan pergantian provider. |
| [offline_session_restore_test.dart](../frontend/test/offline_session_restore_test.dart) | 17 | Offline restore, retry sukses/gagal dan berbagi Future, timeout/5xx/401/error respons, native tanpa token, cookie, respons lama setelah login/logout, generasi repository terbaru, dan tombol retry. |
| **Total** | **43** | Hasil gabungan dilaporkan **43/43 lulus**. |

## Cakupan layout audit 39/39

[layout_audit_test.dart](../frontend/test/layout_audit_test.dart) mendefinisikan 39 kasus pada viewport **360×640**, dengan skala teks **1,0; 1,3; dan 2,0**. Daftar 13 route dicocokkan dengan route terdaftar selain shell `/`, termasuk route legacy yang masih terdaftar:

| Layar | Skala teks yang diaudit |
| --- | --- |
| Splash | 1,0 / 1,3 / 2,0 |
| Masuk | 1,0 / 1,3 / 2,0 |
| Daftar | 1,0 / 1,3 / 2,0 |
| Lupa kata sandi | 1,0 / 1,3 / 2,0 |
| Sukses masuk | 1,0 / 1,3 / 2,0 |
| Lengkapi profil | 1,0 / 1,3 / 2,0 |
| OTP | 1,0 / 1,3 / 2,0 |
| Beranda | 1,0 / 1,3 / 2,0 |
| Katalog | 1,0 / 1,3 / 2,0 |
| Detail peralatan | 1,0 / 1,3 / 2,0 |
| Keranjang | 1,0 / 1,3 / 2,0 |
| Riwayat pesanan | 1,0 / 1,3 / 2,0 |
| Profil | 1,0 / 1,3 / 2,0 |

Pemeriksaan mencakup error layout/overflow saat pembukaan halaman, pengguliran hingga batas konten, reset scroll, serta perpindahan fokus. Tab dikirim sebagai event keyboard nyata untuk menjangkau kontrol aktif yang terbangun; fokus tidak boleh berhenti pada scope atau keluar ke route tidak aktif. Shift+Tab memeriksa bahwa fokus tetap pada route sekarang. Test tidak mengaktifkan seluruh tombol atau mengirim seluruh form.

Shell `/` mempunyai test responsif/navigasi pada [shop_responsive_test.dart](../frontend/test/shop_responsive_test.dart) dan [theme_foundation_test.dart](../frontend/test/theme_foundation_test.dart); keduanya bukan bagian dari angka 39. Halaman detail pesanan, konfirmasi pesanan, checklist, seluruh kondisi error/loading, serta seluruh dialog tidak otomatis tercakup oleh matriks 13 route ini. Kelulusan layout tidak membuktikan endpoint lupa password/OTP berfungsi, pemeriksaan screen reader, kesesuaian visual manual, atau seluruh kriteria aksesibilitas.

## Koreksi harness restore yang sudah tersedia

Dua kegagalan sebelumnya pada `offline_session_restore_test.dart` ditelusuri ke test harness:

- Konflik `MaterialApp.home` dan route `/` dikoreksi menjadi `initialRoute` sign-in dengan kedua route yang sesuai.
- Timeout kasus tanpa native session berasal dari teardown stream single-subscription yang belum pernah dilanggan. Subscription sementara dibatalkan sebelum menunggu `requests.close()`; buffering dan iterator yang sudah digunakan dipertahankan.

Alur native tanpa token tetap mengembalikan `null` tanpa HTTP dan menyelesaikan initialization. Tidak ada perubahan timeout produksi 30 detik atau source aplikasi untuk menutupi kegagalan harness tersebut. Hasil 43/43 di atas dicatat sebagai laporan kelulusan gabungan terbaru; tidak dibuat transkrip eksekusi pengganti dari inspeksi source.

## Test belum dijalankan dan status belum terverifikasi

| Area | Status |
| --- | --- |
| Eksekusi pada pekerjaan dokumentasi ini | **Tidak dijalankan** untuk seluruh test, analyzer, dan build. Tidak ada hasil baru yang dihasilkan oleh pembaruan ini. |
| Suite Flutter lain, termasuk regresi cart, idempotensi, pembayaran, dan test responsif shell | File test tersedia, tetapi hasil eksekusi terkini di luar kelompok 43/43 dan 39/39 **belum terverifikasi dalam audit ini**. Ini bukan pernyataan bahwa file tersebut tidak pernah diuji. |
| Test Laravel Unit/Feature dan Integration/konkurensi pada kandidat | Hasil eksekusi terkini **belum terverifikasi dalam audit ini**. Kelulusan test Flutter dengan mock tidak membuktikan hasil backend. |
| Analyzer, build Web/APK, emulator/HP, secure storage, cookie browser nyata | **Belum terverifikasi ulang** melalui pembaruan dokumentasi ini. |
| Demo end-to-end Flutter–Laravel–MySQL, upload nyata, email, dan database kandidat | **Belum terverifikasi** berdasarkan dua hasil kelompok test yang dilaporkan. |

Tidak ada klaim tambahan bahwa suatu test tertentu belum pernah dijalankan jika riwayat eksekusinya tidak cukup. Untuk kelompok yang belum memiliki bukti terkini, statusnya tetap belum terverifikasi.

## Riwayat dan batas pengujian backend

[Laporan integrasi Flutter/Laravel 11 November](../frontend/docs/laravel-integration.md) dan [laporan backend 13 November](../backend/docs/laporan-tahap-5-2026-11-13.md) mencatat test yang pernah dijalankan dan lulus pada source/workspace saat itu. Laporan backend tetap menyatakan verifikasi UI belum lulus. Angka dan hasil historis tidak digabungkan dengan 43/43 atau 39/39 dan tidak dijadikan bukti kondisi kandidat sekarang. Laporan historis tidak diubah.

[Ledger](reconciliation.md), [validasi](validation-stage-1.json), dan inventaris tahap 1 menjelaskan keadaan awal; pernyataan bahwa test masih salinan harus dibaca sesuai tahap tersebut.

[phpunit.xml](../backend/phpunit.xml) mendaftarkan Unit dan Feature; direktori `tests/Integration` tidak termasuk suite default. [TestCase.php](../backend/tests/TestCase.php) membatasi driver/schema testing ke MySQL `campnesia_testing`. Sebagian test backend memakai mekanisme migration/refresh database dan dapat menulis data; worker konkurensi mempunyai environment sendiri. Konfigurasi efektif, koneksi, dan hak akses testing tetap perlu diperiksa sebelum eksekusi. Guard pada source bukan bukti bahwa database aktif aman untuk setiap perintah.

Kontrak sesi dan batas retry dijelaskan di [api-integration.md](api-integration.md). Tidak ada retry otomatis checkout/upload atau perubahan database/dependency yang dilakukan oleh pembaruan dokumentasi ini.
