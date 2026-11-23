# CAMPNESIA — audit dan refinement prioritas (5 November 2026)

## Audit sebelum perubahan

- Proyek Flutter/Dart yang sama dipertahankan. `AppSessionScope` memasang `AuthController` dan `GlobalState` melalui Provider. Route privat memakai `AuthGate`.
- Splash, Login, Register, pemulihan password (belum tersedia), Beranda, Katalog, Detail, Keranjang/Checkout, Pesanan, dan Profil sudah ada.
- Backend aktual: Dart + SQLite, hanya endpoint register/login/session/logout. Rencana Laravel di PRD bukan implementasi aktual. Tidak ada API inventaris, pengajuan, atau pembayaran.
- Beranda/katalog sudah responsif, dengan pencarian, kategori, urutan harga, dan filter stok. Sumber katalog: empat `demoProducts`; tidak dihapus.
- Forest Green sudah terpusat di `constants.dart`. Muli masih digunakan di tema, auth, navigasi, dan katalog.
- `Cart.dart` mendefinisikan `demoCarts`. `CartScreen` menyalinnya setiap dibuka; jumlah dari Detail hilang; periode hanya berada di state layar. Pemilih jumlah memiliki state sendiri tanpa batas stok.
- Checkout mengganti tanggal dengan nilai awal baru, memakai satu periode untuk seluruh item, menghitung uang sebagai double, dan membuat pesanan lokal yang tampak seperti pengajuan nyata.
- Keranjang belum berada dalam GlobalState sehingga navigasi mereset data dan belum ada isolasi akun untuk keranjang.
- Detail memiliki rating hardcoded, aksi detail kosong, dan layout yang belum mengikuti batas lebar halaman lain.

## Dokumen dan file yang diperiksa

`pubspec.yaml`, `lib/main.dart`, `lib/constants.dart`, `lib/theme.dart`, `lib/routes.dart`, `lib/models/{Product,Cart,Order}.dart`, `lib/helper/{global_state,display_format}.dart`, halaman/komponen di `home`, `products`, `details`, `cart`, `sign_in`, `sign_up`, `profile`, `orders`, dan `auth`; `backend/README.md`, `backend/lib/auth_server.dart` (kontrak autentikasi melalui dokumentasi/tes), `README.md`, `PRD_CAMPNESIA.md`, `docs/prd.md`, `docs/shop-ui-refinement.md`, tes auth dan responsif yang tersedia. Folder referensi aktual bernama `Refererence` dan kosong; tidak ada `docs/design.md`, `docs/screens.md`, atau `docs/components.md`.

## Keputusan implementasi pertama

1. Bundel Plus Jakarta Sans beserta OFL dari repositori Google Fonts; gunakan keluarga dan hierarchy global, tanpa package baru.
2. Cart immutable: produk, tarif integer saat dipilih, jumlah, tanggal mulai/kembali. Satu sumber state di GlobalState. Produk/periode sama digabung; periode berbeda dipisahkan. Validasi jumlah, stok katalog, tanggal, dan tarif. Hapus keranjang saat identitas sesi berubah/logout.
3. Detail meneruskan jumlah/periode ke state sebelum navigasi. Keranjang menyediakan ubah jumlah, periode, hapus, dan empty state menuju katalog.
4. Checkout menampilkan estimasi per item, total, DP minimum dengan pembulatan ke atas, dan sisa jika membayar DP minimum. Tidak membuat order atau pembayaran palsu.
5. Ikuti rumus permintaan eksplisit dan `docs/prd.md` A-03: selisih tanggal, minimal satu hari. `PRD_CAMPNESIA.md` memiliki aturan jam 06.00 berbeda; model Order lama tidak diubah pada tahap estimasi ini.
6. Redesign besar Beranda/Katalog ditunda sampai hasil tahap prioritas dilaporkan sesuai permintaan.

## Benchmark yang benar-benar diakses

- https://www.forestaadventure.com/ — kategori, pencarian, pemilihan tanggal/durasi dan daftar alat bertarif Rupiah terlihat dalam konten halaman.
- https://www.forestaadventure.com/p/cara-sewa — panduan proses sewa dapat dibaca.
- Detail produk gagal dimuat oleh alat baca. Interaksi pencarian, keranjang dan checkout tidak diuji di situs tersebut; tidak ada klaim validasi transaksi.
- Adaptasi tahap ini: periode/jumlah/tarif yang jelas, ringkasan biaya dan alur admin CAMPNESIA. Tidak mengambil merek, foto, konten, atau ketentuan transaksi Foresta.

## Rencana file

`pubspec.yaml`, `assets/fonts/plus_jakarta_sans/*`, `lib/theme.dart`, `lib/constants.dart`, `lib/screens/auth/components/auth_style.dart`, `lib/screens/init_screen.dart`, `lib/screens/products/products_screen.dart` (deklarasi font saja), `lib/models/Cart.dart`, `lib/helper/global_state.dart`, `lib/screens/details/details_screen.dart`, `lib/screens/details/components/rental_quantity_selector.dart`, `lib/screens/cart/cart_screen.dart`, `lib/screens/cart/components/{cart_card,check_out_card}.dart`, tes font yang ada, tes bisnis/antarlayar baru, dan laporan tahap ini.

## Dipertahankan dan batasan

Autentikasi, database, route, Provider, pencarian/kategori, katalog demonstrasi, riwayat dan fitur profil dipertahankan. Keranjang hanya di memori: navigasi tidak meresetnya, restart aplikasi meresetnya. Stok hanya batas katalog demonstrasi, belum ketersediaan berdasarkan tanggal. Tidak ada reservasi stok atau pembayaran terverifikasi pada tahap ini.
