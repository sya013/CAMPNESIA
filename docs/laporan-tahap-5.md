# Laporan Tahap 5 sebelum keputusan hapus akun

Tahap 5 belum selesai. Poin 1–3 serta bagian logout dan ubah profil pada poin 4 sudah dikerjakan. Pekerjaan berhenti pada pemeriksaan hapus akun sesuai instruksi pengguna: “Kalau endpoint belum ada, BERHENTI di poin ini dan tanyakan kebijakannya”. Poin 5, poin 6, dan audit akhir seluruh aplikasi belum dilanjutkan.

Tidak ada backend, kontrak API, schema, aturan bisnis, dependency, atau aset yang diubah. Provider/ChangeNotifier, named routes, HTTP client, formatter, tema, font dan ikon yang ada dipertahankan.

## Hasil pemeriksaan

| Pemeriksaan | Status | Bukti |
| --- | --- | --- |
| Seluruh tes Flutter | PASS | 163 tes lulus, termasuk delapan tes baru. `flutter test --no-pub --reporter expanded`; [log](../.dart_tool/stage5-all-tests.log). |
| Regresi profil dan tes baru | PASS | 12 tes terfokus lulus; retry profil, penyimpanan, input gagal, autentikasi dan ukuran teks. [Log](../.dart_tool/stage5-profile-tests.log). |
| Analyze | FAIL exit 1 | Tiga info lama file_names: Cart.dart, Order.dart, Product.dart. Tidak ada error, warning, atau lint baru. [Log](../.dart_tool/stage5-analyze.log). |
| Format | PASS | Formatter Dart resmi pada file yang diubah. |
| Aplikasi dijalankan | PASS kompilasi/server | Hot restart aplikasi pada http://127.0.0.1:8095 berhasil; halaman HTTP 200 dan memuat bootstrap Flutter. |
| Klik browser/ponsel nyata | FAIL verifikasi | Kendali Chrome sebelumnya tidak disetujui; hot restart mencatat No client connected. Interaksi di bawah merupakan WidgetTester, bukan klik browser nyata. |
| Mematikan Wi-Fi emulator dan membuka semua layar | FAIL belum dikerjakan | Termasuk poin 6 setelah titik berhenti. Tidak diganti klaim uji manual berdasarkan fixture. |
| Audit akhir seluruh lib/ | FAIL belum dikerjakan | Berada setelah titik berhenti. Pemeriksaan source pada bagian yang diubah tidak dianggap audit seluruh aplikasi. |

## Temuan endpoint

`php artisan route:list --path=api --except-vendor --no-interaction` berhasil dan menampilkan 15 route. Tidak ada route pemulihan kata sandi atau penghapusan akun. Source routes/api.php dan routes/web.php mendukung temuan tersebut.

- Masuk: POST /api/v1/login. Backend mengembalikan pesan gabungan “Surel atau kata sandi salah.” untuk email yang tidak ditemukan maupun kata sandi salah. Aplikasi mempertahankan pesan tersebut; tidak mengarang pesan akun tidak ditemukan atau mengungkap perbedaan yang tidak disediakan API.
- Daftar: POST /api/v1/register. Error validasi email dipetakan ke kolom Email. Pesan server dipertahankan; array pesan dirapikan menjadi baris teks, tanpa tanda kurung siku representasi List.
- Profil: PUT /api/v1/profile yang sudah ada. Field email tidak dikirim dari dialog Flutter ini.
- Keluar: POST /api/v1/logout menghapus token aktif. Ini bukan endpoint penghapusan akun.
- Lupa kata sandi: ada file layar/form Flutter lama, tetapi tidak ada endpoint pemulihan API. Tautan dari layar Masuk disembunyikan; tidak membuat backend, janji pengiriman email, kontak admin rekaan, atau alur pemulihan baru. File/route lama belum dihapus.
- Hapus akun: endpoint belum ada. Tidak dibuat tombol, layar konfirmasi, penjelasan akibat, atau permintaan penghapusan yang tidak didukung.

## Perubahan

