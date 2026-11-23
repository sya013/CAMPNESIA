# CAMPNESIA — autentikasi demo sementara

> Catatan implementasi sebelumnya. Konfigurasi bawaan sekarang memakai API dengan registrasi akun sendiri; lihat [panduan terkini](local-auth.md). Mode demo lama dinonaktifkan kecuali flag `CAMPNESIA_DEMO=true` diberikan secara eksplisit.

## Hasil implementasi

Backend/API autentikasi belum ditemukan di workspace. Aplikasi kini memiliki satu akun demo yang diperiksa oleh repository khusus demo. Tidak ada database akun perangkat, pendaftaran akun permanen, Firebase, atau Supabase.

Login memvalidasi input, memeriksa pasangan email/password, menyimpan sesi nonrahasia, lalu membuka shell Home dengan navigasi Profile. Logout dari Profile menghapus sesi tersimpan sebelum menutup seluruh riwayat navigasi dan membuka Login. Route privat memeriksa state sesi, termasuk saat dibuka dari URL atau dipulihkan setelah refresh.

Register tetap memvalidasi Nama Lengkap, Email, Nomor Telepon, Password, dan Konfirmasi Password. Karena backend belum ada, submit valid menjelaskan bahwa pendaftaran belum tersedia dan mengarahkan pengguna untuk menghubungi pengelola. Tautan **Masuk** membuka Login.

Label mode pengujian, password yang ditampilkan di layar, dan tombol pengisian akun pengujian telah dihapus dari Login/Register/Profile. Kredensial pengujian cukup tersedia dalam dokumentasi ini dan harus diketik pada form Login. Perubahan tampilan ini tidak membuka pendaftaran mandiri atau menambah akun uji.

## Akun presentasi

| Field | Nilai |
| --- | --- |
| Email | `demo@campnesia.test` |
| Password | `CampnesiaDemo123!` |
| Nama profil | Pendaki Demo |

Kredensial publik ini didefinisikan di `lib/auth/demo/demo_account.dart`. Ini akun presentasi, bukan secret produksi. Data pada Register tidak mengubah kredensial akun ini.

## Menjalankan

Dari root proyek melalui PowerShell:

```powershell
& 'C:\flutter\bin\flutter.bat' run -d chrome --web-port=8080 --no-pub --dart-define=CAMPNESIA_DEMO=true
```

Restart aplikasi setelah perubahan dependency/provider, bukan hanya hot reload. Untuk presentasi: Splash → Login → isi email/password di atas → Masuk → Home → Profil → Keluar Akun → Keluar. Register dapat dibuka dan divalidasi, tetapi belum membuat akun baru.

APK debug sudah dibangun di `build/app/outputs/flutter-apk/app-debug.apk`. Perintah build Android:

```powershell
& 'C:\flutter\bin\flutter.bat' build apk --debug --no-pub --dart-define=CAMPNESIA_DEMO=true
```

Untuk build web presentasi:

```powershell
& 'C:\flutter\bin\flutter.bat' build web --no-pub --no-web-resources-cdn --dart-define=CAMPNESIA_DEMO=true
```

Mode demo aktif secara bawaan pada build non-release. Build release memerlukan flag `CAMPNESIA_DEMO=true` yang eksplisit untuk presentasi. Tanpa flag tersebut, repository menolak akun demo, mengabaikan sesi demo tersimpan, dan UI tidak menampilkan kredensial demo. `CAMPNESIA_DEMO=false` dapat dipakai untuk mematikan demo pada build debug.

## Sesi dan batas keamanan

