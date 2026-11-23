# CAMPNESIA — Register dan Login akun sendiri

Implementasi sekarang memakai REST API lokal berbasis Dart dan SQLite. Kamu dapat mendaftar email/password sendiri, lalu menggunakannya untuk Login. Tidak ada satu akun dummy yang diwajibkan pada konfigurasi bawaan.

Label mode demo, kredensial pengujian pada layar, tombol pengisian akun otomatis, dan badge demo pada Profile sudah dihapus. Desain hijau, font, dan foto tetap dipakai.

## Cara menjalankan

Di VS Code, pilih **Run and Debug → CAMPNESIA (Chrome + API lokal)** lalu tekan **F5**. Konfigurasi `.vscode/launch.json` menjalankan task persiapan API, menunggu health check dan CORS sesuai, lalu membuka Flutter Chrome dengan host `localhost` dan port tetap `8080`.

Jika aplikasi sebelumnya terbuka di port acak (misalnya `58299`) dan menampilkan “Tidak dapat terhubung ke layanan”, hentikan proses Run lama dengan **Shift+F5**, pilih konfigurasi di atas, lalu jalankan ulang. Backend hanya menerima origin lokal port `8080`; hot reload tidak mengubah port. Pesan ini bukan berarti akun atau password harus diganti.

Dari root proyek melalui PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\run-local.ps1
```

Launcher menggunakan `tool/start-local-api.ps1` yang sama dengan task VS Code: memeriksa API di port 8081, memulainya jika belum berjalan, memeriksa akses browser, lalu membuka Flutter Chrome pada port 8080. Flag mode demo dipastikan `false`. Kebijakan eksekusi hanya berlaku pada proses PowerShell launcher; tidak mengubah pengaturan Windows permanen.

Untuk menjalankan secara manual, gunakan dua terminal:

```powershell
# Terminal 1: dari folder backend
& 'C:\flutter\bin\cache\dart-sdk\bin\dart.exe' run bin/server.dart
```

```powershell
# Terminal 2: dari root proyek
& 'C:\flutter\bin\flutter.bat' run -d chrome --web-port=8080 --no-pub --dart-define=CAMPNESIA_DEMO=false
```

Jika terminal pertama menyatakan port 8081 sudah dipakai, periksa `http://127.0.0.1:8081/health`. API yang sudah berjalan dapat digunakan tanpa dimulai dua kali. Lakukan restart proses Flutter lama yang masih memakai flag `CAMPNESIA_DEMO=true`; hot reload tidak mengganti flag kompilasi.

## Cara mencoba

1. Buka Register dan isi Nama Lengkap, Email, Nomor Telepon, Password, serta Konfirmasi Password.
2. Tekan **Buat akun**. API memvalidasi ulang dan menyimpan akun ke database.
3. Jika server mengonfirmasi akun tersimpan, aplikasi membuka Login dengan email terisi dan password kosong.
4. Masukkan password yang baru dibuat, lalu tekan **Masuk**.
5. Coba refresh, buka Profile, lalu Logout. Akun tetap ada di server dan bisa dipakai Login lagi setelah Logout.

Email yang sama tidak dapat didaftarkan dua kali. Kamu dapat membuat akun lain dengan email berbeda. Tidak ada verifikasi email pada tahap lokal ini; gunakan data pengujian saat presentasi.

## Android Studio dan HP fisik

`10.0.2.2` pada konfigurasi bawaan hanya menuju laptop dari Android Emulator. HP fisik, termasuk tampilan HP yang dicerminkan di Running Devices Android Studio, memerlukan jalur berbeda. Konfigurasi lokal yang disediakan memakai penerusan port ADB sehingga backend tetap bind loopback di laptop.

Cara satu perintah dari terminal root proyek (termasuk terminal Android Studio):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\prepare-android.ps1 -Run
```

Perintah ini memilih perangkat, memastikan API aktif, memasang ulang jalur ADB, lalu menjalankan Flutter dengan alamat API loopback yang benar. Biarkan terminal berjalan selama pengujian. Script mengenali satu HP yang terdeteksi melalui USB dan wireless ADB sekaligus sebagai perangkat yang sama, dan mengutamakan jalur USB. Jika ada beberapa HP berbeda, pilihan tetap harus diberikan melalui `-DeviceId SERIAL`.

Jika ingin memakai tombol Run Android Studio:

1. Sambungkan HP ke laptop, aktifkan USB debugging, dan terima izin koneksi. Emulator juga dapat memakai cara ini.
2. Di terminal root proyek, jalankan:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\prepare-android.ps1
   ```

3. Di Android Studio pilih **CAMPNESIA Android lokal**, pilih perangkat, lalu **Run**. Konfigurasi tersimpan di `.run/CAMPNESIA_Android_lokal.run.xml`; konfigurasi `main.dart` yang ada pada mesin ini juga sudah disesuaikan.
4. Hentikan Run lama lalu jalankan ulang penuh. Hot reload tidak mengganti `--dart-define`.