- Label pembuka “Sewa perlengkapan outdoor” yang mengulang headline dihapus. Foto dan aset tetap. Tombol Masuk dan Daftar akun baru yang sudah sesuai dipertahankan.
- Judul layar masuk menjadi “Masuk”; sapaan dan kalimat pengisi dihapus. AuthScaffold tidak merender deskripsi kosong.
- Kata sandi tetap menggunakan label Bahasa Indonesia. Tooltip mata menyebut Tampilkan/Sembunyikan kata sandi dan ikon berubah mengikuti keadaan; targetnya diuji minimal 48dp.
- Nomor telepon dan kata sandi pendaftaran memakai placeholder kosong dan teks bantu terpisah yang tetap ada saat mengetik. Pesan error dapat membungkus tanpa maxLines yang memotongnya.
- Validasi nama/email/telepon/kata sandi/konfirmasi yang ada dipertahankan. Tidak menambah syarat kata sandi, persetujuan kebijakan privasi, atau aturan bisnis baru.
- Tombol autentikasi memperlihatkan loading dan teks tunggu untuk submit melalui tombol maupun aksi selesai pada keyboard. Guard permintaan yang sudah ada dipertahankan.
- Error masuk dari server dan kegagalan koneksi memiliki pesan berbeda. Error pendaftaran server tetap berada pada field terkait, termasuk Email.
- Teks pengisi “Akun penyewa” di bawah avatar dihapus. Nomor telepon kosong diberi keterangan Belum diisi.
- Dialog profil memakai label di atas input, bukan label pada garis outline. Semantics menghubungkan nama field dengan kontrolnya. Email tampil sebagai teks dengan keterangan “Email tidak bisa diubah.”
- Batas nama 100 yang sudah ada tidak diubah. Penghitung hanya tampil mulai 90 karakter. Nomor telepon memakai validator yang sama dengan pendaftaran serta teks bantu tetap.
- Penyimpanan profil memberi teks tunggu; error membungkus. Tes regresi menemukan retry sempat tertahan state error server lama, lalu source diperbaiki agar validasi memakai error terkini dan retry dapat menyimpan tanpa mengganti tes regresi.
- Logout tetap terlihat jelas, memerlukan konfirmasi, dan menampilkan teks tunggu saat proses berlangsung. Dialog dapat digulir untuk layar pendek/teks besar.
- Beberapa warna/teks profil dan field yang disentuh diarahkan ke ColorScheme/textTheme. Ini tidak dinyatakan sebagai penyelesaian audit hardcode seluruh lib/.

Motif identitas tetap foto alat dengan aksen teal; Lato, Raleway, Montserrat serta ikon yang ada dipertahankan untuk hierarki dan pengenalan. ENERGY 2 / RHYTHM 2 / MOTION 1. Tidak menambah dekorasi atau aset.

## Bukti per elemen

| Elemen | Hasil |
| --- | --- |
| Masuk pada layar awal | PASS widget: membuka layar masuk; foto mountain yang sudah ada tetap dipakai. |
| Daftar akun baru | PASS regresi: membuka pendaftaran dan dapat kembali. |
| Judul Masuk | PASS widget: judul dan tombol Masuk ada; sapaan lama tidak ada. |
| Kembali / Daftar akun / Masuk antarform | PASS regresi: perpindahan dan kembali tetap mempertahankan input tanpa menumpuk halaman duplikat. |
| Mata kata sandi | PASS widget: obscure berubah, tooltip mengikuti keadaan, ukuran minimal 48×48dp. |
| Lupa kata sandi | PASS pemeriksaan tampilan: tautan tidak ditampilkan; endpoint tidak tersedia menurut route:list. |
| Masuk dengan kredensial gagal | PASS widget: pesan server gabungan tampil dan sesi tidak dibuat. |
| Masuk ketika jaringan gagal | PASS widget: HTTP ClientException menampilkan pesan koneksi, sesi tetap tidak dibuat. Ini simulasi client, bukan mematikan Wi-Fi perangkat. |
| Submit dari keyboard | PASS widget: aksi done menampilkan Memproses, menonaktifkan tombol dan selesai setelah respons. |
| Telepon/kata sandi pendaftaran | PASS widget: teks bantu masih ada setelah input; placeholder aturan dihapus. |
| Email sudah digunakan | PASS widget: error server berada pada forceErrorText field Email, tanpa representasi List bertanda kurung siku. |
| Validasi telepon/email/konfirmasi | PASS regresi: input salah tetap menghasilkan error pada field terkait; tidak mengganti validasi lama agar tes lulus. |
| Ubah profil | PASS widget: label di atas input; email dan keterangan tidak bisa diubah; validasi telepon mencegah data salah dikirim. |
| Penghitung nama | PASS widget: tidak tampil pada nama pendek; tampil 90/100 mendekati batas. |
| Simpan perubahan | PASS regresi: error server mempertahankan input; retry berhasil memperbarui sesi dan data pengguna. |
| Batal ubah profil | PASS widget: dialog ditutup tanpa menyimpan input tidak valid. |
| Keluar akun / Batal | PASS widget: konfirmasi tampil dan batal mempertahankan sesi. |
| Keluar pada konfirmasi | PASS regresi sesi demo: keluar, membuka Masuk, dan rute terlindungi tidak dapat dibuka tanpa sesi. Penghapusan sesi akibat 401 pada seluruh layanan belum dikerjakan. |
| Hapus akun | Tidak ditambahkan; titik berhenti wajib karena API belum ada. |

