# CAMPNESIA — hasil tahap prioritas

> Catatan ini mendokumentasikan tahap sebelumnya. Integrasi pesanan tersimpan dan edit profil telah ditambahkan sesudahnya; lihat [hasil integrasi terbaru](orders-profile-integration.md).

Tanggal: 5 November 2026. Cakupan eksekusi pertama: audit, typography, keranjang dinamis, dan sinkronisasi estimasi Checkout. Redesign besar Beranda/Katalog belum dilakukan, sesuai strategi yang diminta.

## A. Audit dan fitur yang dipertahankan

[Audit sebelum perubahan](priority-refinement-audit.md) mencatat struktur, file yang diperiksa, masalah, benchmark, serta keputusan implementasi.

Arsitektur tetap Flutter + Provider. AuthController, AppSessionScope, AuthGate, route privat, login/register/logout, validasi form, penyimpanan sesi, dan backend Dart + SQLite tidak diganti. Tidak ada perubahan database, tabel, endpoint, atau konfigurasi launch VS Code. Pencarian, kategori, filter stok, pengurutan harga, tab pesanan, dan profil tetap menggunakan implementasi yang ada.

Masalah yang terverifikasi: keranjang berisi produk default setiap dibuka, jumlah Detail tidak diteruskan, periode hilang di Checkout, perhitungan memakai double dan tanggal default baru, serta Checkout membuat pesanan lokal tanpa API transaksi. Font Muli masih tersebar di beberapa halaman.

## B. Typography dan UI/UX

- Plus Jakarta Sans dibundel sebagai aset variable font dengan bobot 400/600/700 dan lisensi OFL; tidak menambah dependency atau memerlukan unduhan font saat runtime.
- Keluarga font dipusatkan melalui `CampnesiaTypography.family`. Tema global menetapkan heading 28/700, section 20/600, product title 16/600, body 14–16, tombol 15–16/600, caption 13. Deklarasi lama pada auth, navigasi, dan dropdown katalog diperbarui.
- Forest Green dan token warna yang sudah ada dipertahankan. Border input tema mengikuti Sage Border.
- Detail dan Keranjang menggunakan `ShopPage` yang sudah ada, dengan max-width. Detail memakai dua kolom pada area konten ≥800 px; layar kecil memakai satu kolom. Form/Checkout dapat digulir, termasuk pada landscape dan teks 200%.
- `RentalQuantitySelector` menjadi input terkontrol yang dipakai ulang oleh Detail dan Keranjang; minimal 1 dan tombol tambah dibatasi stok katalog.
- Detail menampilkan kategori, harga, stok katalog, deskripsi penuh, periode, jumlah dan estimasi. Rating hardcoded 4.7 serta aksi detail kosong dihilangkan. Data spesifikasi terstruktur belum ada pada model; tidak dikarang.
- Galeri lama dipertahankan, thumbnail dapat membungkus baris, dan data tanpa foto memiliki fallback. Produk aktual tetap memakai foto katalog yang sudah ada.
- Keranjang menyediakan ubah periode, tombol hapus dengan konfirmasi, serta swipe-to-delete yang tetap berfungsi. Empty state memiliki akses katalog.

