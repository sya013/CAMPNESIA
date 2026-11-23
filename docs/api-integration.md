# Integrasi API dan lifecycle sesi

Diperbarui 23 November 2026 melalui pemeriksaan source dan test. Flutter berada di `frontend/`, Laravel di `backend/`; basis integrasi tetap F+L. Session Fix 1–4 sudah tersedia dalam source. Pernyataan lama bahwa expiry/retry belum diaktifkan tidak lagi menggambarkan implementasi sekarang.

Dokumen ini menjelaskan kontrak dan alur client. Hasil pengujian, sumber bukti, dan batas verifikasinya dicatat di [status pengujian](testing.md). Pemeriksaan dokumentasi ini tidak menjalankan API, aplikasi, test, atau operasi database.

## Kontrak Laravel

Prefix API adalah `/api/v1/`. Target lokal pada [rencana pengembangan](local-development.md) memakai port 8000: browser `http://127.0.0.1:8000/api/v1/` dan Android Emulator `http://10.0.2.2:8000/api/v1/`. Konfigurasi Flutter memakai `CAMPNESIA_API_BASE_URL` melalui [api_config.dart](../frontend/lib/config/api_config.dart). URL target bukan bukti server sedang berjalan.

| Kelompok | Method dan endpoint relatif terhadap prefix | Kontrak client |
| --- | --- | --- |
| Autentikasi | POST `register`, POST `login` | Login memvalidasi data akun dan token pada mode bearer. Registrasi tidak otomatis membentuk sesi client. Penolakan login/registrasi tidak memicu expiry sesi aktif. |
| Akun | GET `user`, PUT `profile`, POST `logout` | Restore membaca akun melalui `user`; profil dan logout memakai sesi aktif. |
| Katalog | GET `products`, GET `products/{id}` | Katalog publik; keberhasilan katalog bukan bukti sesi pengguna valid. |
| Availability | GET `products/{id}/availability`, GET `products/{id}/unavailable-dates` | Pemeriksaan ketersediaan berdasarkan periode. |
| Pesanan | GET/POST `orders`, GET `orders/{id}` | Pengajuan membawa `request_key`, periode, pilihan pembayaran, dan item. Pembacaan daftar mempertahankan generasi yang sama untuk seluruh pagination. |
| Bukti pembayaran | POST `orders/{id}/payments` | Multipart dengan `proof`, `amount`, dan `request_key`; progress upload tetap tersedia. |
| Info pengambilan | GET `pickup-info` | Dibaca melalui repository yang sama. Endpoint ini publik pada route Laravel. |

Rujukan backend: [routes/api.php](../backend/routes/api.php). Mode bearer mengirim `Authorization`; default penyimpanan native memakai secure storage, sedangkan default web memakai memori. Opsi `useCookies: true` pada repository tidak membaca/menulis token melalui `SessionTokenStore` dan tidak mengirim header bearer. Adanya opsi serta test cookie bukan bukti bahwa konfigurasi cookie/CORS/CSRF Laravel sudah diverifikasi end-to-end.

Backend Dart/SQLite di `legacy/` memakai kontrak `/api/v1/auth/...` yang berbeda. Launcher port 8081 dan dokumentasi legacy bukan panduan menjalankan integrasi Laravel ini.

## Session Fix 1–4

| Tahap | Implementasi yang tersedia |
| --- | --- |
| Fix 1 — status transport | [AuthApiService](../frontend/lib/auth/api/auth_api_service.dart) mempertahankan status 401 untuk JSON, HTML/plain text, respons kosong, JSON rusak, dan JSON non-object. Error 5xx tidak menampilkan isi diagnostik server. Timeout transport tetap 30 detik, termasuk upload. |
| Fix 2 — generation guard | [ApiAuthRepository](../frontend/lib/auth/api/api_auth_repository.dart) menangkap generasi sebelum request. JSON dan multipart memakai `_request` yang sama. 401 generasi lama tidak menginvalidasi generasi baru; respons sukses lama juga tidak diterapkan. 401 bersamaan dari sesi yang sama berbagi satu proses expiry. |
| Fix 3 — expiry lifecycle | [AuthController](../frontend/lib/auth/auth_controller.dart) mendeduplikasi notifikasi expiry, membatalkan hasil operasi lama, dan melepas listener saat dispose. [Navigator akar](../frontend/lib/main.dart) memakai route sign-in yang ada sekali per expiry aktif. Callback navigasi lama dibatalkan ketika login baru dimulai. |
| Fix 4 — offline restore | Initialization dan retry berbagi satu Future aktif. Error jaringan atau server tidak menghapus token sebagai sesi invalid. Retry restore dilakukan secara eksplisit; hasil lama diperiksa terhadap revision controller dan generasi repository. |