Delapan tes baru memeriksa tampilan awal/form/profil pada 360×640dp dengan text scale 1,0, 1,3, 2,0 serta error server dan koneksi. Tidak ditemukan exception layout pada skenario tersebut. Ini belum audit seluruh layar pada ukuran itu.

Kontras dari tes tema: putih pada teal 8,83:1; teks abu-abu pada putih 5,60:1, panel 5,11:1, latar nonaktif 4,53:1. Semuanya minimal 4,5:1. Tidak menambah pasangan warna baru.

## Delivery Gate per item

Penilaian PASS berlaku pada bagian yang dikerjakan dan bukti yang disebutkan. Ini bukan pernyataan bahwa audit akhir seluruh aplikasi selesai. Pemeriksaan yang belum bisa dibuktikan ditandai FAIL verifikasi, mengikuti aturan pengguna yang meminta laporan jujur.

| Item | Hasil dan bukti |
| --- | --- |
| R-01 Gradien | PASS source: tidak menambah gradien. |
| R-02 Copy | PASS source lingkup edit: kalimat Bahasa Indonesia sentence case, tanpa em dash baru. |
| R-03 Responsif | PASS widget lingkup edit: 360×640dp, scale 1,0/1,3/2,0; audit seluruh aplikasi belum selesai. |
| R-04 Ikon | PASS source: ikon mata dan logout menjelaskan tindakan; ikon lama dipertahankan. |
| R-05 Struktur | PASS source: memperbaiki formulir dan profil yang ada, tanpa bagian template baru. |
| R-06 Tipografi | PASS source/tes regresi: font aplikasi yang ada dipertahankan. |
| R-07 Latar | PASS source: tidak menambah pola/dekorasi latar. |
| R-08 Panah | PASS source: tidak menambah panah dekoratif. |
| R-09 Badge | PASS source: tidak menambah badge pemasaran. |
| R-10 Glass | PASS source: tidak menambah glassmorphism. |
| R-11 Radius | PASS source: memakai radius kontrol/kartu dari token yang ada. |
| R-12 Shadow | PASS source: tidak menambah shadow besar. |
| R-13 Glow | PASS source: tidak menambah glow. |
| R-14 Kartu fitur | PASS source: tidak membuat kartu fitur baru. |
| R-15 CTA | PASS widget: Masuk, Daftar akun baru, Buat akun, Simpan perubahan, Batal, Keluar memiliki tindakan nyata. |
| R-16 Buzzword | PASS source lingkup edit: tidak menambah jargon pemasaran. |
| R-17 Angka | PASS: ukuran tes, limit lama 100 dan aturan minimal 8 berasal dari source/kontrak; tanpa statistik rekaan. |
| R-18 Testimoni | PASS: tidak menambah testimoni. |
| R-19 Animasi | PASS source: hanya indikator proses nyata, tanpa animasi dekoratif baru. |
| R-20 Identitas | PASS source: motif foto dan teal, font/ikon yang ada dipertahankan. |
| R-21 Tema | PASS batas lingkup: tidak menambah toggle tema di luar instruksi. |
| R-22 Ilustrasi | PASS: tidak menambah ilustrasi. |
| R-23 Aset | PASS source/tes: aset foto lama tetap, tidak mengubah aset. |
| R-24 Navigasi | PASS regresi autentikasi: maju/kembali dan pindah form bekerja. Tidak membuat tautan hapus akun palsu. |
| R-25 Kontras | PASS tes tema: rasio teks dan tombol yang digunakan minimal 4,5:1. |
| R-26 Kontrol | PASS widget/source lingkup edit: seluruh aksi form/profil berfungsi; pemulihan yang tidak didukung disembunyikan. |
| R-27 State | PASS pada proses yang disentuh: validasi, loading dan error. FAIL audit seluruh layar/offline: menunggu setelah titik berhenti. |
| R-28 FAQ | PASS batas lingkup: tidak membuat FAQ. |
| R-29 Palet | PASS source: tidak menambah warna, memakai tema/token yang ada. |
| R-30 Klona | PASS source: tidak menambah desain tiruan produk lain. |
| R-31 Alasan | PASS: label, helper tetap, counter mendekati batas dan error membungkus memiliki alasan keterbacaan; motif dijelaskan sebelum edit. |
| R-32 Keyboard | PASS widget untuk submit keyboard dan regresi navigasi; FAIL verifikasi urutan fokus seluruh aplikasi/browser nyata. |
| R-33 Edit source | PASS proses: apply_patch langsung pada source dan formatter resmi; tidak memakai skrip penggantian massal. |
| R-34 Tema yang dikirim | PASS batas lingkup: tetap satu tema yang sudah ada; tidak menambah mode tema. |
| R-35 Verifikasi | PASS tes/kompilasi; FAIL klik manual seluruh aplikasi, screenshot dan console browser nyata. |
| R-36 Klaim | PASS laporan: tidak mengklaim Wi-Fi emulator atau panel admin diuji ketika tidak dilakukan. |
| R-37 Arah | PASS: mengikuti arah pengguna 2/2/1 tanpa bertanya ulang. |
| R-38 Data | PASS: tidak membuat data akun/kontak/pemulihan rekaan. Data fixture terisolasi dalam tes. |
| R-39 Semantics | PASS widget/source: mata ber-tooltip/target 48dp, label field profil melalui Semantics; FAIL audit seluruh kontrol aplikasi karena belum dilanjutkan. |
| R-40 Performa | PASS batas perubahan: tidak menambah media/dependency; FAIL audit performa seluruh aplikasi karena belum dilakukan. |
| C-1 Keputusan disengaja | PASS: alasan perubahan tercatat pada rencana dan laporan. |
| C-2 Fungsi | PASS lingkup edit: kontrol diuji/source diperiksa; tidak membuat tombol hapus akun yang belum didukung. |
| C-3 Isi | PASS: label dan sapaan pengisi dihapus, informasi akun tetap. |
| C-4 Ketahanan | PASS skenario widget yang diuji; FAIL validasi menyeluruh offline/perangkat nyata. |
| C-5 Bukti | PASS: hasil tes, batas lingkup, endpoint dan keterbatasan dibedakan. |