Script menyiapkan API dan menjalankan `adb reverse tcp:8081 tcp:8081`. Aplikasi memakai `CAMPNESIA_API_BASE_URL=http://127.0.0.1:8081/api/v1/`. Debug Android sudah mengizinkan HTTP untuk host loopback ini; izin HTTP produksi tidak diperluas. Backend tidak perlu dibuka ke seluruh jaringan Wi-Fi. Cara ini memerlukan koneksi ADB aktif dan perlu diulang setelah koneksi terputus atau perangkat dimulai ulang.

Jika ada beberapa perangkat, tambahkan `-DeviceId SERIAL` sesuai hasil `adb devices`. Jika konfigurasi Run belum muncul di Android Studio, buka **Run → Edit Configurations → main.dart → Additional run args** dan isi:

```text
--dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8081/api/v1/ --dart-define=CAMPNESIA_DEMO=false
```

VS Code juga menyediakan **CAMPNESIA (Android + API lokal)**; pilih perangkat Android pada status bar. Task persiapan berjalan sebelum Run. Untuk pemakaian HP tanpa koneksi ADB ke laptop, diperlukan API HTTPS yang terjangkau perangkat. Rujukan: [akses server lokal melalui ADB](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server).

## Penyimpanan dan sesi

- Akun disimpan pada `backend/.data/auth.sqlite`, bukan database akun palsu di Flutter atau shared_preferences. Akun bertahan setelah API dimulai ulang selama file database dipertahankan.
- Password di-hash di server memakai PBKDF2-HMAC-SHA256, 600.000 iterasi, dan salt acak berbeda untuk setiap akun. Parameter disimpan bersama hash; password mentah dan konfirmasinya tidak disimpan atau dikembalikan dalam respons. Pemilihan hashing merujuk [OWASP Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) dan implementasi [cryptography PBKDF2](https://pub.dev/documentation/cryptography/latest/cryptography/Pbkdf2-class.html).
- SQLite hanya dipakai server melalui package [sqlite3](https://pub.dev/packages/sqlite3), bukan untuk menyimpan password di aplikasi Flutter. Query menggunakan parameter.
- Sesi server berlaku tujuh hari dan database hanya menyimpan hash token. Logout mencabut sesi tersebut.
- Chrome memakai cookie HttpOnly, SameSite Strict. Token sesi tidak disimpan pada localStorage/shared_preferences dan tidak bisa dibaca lewat `document.cookie`.
- Android memakai bearer token dalam [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage), bukan plugin shared_preferences. Password tidak dipersist di aplikasi.
- Folder `.data`, database, dan file cache backend diabaikan oleh Git. Jangan membagikan database yang berisi data pribadi.

Backend ini untuk pengembangan lokal, secara bawaan hanya bind `127.0.0.1`. Produksi perlu endpoint HTTPS, cookie Secure, origin yang dikonfigurasi, operasi server, verifikasi/pemulihan email, serta integrasi otorisasi dengan API bisnis yang sebenarnya. Ini belum menggantikan keseluruhan rencana Laravel/MySQL pada PRD.

## Konfigurasi

| Konfigurasi | Nilai bawaan / penggunaan |
| --- | --- |
| `CAMPNESIA_DEMO` (Dart define Flutter) | `false`; mode lama hanya aktif jika sengaja diaktifkan |
| `CAMPNESIA_API_BASE_URL` (Dart define Flutter) | Web mengikuti host halaman, port 8081, path `/api/v1/`; Android emulator memakai `http://10.0.2.2:8081/api/v1/` |
| `CAMPNESIA_HOST` (environment backend) | `127.0.0.1` |
| `CAMPNESIA_PORT` (environment backend) | `8081` |
| `CAMPNESIA_DATA_DIR` (environment backend) | `.data` relatif working directory backend |
| `CAMPNESIA_ALLOWED_ORIGINS` (environment backend) | `http://localhost:8080,http://127.0.0.1:8080` |
| `CAMPNESIA_SECURE_COOKIES` (environment backend) | `false` untuk HTTP loopback; set `true` pada layanan HTTPS |

Gunakan host yang konsisten pada web: halaman `localhost` menuju API `localhost`, atau halaman `127.0.0.1` menuju API `127.0.0.1`. Cookie berlaku untuk host browser tersebut.

Konfigurasi debug Android mengizinkan HTTP hanya untuk host pengembangan loopback/emulator. HP fisik dapat memakai jalur ADB yang dijelaskan di atas selama terhubung ke laptop. Untuk penggunaan tanpa ADB, perangkat memerlukan API HTTPS yang terjangkau dan `CAMPNESIA_API_BASE_URL` yang sesuai.

Pemeriksaan ulang pada Xiaomi fisik menemukan jalur reverse hilang setelah koneksi berubah dan satu HP terdeteksi melalui USB serta wireless ADB. Setelah script diperbaiki dan aplikasi dibangun/dijalankan ulang dengan `-Run`, `/health` dari HP mendapat HTTP 200. Alamat API pada proses Flutter yang berjalan diverifikasi melalui VM Service sebagai `http://127.0.0.1:8081/api/v1/`. Pengguna mengonfirmasi berhasil masuk, dan pemeriksaan UI perangkat menunjukkan Beranda tampil tanpa pesan koneksi. Pengujian tombol dilakukan pengguna karena HP menolak injeksi input ADB; seluruh urutan Register/Login/Logout Android belum diuji otomatis.

## File utama

| Bagian | File |
| --- | --- |
| Backend lokal dan validasi | `backend/lib/auth_server.dart`, `backend/bin/server.dart`, `backend/pubspec.yaml`, `backend/pubspec.lock`, `backend/analysis_options.yaml`, `backend/.gitignore` |
| Kontrak dan state autentikasi | `lib/auth/auth_repository.dart`, `lib/auth/auth_controller.dart` |
| HTTP, sesi web/native | `lib/auth/api/api_auth_repository.dart`, `lib/auth/api/auth_http_client*.dart`, `lib/auth/api/session_token_store.dart` |
| Konfigurasi awal | `lib/main.dart`, `lib/auth/demo/demo_account.dart`, `lib/auth/demo/demo_auth_repository.dart` |
| Form Register dan Login | `lib/screens/sign_up/components/sign_up_form.dart`, `lib/screens/sign_in/sign_in_screen.dart`, `lib/screens/sign_in/components/sign_form.dart` |
| Error server pada field | `lib/screens/auth/components/auth_field.dart` |
| Penghapusan label UI | `lib/screens/profile/profile_screen.dart`; `demo_auth_info.dart` dihapus |
| Dependency dan Android | `pubspec.yaml`, `pubspec.lock`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/debug/AndroidManifest.xml`, `android/app/src/debug/res/xml/auth_network_security.xml` |
| Menjalankan dan browser check | `.vscode/launch.json`, `.vscode/tasks.json`, `.run/CAMPNESIA_Android_lokal.run.xml`, `tool/start-local-api.ps1`, `tool/prepare-android.ps1`, `tool/run-local.ps1`, `tool/auth_browser_check.dart` |
| Pengujian | `backend/test/auth_server_test.dart`, `test/api_auth_repository_test.dart`, `test/register_api_widget_test.dart`, `test/widget_test.dart` |

Home, Katalog, dan detail produk tidak didesain ulang. Katalog masih memakai data contoh dan keranjang berada di memori; profil dan pengajuan pesanan sudah memakai API/SQLite. Lihat [audit autentikasi dan sumber data terkini](auth-integration-audit.md).

## Pemeriksaan

- **74 tes Flutter lulus** pada audit 10 November 2026, termasuk API client, Register sukses/error, validasi, sesi, route guard, navigasi, serta regresi fitur belanja.
- **5 tes backend lulus** pada audit yang sama, mencakup persistensi SQLite, salt/hash, duplikasi email serentak, email lintas provider, validasi lima field, cookie, token native, CORS, kedaluwarsa, dan logout.
- Pengujian Chrome headless melalui UI nyata lulus: Register akun baru → password salah ditolak → Login → refresh → Profile/Logout → refresh tetap keluar → Login ulang akun yang dibuat.
- Web memverifikasi cookie sesi HttpOnly dan tidak menyimpan token pada localStorage.
- Build web dan APK debug Android berhasil. APK versi API berada di `build/app/outputs/flutter-apk/app-debug.apk`.
- Analisis backend: **No issues found**. Analisis Flutter pada audit 10 November 2026 menyisakan 8 lint informasional di file lama, tanpa error/warning; exit code 1 berasal dari temuan tersebut.
- Launcher PowerShell telah diperiksa sintaksnya. Pengujian browser otomatis tersedia di `tool/auth_browser_check.dart`; memerlukan API berjalan, port web 8080 kosong, dan Chrome terpasang.

```powershell
# Root Flutter
& 'C:\flutter\bin\flutter.bat' test --no-pub
& 'C:\flutter\bin\flutter.bat' analyze --no-pub

# Folder backend; hentikan server lebih dahulu agar SQLite DLL tidak terkunci di Windows
& 'C:\flutter\bin\cache\dart-sdk\bin\dart.exe' test
& 'C:\flutter\bin\cache\dart-sdk\bin\dart.exe' analyze
```

Flutter dianalisis terpisah dari package backend. Dependency terunduh, tetapi tahap symlink desktop Windows pada `flutter pub add` meminta Developer Mode; pengujian dan build pada mesin ini memakai `--no-pub` dengan dependency yang sudah tersedia.