Kontrak opsional [SessionLifecycle](../frontend/lib/auth/auth_repository.dart) menyediakan `sessionGeneration`, `sessionExpiry`, `sessionCleanupPending`, dan `retrySessionCleanup()`. Repository demo tidak wajib mengimplementasikan kontrak expiry ini.

## Alur expiry dan cleanup

1. Request menangkap generasi serta apakah ia memakai sesi aktif. Login dan registrasi dikecualikan dari expiry.
2. Pada 401 generasi aktif, repository menaikkan generasi, mengosongkan sesi/token di memori, dan menyiapkan cleanup sebelum memberi notifikasi. Respons lama tidak mengulang invalidasi sesi baru.
3. Controller mengosongkan akun, memberi notice expiry, dan mengubah `sessionRevision`. Proxy dalam `main.dart` meneruskan revision ke [GlobalState](../frontend/lib/helper/global_state.dart), sehingga keranjang, pesanan, pilihan pembayaran, kunci request, dan filter sesi dibersihkan termasuk saat akun yang sama login kembali.
4. Navigator akar membersihkan stack ke sign-in sekali, termasuk halaman langsung dan dialog. Listener dilepas saat controller/root widget dibuang atau provider autentikasi diganti.
5. Pembacaan, penulisan, dan penghapusan token native melalui antrean storage. Cleanup yang sudah berjalan mendahului penulisan token login berikutnya; cleanup yang sudah tidak sesuai generasi tidak menghapus token baru. Mode cookie tidak menghapus cookie browser melalui token store.
6. Jika cleanup gagal, sesi di memori tetap invalid dan request asal tetap menghasilkan `AuthFailure` berstatus 401. Cleanup tetap pending dan dapat dicoba melalui `retrySessionCleanup()`; panggilan bersamaan berbagi satu upaya. Retry cleanup yang gagal juga berstatus 401 dan tidak mengirim notifikasi expiry kedua.

Retry cleanup hanya mengulang pembersihan lokal. Tidak ada replay otomatis checkout/upload. Keberhasilan login baru tidak bergantung pada klaim historis bahwa cleanup harus selalu berhasil sebelum login; implementasi sekarang mengurutkan operasi storage dan membatasi mutasi berdasarkan generasi.

## Alur restore dan retry

| Hasil restore | State dan tindak lanjut |
| --- | --- |
| Token native tidak tersedia | Selesai sebagai guest tanpa request HTTP; initialization selesai dan retry tidak ditawarkan. |
| Akun berhasil dibaca | Akun diterapkan hanya jika revision/generasi masih sesuai; notice dan status error restore dibersihkan. |
| `network` | Timeout atau `http.ClientException`; token dipertahankan, akun belum dianggap terautentikasi, dan retry manual dapat ditawarkan. |
| `server` | HTTP 5xx; token dipertahankan dan retry manual dapat ditawarkan. |
| `invalidSession` | HTTP 401; mengikuti expiry/cleanup. Repository restore mengembalikan `null`, sementara notifikasi expiry mempertahankan informasi status 401 pada controller. Bukan retry restore offline. |
| `response` / `other` | Respons tidak dapat dibaca atau kegagalan lain; tidak diperlakukan otomatis sebagai offline atau 401, dan tidak membuka retry restore yang khusus jaringan/server. |

Kategori berasal dari `AuthFailureKind`. Controller mengekspos `isRestoringSession`, `restoreFailure`, `canRetrySessionRestore`, dan `retrySessionRestore()`. Tombol [Coba pulihkan sesi](../frontend/lib/screens/sign_in/components/sign_form.dart) menjalankan satu upaya eksplisit, dinonaktifkan selama upayanya berjalan, dan memakai navigasi sukses masuk yang sudah ada. Pemanggilan `initialize()` setelah kegagalan yang sudah selesai tidak diam-diam mengulang request. Login, logout, expiry, dispose, atau generasi terbaru mencegah hasil restore lama menimpa state autentikasi.

Batch cart atomik, perlindungan state async, dan idempotensi tetap dipertahankan dalam source. Kelulusan test sesi tidak otomatis membuktikan seluruh aturan bisnis checkout atau pembayaran terhadap server nyata.

## Batas integrasi yang masih ada

Route backend forgot/reset password dan penghapusan akun tersedia, tetapi perubahan Session Fix ini tidak mengimplementasikan alur pelanggan Flutter untuk fitur tersebut. Layar lupa password masih menyatakan layanan belum terhubung; `cancellation_reason` belum dipetakan pada model pesanan Flutter yang diperiksa. Jangan menyamakan keberadaan route backend dengan kesiapan UI end-to-end.

Validasi runtime Flutter–Laravel–MySQL, cookie browser nyata, secure storage perangkat, email, upload nyata, dan database kandidat belum diverifikasi ulang melalui pekerjaan dokumentasi ini. Gunakan [testing.md](testing.md) untuk membedakan hasil widget/unit test yang dilaporkan dari pemeriksaan runtime yang belum terbukti.
