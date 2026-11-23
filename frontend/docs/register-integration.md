# Pemeriksaan Register CAMPNESIA

> Laporan historis sebelum integrasi. Register/Login kini sudah terhubung ke backend lokal Dart/SQLite untuk akun sendiri; lihat [panduan terkini](local-auth.md). Rencana Laravel/MySQL untuk deployment tetap pekerjaan berikutnya.

## Penyebab

`lib/screens/sign_up/sign_up_screen.dart` hanya merender `AuthScaffold` dan `SignUpForm`. Tombol **Buat akun** berada di `lib/screens/sign_up/components/sign_up_form.dart` dan memakai `AuthSubmitButton(onSubmit: _submit)`.

Alur tombol adalah:

1. `AuthSubmitButton` menjalankan `onPressed` internal, mencegah klik berulang, lalu memanggil `onSubmit`.
2. `_SignUpFormState._submit()` memvalidasi kelima field.
3. Jika valid, fungsi menampilkan pemberitahuan lokal. Tidak ada permintaan HTTP dan tidak ada penyimpanan akun.

Pesan lama, “Pendaftaran belum tersedia. Akun belum dibuat. Silakan coba lagi nanti.”, ditambahkan saat pengerjaan UI sebelumnya. Pesan itu bukan respons dari server. Sekarang pesannya lebih jelas:

> Layanan pendaftaran belum terhubung. Data belum dikirim dan akun belum dibuat.

## Hasil pemeriksaan koneksi

Di workspace Flutter ini tidak ditemukan service autentikasi, base URL API, pemanggilan endpoint registrasi, atau source backend Laravel seperti `artisan`, `composer.json`, controller, dan migration. `GlobalState` masih menyatakan tahap mocked API; data user di dalamnya bukan bukti adanya autentikasi nyata.

`pubspec.yaml` tidak mendeklarasikan HTTP client untuk integrasi aplikasi. Paket `http` ada secara transitif di `pubspec.lock`; keberadaan dependency tersebut tidak berarti backend sudah terhubung.

`PRD_CAMPNESIA.md` merencanakan Flutter → REST API Laravel → MySQL. `docs/prd.md` merencanakan `POST /auth/register` di bawah prefix `/api/v1`, sehingga rancangan path lengkapnya `/api/v1/auth/register`. Ini masih spesifikasi, bukan endpoint yang telah ditemukan berjalan.

Backend mungkin berada di repository lain, tetapi lokasi dan URL-nya tidak tersedia dalam proyek yang diperiksa. Integrasi nyata memerlukan lokasi backend atau base URL serta kontrak request/response yang sudah disepakati.

## Perbaikan saat ini

- Memperjelas pemberitahuan agar tidak menyiratkan gangguan server sementara yang cukup diselesaikan dengan mencoba ulang.
- Mempertahankan validasi nama wajib, email, nomor Indonesia, password minimal 8 karakter, dan konfirmasi yang harus sama.
- Memperketat validator email bersama untuk menolak titik di awal/akhir, titik berulang pada bagian nama email, serta domain dengan underscore atau tanda hubung di ujung label. Login menggunakan validator yang sama agar format email tetap konsisten.
- Menguji submit lewat tombol dan tombol selesai pada keyboard. Input tidak valid tetap menampilkan pesan per field; input valid tetap di Register tanpa keberhasilan palsu.
- Tidak menyimpan password ke file, preferences, database lokal, atau log. Password hanya berada dalam controller form selama halaman digunakan; controller dilepas ketika form dibuang. Autofill tidak dikomit sebagai registrasi berhasil.
- Desain hijau, route, dan halaman commerce tidak diubah.

## File yang perlu dibuat untuk integrasi nyata

Nama di bawah adalah **rencana file**, belum dibuat sebagai implementasi atau layanan palsu.

| Lokasi | File yang diperlukan | Tanggung jawab |
| --- | --- | --- |
| Flutter | `lib/config/api_config.dart` | Base URL per lingkungan, tanpa kredensial database atau secret server |
| Flutter | `lib/services/auth_service.dart` | Request registrasi, timeout, dan pemetaan respons/error sesuai kontrak backend |
| Flutter | `lib/models/registration_result.dart` | Data hasil registrasi yang benar-benar dikembalikan server, tanpa password |
| Flutter | `lib/models/auth_failure.dart` | Error validasi per field dan error koneksi/server untuk form |
| Backend Laravel terpisah | `routes/api.php` | Endpoint `POST /api/v1/auth/register` sesuai rancangan PRD |
| Backend Laravel terpisah | `app/Http/Requests/Auth/RegisterRequest.php` | Validasi server untuk nama, email, telepon, password, dan konfirmasi |
| Backend Laravel terpisah | `app/Http/Controllers/Api/Auth/RegisterController.php` | Membuat akun hanya setelah validasi dan penyimpanan database berhasil |
| Backend Laravel terpisah | `app/Models/User.php` | Model user dan pencegahan password/hash ikut dalam respons |
| Backend Laravel terpisah | `database/migrations/..._create_users_table.php` | Tabel user dan constraint email unik |
| Backend Laravel terpisah | Konfigurasi lingkungan backend | Koneksi MySQL dan pengaturan akses dari aplikasi web |

Jika backend terpisah sudah memiliki file tersebut, gunakan implementasi yang tersedia; jangan membuat salinan yang bersaing.

Kontrak registrasi perlu menetapkan field `name`, `email`, `phone`, `password`, dan `password_confirmation`, bentuk respons sukses, serta pemetaan pesan validasi. Backend wajib memvalidasi ulang, memastikan email unik, menetapkan peran user di server, dan meng-hash password dengan fasilitas password hashing framework sebelum menyimpan ke database. Jangan menyimpan password mentah atau mengirim hash/password kembali ke aplikasi. Flutter mengirim data melalui HTTPS pada lingkungan produksi dan tidak mencatat payload password.

Setelah endpoint nyata tersedia, hubungkan `_submit()` ke `auth_service.dart`, kirim data non-password yang telah dirapikan, pertahankan password apa adanya, tampilkan error server per field, dan perlakukan registrasi berhasil hanya setelah server mengonfirmasi akun tersimpan. Alur sesi/token atau kembali ke Login harus mengikuti respons dan kontrak backend; registrasi tidak boleh otomatis dianggap login.

## Pemeriksaan

Tes berada di `test/widget_test.dart`, termasuk validasi lima field, format email/telepon, batas panjang password, perubahan konfirmasi, kontrol password, submit keyboard, dan tidak berpindah ke Home setelah validasi lokal.

Hasil pemeriksaan: **21 tes lulus**. `flutter analyze --no-pub` tidak menemukan error/warning atau lint baru; masih ada 20 lint informasional lama di file yang tidak diubah pada pekerjaan ini. Karena lint tersebut, exit code analyzer adalah 1.

```powershell
& 'C:\flutter\bin\flutter.bat' test --no-pub --reporter expanded
& 'C:\flutter\bin\flutter.bat' analyze --no-pub
```