`PreferencesDemoSessionStore` menggunakan `SharedPreferencesAsync`, API tanpa cache lokal yang disediakan plugin [shared_preferences](https://pub.dev/packages/shared_preferences). Hanya satu key aplikasi yang dipakai: `campnesia.demo.session.v1`.

Payload berisi `mode`, `version`, `signedIn`, serta `id`, `name`, `email`, dan `phone` milik akun demo tetap. Tidak ada password, hash password, atau token. Logout hanya menghapus key ini, bukan seluruh preferences aplikasi. Pemulihan hanya menerima bentuk payload dan profil demo yang sesuai; data rusak atau berbeda dibuang.

Preferences dapat diedit oleh pengguna, sehingga marker dan route guard ini **bukan mekanisme keamanan produksi**. Pemeriksaan bentuk payload mencegah kesalahan data, bukan membuktikan identitas pengguna. Semua otorisasi untuk API nyata nantinya harus dilakukan oleh backend.

Pada web, sesi berlaku untuk profil browser dan origin yang sama. Refresh pada halaman yang sama memulihkan sesi. Port atau profil browser yang berbeda memiliki penyimpanan berbeda. Aplikasi tidak menganggap login berhasil jika penyimpanan sesi gagal; kegagalan menghapus sesi juga ditampilkan tanpa mengklaim logout berhasil.

## File yang ditambahkan atau diperbarui

| File | Fungsi |
| --- | --- |
| `lib/auth/auth_repository.dart` | Kontrak repository, profil nonrahasia, dan error autentikasi |
| `lib/auth/auth_controller.dart` | State login, pemulihan, penanganan kegagalan, logout |
| `lib/auth/auth_gate.dart` | Penjagaan route privat |
| `lib/auth/demo/demo_account.dart` | Akun presentasi eksplisit dan flag mode |
| `lib/auth/demo/demo_auth_repository.dart` | Pemeriksaan kredensial dan pemulihan khusus demo |
| `lib/auth/demo/demo_session_store.dart` | Penyimpanan marker sesi/profil via preferences |
| `lib/main.dart` | Bootstrap sesi dan sinkronisasi Provider |
| `lib/routes.dart` | Guard route serta startup/deep link berdasarkan sesi |
| `lib/helper/global_state.dart` | Identitas guest/user berasal dari sesi, bukan default login |
| `lib/screens/sign_in/components/sign_form.dart` | Login nyata melalui repository dan navigasi Home |
| `lib/screens/sign_up/components/sign_up_form.dart` | Validasi dan alur demonstrasi yang jujur |
| `lib/screens/profile/profile_screen.dart` | Profil dari sesi dan logout persisten |
| `lib/screens/home/components/popular_product.dart` | Perbaikan minimum tinggi grid karena overflow bawaan di layar sempit yang ditemukan saat menguji login ke Home |
| `pubspec.yaml`, `pubspec.lock` | Dependency shared_preferences |
| `test/auth_session_test.dart` | Uji repository, isi storage, pemulihan dan penghapusan sesi |
| `test/widget_test.dart` | Uji form, navigasi, guard, dan alur Home/Profile/Logout |
| `test/support/auth_test_support.dart` | Preferences double dan fixture gambar deterministik |
| `docs/register-integration.md` | Penanda laporan sebelum implementasi demo |

File registrasi plugin platform dihasilkan otomatis oleh Flutter saat dependency ditambahkan. Warna, font, dan aset tidak diganti; penyesuaian Home hanya menangani overflow, bukan redesign atau perubahan fitur.

## Hasil pemeriksaan

- Seluruh **30 tes** lulus, termasuk validasi, kredensial salah/benar, isi storage, restart sesi, logout, route guard, dan demo nonaktif.
- `flutter analyze --no-pub` menyisakan 20 lint informasional lama di luar perubahan ini, tanpa error/warning baru. Exit code 1 berasal dari lint lama tersebut.
- Build web demo berhasil.
- Build APK debug Android berhasil.
- Chrome headless dengan profil tes terpisah: klik Isi akun demo → Masuk membuka Home; refresh tetap di Home; Profile → Logout menghapus sesi localStorage dan kembali ke Login; refresh setelah logout tetap Login; URL `/#/home` setelah logout juga menampilkan Login.
- Penyimpanan Chrome diperiksa langsung: hanya marker demo dan profil nonrahasia yang tersimpan.
- Pengujian form mencakup layar 320×568, 390×844, 844×390, 1024×600, 1440×900, teks 200%, serta keyboard terbuka.
- Android tidak memiliki perangkat terhubung saat pemeriksaan. Keberhasilan build APK tidak diklaim sebagai pengujian interaksi di perangkat fisik.
- Penambahan dependency berhasil mengunduh dan menyelesaikan resolusi paket. Penyiapan plugin desktop Windows mengembalikan pesan Developer Mode/symlink; command Flutter mengembalikan exit code 1 pada tahap tersebut. Pengujian, build web, dan APK berhasil dengan `--no-pub` memakai dependency yang sudah tersedia. Pengaturan Windows tidak diubah.

## Yang masih memerlukan backend

Pembuatan akun permanen dan keunikan email, penyimpanan password dengan hash server, login akun pengguna nyata, pemulihan password, sesi/token server, dan pencabutan sesi server belum tersedia. Kontrak `AuthRepository` memisahkan UI dari implementasi demo agar Login/pemulihan/Logout dapat diganti dengan REST API. Registrasi nyata memerlukan penambahan metode registrasi yang sesuai kontrak server dan pemetaan error validasi ke form.

Lihat [rancangan integrasi Register](register-integration.md) untuk file dan endpoint backend yang direncanakan. Jangan menghubungkan endpoint bisnis nyata hanya dengan marker sesi demo.
