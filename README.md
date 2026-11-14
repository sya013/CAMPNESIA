# CAMPNESIA

**Baru mengunduh repo? Mulai dari [panduan menjalankan FE dan BE untuk anggota tim](docs/panduan-menjalankan-proyek.md).** Panduan mencakup branch yang benar, instalasi, database, `.env`, akun admin, serta koneksi Flutter di browser, emulator, dan HP.

Backend aktif adalah **Laravel + MySQL**, disertakan pada folder [`laravel/`](laravel/), menggunakan `/api/v1`. Katalog, autentikasi, pengajuan pesanan, riwayat, dan profil memakai backend tersebut. Folder `backend/` berisi implementasi Dart/SQLite lama. Buka [panduan menjalankan FE dan BE](docs/panduan-menjalankan-proyek.md) untuk browser, emulator, dan HP.

## Menyiapkan backend Laravel

Dari folder `laravel/`, jalankan `composer install`, salin `.env.example` menjadi `.env`, lalu atur koneksi ke database MySQL lokal milik Anda. Jalankan `php artisan key:generate`, `php artisan migrate`, `npm install`, dan `npm run build`. Untuk menjalankan API, gunakan `php artisan serve --host=127.0.0.1 --port=8000`.

File `.env`, database lokal, unggahan privat, log, cache, dan dependency tidak disertakan. Buat konfigurasi serta kunci aplikasi sendiri; jangan commit kredensial atau data pelanggan.

Nyalakan MySQL Laragon dan server Laravel port 8000. Dari folder Flutter, jalankan:

```powershell
flutter run -d chrome --dart-define=CAMPNESIA_API_BASE_URL=http://127.0.0.1:8000/api/v1/
```

Konfigurasi Run and Debug VS Code bersifat lokal dan tidak disertakan; gunakan perintah di atas atau siapkan konfigurasi untuk mesin Anda sendiri.

Dokumentasi Dart/SQLite di `docs/local-auth.md`, `docs/orders-profile-integration.md`, dan audit 10 November merupakan riwayat implementasi lama. Launcher `tool/run-local.ps1` bukan launcher backend Laravel saat ini.

## Asal template Flutter

### Checkout [Serverpod.dev](https://cutt.ly/Per1Z7ri) - The Flutter Backend

 If you want to learn how to build this ecommerce template on Flutter [watch the playlist on YouTube](https://youtube.com/playlist?list=PLxUBb2A_UUy8OlaNZpS2mfL8xpHcnd_Af), In the first video, we start by making a neat onboarding screen for our shopping app. This works on both Android and iOS because it's made with Flutter. In the next video, we tackle the 'Sign In' and 'Forgot Password' screens, adding some unique error messages. The third video covers the 'Sign Up' and OTP processes. The fourth one is fun – we create the main homepage. In the fifth, we dive into the product page, and in the sixth, we craft an order page with cool features like 'swipe to delete.' Finally, in the seventh video, we design the user profile page.

Visit FlutterLibrary.com to Download the [Flutter e-commerce app template](https://www.flutterlibrary.com/templates/e-commerce-app) & other templates, and components.


### Video Preview of the Shop template

![Preview](/intro.gif)

## Screens it contains:

=> Onboarding

=> Login

=> Forgot Password

=> Sign Up

=> Complete Profile

=> OTP Verification

=> Home Page

=> Product Details

=> Order

=> Profile (added)

=> Bottom Navigation Bar (added)

Now it contains all the screen, thanks for your love and support 🙏 

## Photos
![Preview](/1.png)
![Preview](2.png)
![Preview](3.png)
![Preview](4.png)
![Preview](5.png)
![Preview](6.png)
![Preview](7.png)