Benchmark yang dapat dibaca: [Beranda Foresta Adventure](https://www.forestaadventure.com/) dan [Cara Sewa](https://www.forestaadventure.com/p/cara-sewa). Struktur pencarian/kategori dan informasi periode menjadi pertimbangan; halaman detail gagal dimuat dan interaksi transaksi situs tersebut tidak diverifikasi. Tidak mengambil logo, foto, konten promosi, atau aturan pembayaran Foresta.

## C. Keranjang dan estimasi biaya

Satu sumber state berada di `GlobalState`, dimulai kosong. `CartScreen` tidak membaca route arguments sebagai sumber keranjang dan tidak lagi memakai `demoCarts`. Detail menyimpan pilihan ke state sebelum membuka Keranjang.

Setiap entri immutable menyimpan referensi produk/ID, tarif integer saat dipilih, jumlah, tanggal mulai, dan tanggal kembali. Produk + tanggal kalender yang sama digabung; periode berbeda menjadi entri berbeda dengan key unik. Mengubah tanggal ke periode yang sudah ada juga menggabungkan jumlah. Tarif entri yang sudah ada dipertahankan ketika digabung.

Validasi menolak jumlah nol/negatif/melebihi stok, produk yang tidak ada di katalog, tanggal mulai yang lewat, dan tanggal kembali sebelum mulai. Jumlah untuk produk yang sama pada periode beririsan juga diperiksa terhadap batas stok katalog, termasuk tanggal kembali secara konservatif. Ini hanya pemeriksaan lokal; bukan reservasi atau ketersediaan real-time.

Perubahan jumlah, periode, penghapusan, dan total langsung memberi notifikasi UI. Navigasi tidak mereset isi. Perubahan identitas akun dan logout membersihkan keranjang; pembaruan profil dengan ID yang sama mempertahankannya.

Rumus estimasi:

```text
durasi = max(1, selisih tanggal kalender kembali dan mulai)
subtotal = tarif_harian_integer × jumlah × durasi
total = jumlah subtotal seluruh entri
minimum_DP = (total + 1) ~/ 2
sisa_jika_DP_minimum = total − minimum_DP
```

Selisih kalender dihitung melalui UTC berdasarkan komponen tahun/bulan/hari agar pergantian daylight saving pada perangkat lain tidak memotong durasi. Ini tidak mengubah tanggal yang ditampilkan kepada pengguna.

Contoh: Tenda Rp75.000 × 2 unit × 2 hari + Carrier Rp45.000 × 1 unit × 3 hari = Rp435.000. Minimum DP Rp217.500 dan sisa jika membayar DP minimum Rp217.500. Tarif ganjil Rp10.001 menghasilkan minimum DP Rp5.001 dan sisa Rp5.000.

Checkout membaca state yang sama dan menampilkan setiap alat, tarif, jumlah, periode, durasi, subtotal, total, minimum DP, dan sisa jika membayar DP minimum. Tidak ada tanggal baru/default di Checkout. Tidak ada pembayaran terverifikasi, sehingga tidak ditampilkan sisa pelunasan aktual atau status pembayaran berhasil. Tombol rincian membuka estimasi; tidak memanggil `addOrder` atau membuat pengajuan lokal palsu.

**Perbedaan dokumen:** rumus estimasi mengikuti permintaan eksplisit dan `docs/prd.md` A-03. `PRD_CAMPNESIA.md` memiliki aturan jam pengambilan 06.00 yang berbeda. Model `Order` lama beserta aturan riwayat/dendanya tidak diubah pada tahap ini. Aturan final perlu disatukan sebelum API transaksi diimplementasikan.

## D. Seluruh file yang diubah/ditambahkan

| File | Perubahan |
| --- | --- |
| `pubspec.yaml` | Registrasi font Plus Jakarta Sans |
| `assets/fonts/plus_jakarta_sans/PlusJakartaSans.ttf` | Aset font baru dari Google Fonts |
| `assets/fonts/plus_jakarta_sans/OFL.txt` | Lisensi font |
| `lib/constants.dart` | Token keluarga font dan pembaruan komentar token |
| `lib/theme.dart` | Font global, hierarchy typography, border Sage |
| `lib/screens/auth/components/auth_style.dart` | Font dan bobot tombol |
| `lib/screens/init_screen.dart` | Font navigasi |
| `lib/screens/products/products_screen.dart` | Font dropdown; tidak mengubah alur katalog |
| `lib/models/Cart.dart` | Model periode, jumlah, tarif snapshot dan subtotal; menghapus demoCarts |
| `lib/helper/global_state.dart` | Satu state keranjang, validasi, update/remove/merge, total, DP, isolasi sesi |
| `lib/screens/details/details_screen.dart` | Form periode/jumlah, estimasi, simpan pilihan ke state, batas lebar |
| `lib/screens/details/components/rental_quantity_selector.dart` | Input terkontrol yang dipakai ulang |
| `lib/screens/details/components/product_description.dart` | Deskripsi penuh, tarif, stok katalog; menghapus aksi kosong |
| `lib/screens/details/components/product_images.dart` | Fallback gambar, thumbnail Wrap, dua lint lama diperbaiki |
| `lib/screens/cart/cart_screen.dart` | Konsumsi state, empty state, daftar dengan key periode, swipe hapus |
| `lib/screens/cart/components/cart_card.dart` | Jumlah, periode, subtotal, edit tanggal, hapus |
| `lib/screens/cart/components/check_out_card.dart` | Ringkasan dan rincian estimasi tanpa transaksi palsu |
| `test/widget_test.dart` | Memuat font baru untuk regresi auth/layout |
| `test/shop_responsive_test.dart` | Memuat font baru untuk regresi halaman dalam |
| `test/register_api_widget_test.dart` | Memuat font baru |
| `test/cart_state_test.dart` | 8 tes bisnis keranjang/biaya/sesi |
| `test/cart_flow_test.dart` | 9 tes alur nyata widget dan responsivitas |
| `test/cart_browser_test.dart` | 3 tes widget yang juga dapat dijalankan pada platform Chrome |
| `docs/priority-refinement-audit.md` | Audit sebelum perubahan |
| `docs/priority-refinement-results.md` | Laporan hasil ini |

`pubspec.lock` tidak memerlukan dependency baru. Aset Muli lama tetap ada di disk, tetapi tidak digunakan oleh deklarasi font aplikasi.

## E. Hasil pengujian aktual

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter pub get` | Berhasil; tidak menambah package |
| Tahap typography: tiga file tes auth/layout | 36 tes lulus sebelum implementasi keranjang |
| `flutter test test/cart_state_test.dart --reporter expanded` | 8 tes lulus |
| Tes alur dan layout Detail/Keranjang/Checkout | 9 tes lulus; pemilih tanggal Detail dan edit rentang tanggal Keranjang benar-benar dioperasikan |
| `flutter test --reporter expanded` terakhir | **65 tes lulus**, tidak ada kegagalan |
| `flutter analyze` | **0 error, 0 warning, 8 info lint lama**; exit code 1 karena info. Baseline sebelum perubahan: 12 info |
| `flutter build web --no-web-resources-cdn` | Berhasil, output `build/web`; Wasm dry run juga berhasil |
| `flutter test --platform chrome test/cart_browser_test.dart --reporter expanded` | Belum selesai: runner macet saat memuat suite, walaupun headless Chrome dan renderer lokal berhasil diluncurkan; dihentikan setelah pemeriksaan diagnostik. Bukan hasil tes lulus |
| Android fisik/emulator | Belum diuji; `flutter devices` hanya menemukan Windows, Chrome, Edge |

Delapan info analyzer tersisa berada pada nama file model lama, `rounded_icon_btn.dart`, `complete_profile_form.dart`, `forgot_pass_form.dart`, `icon_btn_with_counter.dart`, dan `otp_form.dart`. Tidak menonaktifkan lint atau menyembunyikan laporan analyzer.

Suite VM mencakup ukuran 320×568, 390×844, 844×390, 1024×600, 1440×900, dan 1920×1080 pada halaman yang relevan. Detail/Keranjang/Checkout diuji pada 320×568, 844×390, 1024×600, 1440×900 dengan skala teks 100% dan 200%; tidak ditemukan overflow pada skenario tersebut. Tiga tes kompatibel browser juga lulus dalam suite VM; ini tidak sama dengan lulus pada Chrome.

| Acceptance | Bukti dan batas |
| --- | --- |
| TC-01 | Tes widget Splash dan navigasi lulus |
| TC-02–03 | Regresi widget login/logout serta repository/session lulus dengan fixture dan mock; tidak menjalankan akun nyata pada server produksi |
| TC-04–09 | Tes state dan alur widget memverifikasi kosong awal, Tenda + Carrier, update jumlah, hapus Carrier, serta buka ulang tanpa data default |
| TC-10–11 | Pemilih tanggal Detail dan edit rentang Keranjang dioperasikan; subtotal/durasi diperiksa |
| TC-12–13 | Checkout memakai data keranjang; total, DP genap/ganjil dan sisa diperiksa; tidak membuat pesanan |
| TC-14–16 | Regresi pencarian/kategori/urutan harga serta navigasi katalog ke Detail lulus |
| TC-17 | Build web lulus; verifikasi runtime Chrome belum selesai karena runner memuat suite tanpa hasil |
| TC-18 | Tidak ada perangkat Android terhubung; belum diuji langsung |

Perbaikan selama validasi mencakup penyesuaian tes dengan kontrol `TextField` milik date-range picker dan penyamaan label konfirmasi mode input dengan tombol Simpan. Seluruh hasil lulus di atas merujuk eksekusi terakhir setelah koreksi.

## F. Batasan

- Backend aktual tetap autentikasi lokal Dart + SQLite. Tidak ada API inventaris, pengajuan, verifikasi admin, pembayaran, atau reservasi stok.
- Empat produk, foto, tarif, dan stok katalog tetap data demonstrasi dari proyek. Spesifikasi terstruktur belum tersedia.
- Keranjang berada di memori: bertahan selama navigasi pada sesi aplikasi, tetapi refresh/restart mengosongkannya. Logout/pergantian akun sengaja mengosongkannya.
- Model Product dan Order lama masih mempunyai properti uang double. Alur baru mengubah tarif katalog ke integer saat membuat snapshot dan seluruh perhitungan keranjang/Checkout memakai integer. Migrasi model transaksi lama belum termasuk tahap ini.
- Tidak mengunggah bukti, menagih DP, atau menganggap estimasi sebagai transaksi yang tersimpan. Tidak ada pembayaran terverifikasi untuk menentukan saldo aktual.
- Tidak mengklaim audit visual manual penuh di Chrome/Android, ketersediaan real-time, atau kesiapan transaksi produksi.

## G. Rekomendasi berikutnya

1. Tinjau hasil tahap prioritas ini sebelum redesign besar Homepage/Katalog. Refinement berikutnya dapat berfokus pada penempatan pencarian/kategori dan kualitas foto tanpa menduplikasi produk.
2. Satukan aturan durasi dua PRD dan kebutuhan periode per item sebelum mendesain API transaksi.
3. Implementasikan API inventaris dan pengecekan ketersediaan berdasarkan tanggal, lalu API pengajuan/admin dengan snapshot tarif integer dan status yang benar.
4. Tambahkan alur bukti DP/verifikasi hanya setelah API dan pencatatan pembayaran tersedia; hitung sisa aktual dari pembayaran terverifikasi.
5. Jalankan pemeriksaan runtime Chrome pada runner yang berfungsi dan Android pada perangkat nyata; persistensi keranjang per akun dapat ditambahkan bila memang dibutuhkan.

Untuk melihat font terbaru pada aplikasi yang sedang berjalan, lakukan restart penuh Flutter. Konfigurasi `launch.json` yang sudah ada tetap dapat digunakan.
