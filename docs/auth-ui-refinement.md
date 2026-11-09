# CAMPNESIA — Modern Outdoor Green

Implementasi tahap Splash, Login, dan Register, 4 November 2026.

## Perubahan

- Palet terpusat: Forest Green `#166534`, Outdoor Green `#22A06B`, off-white `#F7F9F5`, putih `#FFFFFF`, teks `#1C2520`, muted `#66756B`, sage `#E4EDE5`, dan error `#B42318`.
- Tema diterapkan secara lokal pada tiga layar pembuka. Token dan tema lama tetap dipakai layar commerce yang belum masuk tahap redesign.
- Splash memakai foto gunung lokal, scrim gelap, headline ringkas, dan tombol dengan lebar maksimal 360 px. Lapisan foto tidak menerima pointer.
- Form maksimal 420 px, margin mobile 24 px, dan layout foto/form dua kolom mulai lebar 1000 px. Konten dapat digulir ketika layar pendek atau keyboard muncul.
- Login/Register memakai komponen field yang sama, autofill, kontrol password dengan tooltip, fokus hijau, dan validasi inline.
- Tombol submit reusable menampilkan progress dan mencegah klik berulang selama Future yang diberikan masih berjalan. Error diumumkan melalui semantics live region. Tidak ada jeda jaringan buatan.
- Navigasi memakai route yang sudah tersedia: `/splash`, `/sign_in`, dan `/sign_up`. Tautan antarform kembali ke form sebelumnya jika tersedia, mempertahankan input tanpa menumpuk salinan halaman.
- URL Login/Register memiliki Splash di bawahnya sehingga tombol kembali tidak membuka katalog. Tidak ada route baru.

## File implementasi

| File | Perubahan |
| --- | --- |
| `lib/constants.dart` | Token warna baru untuk migrasi bertahap |
| `lib/theme.dart` | Tema autentikasi lokal |
| `lib/main.dart` | Judul CAMPNESIA dan inisialisasi stack navigasi |
| `lib/routes.dart` | Susunan awal route pembuka dan deep link |
| `lib/screens/splash/splash_screen.dart` | Komposisi foto, hierarki, CTA responsif |
| `lib/screens/sign_in/sign_in_screen.dart` | Heading dan layout Login |
| `lib/screens/sign_in/components/sign_form.dart` | Form Login dan perilaku submit |
| `lib/screens/sign_up/sign_up_screen.dart` | Heading dan layout Register |
| `lib/screens/sign_up/components/sign_up_form.dart` | Lima field registrasi dan validasi |
| `lib/screens/auth/components/auth_style.dart` | Gaya tombol, wordmark, dan foto bersama |
| `lib/screens/auth/components/auth_scaffold.dart` | Layout responsif dan navigasi antarform |
| `lib/screens/auth/components/auth_field.dart` | Field, validator, error, dan tautan autentikasi |
| `lib/screens/auth/components/auth_submit_button.dart` | Progress, pencegahan klik berulang, dan error async |
| `test/widget_test.dart` | Pengujian alur autentikasi pengganti tes counter template |

Tidak ada dependency baru. Halaman Home, Katalog, Detail Produk, Cart, dan Admin tidak diedit. PRD utama yang digunakan adalah `PRD_CAMPNESIA.md`. Folder `Refererence` kosong; `docs/design.md`, `docs/screens.md`, dan `docs/components.md` tidak tersedia.

## Batasan autentikasi

Backend autentikasi belum tersedia dalam proyek. Submit dengan data valid tetap berada pada form dan menampilkan bahwa layanan belum tersedia. Akun tidak dibuat dan pengguna tidak dianggap berhasil masuk. Pemulihan password juga menampilkan batasan layanan. Progress siap untuk operasi async nyata; pada validasi lokal yang selesai langsung, indikator tidak sengaja diperlambat.

## Validasi

- 19 tes widget fungsional lulus: navigasi tombol, deep link, system back, penyimpanan input saat berpindah form, validator, kontrol password, token warna, loading, dan error async.
- Tidak ada overflow pada ukuran 320×568, 390×844, 844×390, 1024×600, dan 1440×900. Teks 200% dan simulasi keyboard terbuka juga diuji.
- Enam render dengan font Muli dan Material Icons dihasilkan di `build/auth_previews/`; komposisi mobile dan desktop diperiksa secara visual.
- `flutter analyze --no-pub`: tidak ada error/warning baru; tersisa 20 lint informasional bawaan pada file di luar perubahan ini. Perintah tetap mengembalikan exit code 1 karena lint tersebut.
- `flutter build web --no-pub`: berhasil menghasilkan `build/web` untuk implementasi akhir.
- Pemeriksaan format pada 14 file Dart yang diubah lulus tanpa perubahan tambahan.
- Pengujian Chrome headless pernah dicoba, tetapi tertahan saat memuat dan dihentikan. Hasil interaksi langsung di Chrome belum terkonfirmasi oleh pengujian tersebut.

## Melihat hasil

Dari root proyek dengan PowerShell:

```powershell
& 'C:\flutter\bin\flutter.bat' run -d chrome
```

Layar awal adalah Splash. Buka Login/Register melalui CTA, atau gunakan `/#/sign_in` dan `/#/sign_up` pada URL pratinjau. Gunakan restart aplikasi agar susunan route awal yang baru diterapkan.

Untuk menjalankan ulang pemeriksaan:

```powershell
& 'C:\flutter\bin\flutter.bat' test --no-pub
& 'C:\flutter\bin\flutter.bat' analyze --no-pub
& 'C:\flutter\bin\flutter.bat' build web --no-pub
```