Liveliness: PASS dalam lingkup edit, dial 2/2/1 tetap; foto adalah fokus layar awal; judul/field dan aksi menjadi fokus formulir; jarak memisahkan label, helper, error dan tindakan; satu aksen teal; motif serta arah ditetapkan sebelum perubahan.

Konflik sebelum edit: R-21 tidak memperluas cakupan ke toggle tema; R-27 tidak dijadikan alasan melompati titik berhenti; R-35 dan larangan skill menyerahkan FAIL tunduk pada aturan pengguna untuk laporan jujur; R-37 sudah disetujui.

## File berubah

- `lib/screens/splash/splash_screen.dart`
- `lib/screens/sign_in/sign_in_screen.dart`
- `lib/screens/sign_in/components/sign_form.dart`
- `lib/screens/sign_up/components/sign_up_form.dart`
- `lib/screens/auth/components/auth_scaffold.dart`
- `lib/screens/auth/components/auth_field.dart`
- `lib/screens/auth/components/auth_submit_button.dart`
- `lib/screens/profile/profile_screen.dart`
- `lib/screens/profile/components/edit_profile_dialog.dart`
- `lib/auth/api/auth_api_service.dart`
- `test/auth_stage5_test.dart` (baru, delapan tes)
- `test/widget_test.dart`: menarget tombol Masuk secara spesifik karena judul kini juga Masuk, serta memeriksa tautan pemulihan disembunyikan sesuai permintaan. Pemeriksaan mata dan navigasi tidak dikurangi.
- `docs/laporan-tahap-5.md` (baru)

## Belum dikerjakan dan keputusan pengguna

- Hapus akun: belum ada endpoint. Diperlukan keputusan apakah fitur ditunda, data pribadi dianonimkan dengan riwayat sewa dipertahankan, atau akun dihapus permanen. Kebijakan terhadap pesanan aktif dan data terkait juga belum ditetapkan. Tidak ada backend yang dibuat.
- Lupa kata sandi: tautan disembunyikan; endpoint dan kanal bantuan belum ditambahkan.
- Persetujuan kebijakan privasi tidak ditambah; keputusan isi kebijakan dan persetujuan tetap pada pengguna.
- Penanganan 401 global, pesan Sesi berakhir, silakan masuk lagi, mode offline semua layar dan uji Wi-Fi emulator belum dikerjakan karena berada setelah titik berhenti.
- Audit teks Inggris/Title Case seluruh lib/, audit hardcode/radius/font/lime, urutan fokus dan klik seluruh aplikasi belum dilakukan.
- Pembatalan otomatis, notifikasi push, status Ditolak/Terlambat tetap tidak ditambahkan.
- Pesan server masih menggunakan istilah Surel pada beberapa respons; ditampilkan apa adanya. Penyelarasan seluruh teks adalah bagian audit yang belum dilanjutkan.
- Tiga info penamaan file model lama tetap ada. Kendali browser nyata masih belum tersedia untuk klik manual.

Berhenti pada poin hapus akun dan menunggu keputusan pengguna. Tidak menyatakan Tahap 5 atau audit akhir selesai.
