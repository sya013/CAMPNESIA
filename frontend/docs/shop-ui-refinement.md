# CAMPNESIA — penyempurnaan halaman dalam

Perubahan ini merapikan Beranda, Katalog, Pesanan, dan Profil untuk penggunaan laptop serta HP. Login, Register, Logout, dan API akun tetap memakai alur yang sudah tersedia.

## Perubahan yang terlihat

- Laptop mulai lebar 1000 px memakai sidebar. Pada layar yang lebih kecil, navigasi utama tetap di bawah. Sidebar dapat digulir pada viewport pendek.
- Konten utama dibatasi maksimal 1200 px agar pencarian, banner, dan produk tidak membentang berlebihan pada monitor lebar.
- Identitas Forest Green dipakai bersama di halaman pembuka dan halaman dalam. Banner ungu, ikon kategori oranye, dan warna aktif lama diganti.
- Beranda memuat sapaan pengguna, pencarian, foto gunung lokal, jalur ke katalog, informasi uang muka/pengambilan, kategori aktif, serta panduan sewa.
- Grid produk memakai dua kolom pada HP, menambah kolom sesuai ruang yang tersedia, dan beralih ke satu kolom pada HP dengan teks besar. Tarif menggunakan Rupiah per hari; stok katalog dan akses detail ditampilkan dengan jelas.
- Katalog memakai pencarian dan kategori dari state aplikasi yang sama. Filter stok, reset, jumlah hasil, serta pengurutan harga berfungsi.
- Tab Pesanan tidak lagi berupa placeholder. Pesanan disaring berdasarkan user, status ditampilkan sesuai data, dan tombol rincian membuka daftar item, jadwal, tarif, uang muka, serta denda jika ada.
- Profil menampilkan nama, email, dan telepon akun. Foto orang lain serta tombol kamera/ubah profil yang kosong dihapus. Menu pesanan, panduan, dan logout memiliki aksi nyata.
- Badge notifikasi berangka tetap dan tombol favorit tanpa fungsi dihapus dari tampilan utama. Tidak ada jumlah pesanan, ulasan, promosi, atau notifikasi baru yang dikarang.

## Informasi sewa

Panduan menjelaskan pemilihan alat/tanggal, pemeriksaan admin, uang muka minimal 50%, pengambilan di toko, identitas asli, dan pengembalian sesuai PRD. Stok katalog tidak diklaim sebagai ketersediaan pasti pada tanggal tertentu.

Penyempurnaan ini tidak menambahkan backend katalog/transaksi. Katalog dan pesanan masih menggunakan state yang tersedia sebelumnya. Akun pengguna tetap menggunakan API autentikasi lokal yang dijelaskan di [panduan autentikasi](local-auth.md).

## File utama

| Bagian | File |
| --- | --- |
| Identitas dan tema | `lib/constants.dart`, `lib/theme.dart` |
| Shell desktop/HP | `lib/screens/init_screen.dart` |
| Layout dan empty state | `lib/components/shop_layout.dart` |
| Kartu dan grid alat | `lib/components/product_card.dart`, `lib/components/product_grid.dart` |
| Format tarif/tanggal | `lib/helper/display_format.dart` |
| Panduan penyewaan | `lib/components/rental_guide.dart` |
| Beranda | `lib/screens/home/home_screen.dart` dan komponen header, pencarian, banner, kategori, section, serta produk di `lib/screens/home/components/` |
| Katalog | `lib/screens/products/products_screen.dart`; halaman lama `favorite_screen.dart` meneruskan ke katalog yang sama |
| State pencarian | `lib/helper/global_state.dart` |
| Pesanan | `lib/screens/orders/order_history_screen.dart` |
| Profil | `lib/screens/profile/profile_screen.dart`, `components/profile_pic.dart`, `components/profile_menu.dart` |
| Aksen detail | `lib/screens/details/details_screen.dart`, `components/rental_quantity_selector.dart` — hanya warna |
| Tes | `test/shop_responsive_test.dart`, penyesuaian ekspektasi warna pada `test/widget_test.dart` |
| Pemeriksaan Chrome | `tool/auth_browser_check.dart` dengan opsi `CAMPNESIA_CAPTURE_SHOP=true` |

## Pemeriksaan

- Seluruh 45 tes Flutter lulus, termasuk 9 tes tampilan responsif dan interaksi halaman dalam.
- Tes mencakup viewport 320×568, 390×844, 844×390, 1024×600, 1440×900, dan 1920×1080.
- Teks 200% diuji pada HP kecil. Navigasi, filter, panduan, dan menu tetap dapat dijangkau tanpa RenderFlex overflow.
- Pencarian kosong/tidak ditemukan, reset filter, kategori, urutan harga, isolasi pesanan pengguna, dan rincian pesanan diuji.
- Alur autentikasi sebelumnya ikut diperiksa agar perubahan shell tidak membuka route tanpa sesi atau merusak logout.
- `flutter analyze --no-pub` menyisakan 12 lint informasional lama pada bagian lain; tidak ada error/warning atau lint baru.
- Build web dan APK debug berhasil. Interaksi Android fisik belum diuji karena tidak ada perangkat terhubung.

Pemeriksaan langsung di Chrome juga lulus untuk pendaftaran lewat API, penolakan password salah, login, navigasi desktop/HP, pemulihan sesi setelah refresh, logout, dan login ulang. Tujuh pratinjau Chrome disimpan di `build/shop-previews/`: Beranda, Katalog, dan Profil untuk desktop/HP, serta Pesanan desktop.

## Melihat hasil terbaru

Hentikan proses Flutter lama dan jalankan dari root proyek:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tool\run-local.ps1
```

Gunakan restart penuh agar shell navigasi dan tema baru diterapkan. Resize browser untuk membandingkan layout laptop dan HP. APK terbaru berada di `build/app/outputs/flutter-apk/app-debug.apk`.
