# Campnesia UAS — Stage 4B.4: Git Ownership Audit

Tanggal: 23 November 2026, Asia/Jakarta. Workspace: `C:\hehe\campnesia\integration-workspace`.

## 1. Hasil pemeriksaan

**Ownership mismatch terkonfirmasi; belum dilakukan perbaikan.** Owner workspace dan `.git` berbeda dari identitas proses yang menjalankan perintah Git. Semua direktori yang diminta memiliki owner yang sama. Perlindungan ownership Git tetap aktif dan menolak dua perintah repository.

Identitas akun dan SID proses diperiksa di memory melalui WindowsIdentity, lalu dibandingkan dengan SID owner dari security descriptor. Nama akun dan SID tidak ditampilkan atau dicantumkan dalam laporan. Identitas proses ini adalah konteks eksekusi terminal Codex pada sesi audit, bukan bukti identitas seluruh proses UI/host yang mungkin menjalankannya.

| Direktori | Owner sama dengan proses? | Owner dibanding workspace | Inheritance | ACL |
|---|---|---|---|---|
| Workspace root | Tidak | Acuan | Aktif | 8 ACE, seluruhnya inherited Allow |
| `.git` | Tidak | Sama | Aktif | 8 ACE, seluruhnya inherited Allow |
| `backend` | Tidak | Sama | Aktif | 8 ACE, seluruhnya inherited Allow |
| `frontend` | Tidak | Sama | Aktif | 8 ACE, seluruhnya inherited Allow |
| `docs` | Tidak | Sama | Aktif | 8 ACE, seluruhnya inherited Allow |

Kelima path berupa direktori dan tidak ditandai reparse point menurut metadata yang diperiksa. Tidak menelusuri ACL setiap file anak, parent di luar workspace, isi `.git`, hook, remote URL atau konfigurasi sensitif.

Pola ACL yang sama ditemukan pada kelima direktori:

- **Authenticated Users:** inherited Allow Modify/Synchronize untuk direktori saat ini. Ada pula ACE inherit-only dengan generic rights termasuk write, yang diteruskan ke container/object anak. Ini menunjukkan akses tulis grup umum, bukan hanya pemilik tunggal.
- **Users:** inherited Allow ReadAndExecute/Synchronize dengan pewarisan ke anak.
- **SYSTEM dan Administrators:** inherited Allow FullControl, dapat diwariskan ke anak.
- Tiga principal lain: inherited Allow Modify/Synchronize, dapat diwariskan ke anak; identitas disamarkan. Tidak mengklasifikasikannya sebagai grup umum tanpa pemeriksaan lebih lanjut.

Tidak ada Deny ACE pada lima ACL yang dibaca. Ini bukan pengujian effective access atau bukti semua anggota grup benar-benar dapat menjalankan operasi tertentu; token, kebijakan mesin, permission child dan pembatasan sandbox dapat memengaruhi hasil. Tidak melakukan write probe, impersonation atau perubahan ACL.

### Pemeriksaan Git yang diminta

Semua perintah dijalankan dari workspace, menggunakan `--no-optional-locks`, tanpa override konfigurasi atau trust.

| Perintah | Exit code | Hasil |
|---|---|---|
| `git --no-optional-locks rev-parse --show-toplevel` | 128 | Ditolak: dubious ownership. Top-level menurut Git belum berhasil diperoleh |
| `git --no-optional-locks status --short` | 128 | Ditolak: dubious ownership. Status tracked/untracked/staged belum diketahui |
| `git --no-optional-locks config --show-origin --get-all safe.directory` | 1 | Tidak mengembalikan nilai dan tidak ada stderr; tidak ada origin/value yang dapat dilaporkan |

Error utama untuk dua perintah pertama:

```text
fatal: detected dubious ownership in repository at 'C:/hehe/campnesia/integration-workspace'
```

Baris diagnostik yang memuat akun/SID dan saran perubahan konfigurasi disaring sebelum output. Query safe.directory yang tidak mengembalikan nilai berarti tidak ada matching value dalam konteks konfigurasi yang terbaca oleh perintah tersebut. Ini bukan bukti seluruh akun Windows, sesi, scope konfigurasi lain atau konfigurasi yang tidak dapat diakses mempunyai hasil sama.

## 2. Penyebab dan ketidakpastian

**Penyebab langsung yang didukung bukti:** identitas proses saat ini berbeda dari owner workspace/`.git`, dan Git menolak mempercayai repository dalam konteks ini. Hak baca/tulis filesystem tidak menyamakan ownership: proses dapat membaca dokumen dan membuat laporan berizin sambil tetap ditolak Git.

Menurut [dokumentasi resmi Git — safe.directory](https://git-scm.com/docs/git-config#Documentation/git-config.txt-safedirectory), pengecualian trust untuk repository ber-owner lain diproses melalui protected configuration. Pengecualian tersebut tidak mengganti owner atau memperketat ACL.

**Hipotesis asal mismatch, belum dibuktikan:** workspace dibuat/disalin/diekstrak oleh akun lain; proses persiapan dan sesi sekarang menggunakan identitas Windows berbeda; atau security descriptor dipertahankan saat transfer. Kesamaan owner dan pola ACL di lima direktori konsisten dengan persiapan workspace yang seragam, tetapi tidak membuktikan siapa pembuatnya atau operasi mana yang terjadi.

Tidak membaca event log, riwayat provisioning atau metadata sensitif untuk menentukan kronologi. Identitas pemilik yang diinginkan, alasan pemilihan owner saat setup, kepercayaan terhadap isi repository dan kebutuhan mempertahankan owner managed masih belum diketahui. Tidak menyimpulkan ada kompromi, kerusakan repository atau credential leak hanya dari mismatch ini.

## 3. Risiko

| Prioritas | Risiko |
|---|---|
| P0 — penghambat audit | Status Git/tracking/history dan pemeriksaan exposure lanjutan belum dapat dinyatakan lulus. Error tidak boleh dianggap status repository kosong/bersih |
| P1 — trust repository | Memberi trust pada repository yang dapat ditulis pihak luas meningkatkan risiko menerima konfigurasi/hook/source yang telah diubah pihak lain |
| P1 — akses lokal | Authenticated Users mempunyai hak tulis yang diwariskan, sedangkan Users mempunyai akses baca. Pergantian owner atau trust Git saja tidak mengamankan `.env` lokal kelak |
| P1 — perbaikan salah sasaran | Perubahan owner/ACL rekursif dapat merusak workflow managed; transfer workspace dapat kehilangan perubahan belum committed atau mempertahankan ACL lama |

Tidak ada secret, credential, `.env`, data database atau isi file sensitif dibaca untuk audit ini. Risiko file secret bersifat prospektif; tidak mengklaim telah memeriksa ACL file `.env` aktual.

## 4. Perbandingan opsi penyelesaian

Seluruh opsi di bawah hanya rekomendasi untuk keputusan tahap terpisah. Tidak ada perintah perbaikan dijalankan atau pengecualian trust ditambahkan.

| Opsi | Manfaat | Batasan/risiko dan prasyarat |
|---|---|---|
| Menjalankan pekerjaan dengan akun pemilik yang sah | Menyelaraskan identitas proses dan ownership tanpa pengecualian Git | Akun pemilik harus memang diperuntukkan menjalankan pekerjaan dan diizinkan platform. Jangan melakukan impersonation, mengambil credential atau mengubah batas sandbox. ACL grup luas tetap perlu review |
| Transfer ke workspace milik akun kerja yang disepakati | Dapat menghasilkan lokasi kerja dengan owner/ACL yang sesuai sejak awal | Memerlukan izin copy/transfer, inventaris state lokal termasuk perubahan belum committed, verifikasi integritas source/history dan review ACL tujuan. Move biasa pada volume yang sama tidak menjamin owner/ACL berubah. Jangan menganggap clone bersih mewakili semua state lokal |
| Penyesuaian ownership/ACL pada lokasi saat ini | Menyelesaikan alignment dan memperketat akses jika dirancang tepat | Mutasi security descriptor, berpotensi memerlukan administrator dan mengganggu akun managed. Menyesuaikan ACL saja tidak menyamakan owner; mengganti owner saja tidak mencabut grup luas. Perlu target akun, scope dan rencana pemulihan yang disetujui |
| `safe.directory` untuk path workspace exact | Pengecualian trust yang didokumentasikan untuk repository ber-owner berbeda yang memang dipercaya | Hanya setelah pengguna menyetujui kepercayaan dan memeriksa siapa yang dapat menulis repository. Gunakan protected configuration yang sesuai, tanpa wildcard atau cakupan parent. Tidak memperbaiki owner/ACL dan tidak otomatis berlaku pada akun/sesi lain |

Wildcard trust dan bypass per-command tidak digunakan. Menaruh trust di konfigurasi lokal repository sendiri bukan pengganti protected configuration. Audit ini tidak mengizinkan penerapan pengecualian spesifik sekalipun.

## 5. Rekomendasi dan prasyarat tahap berikutnya

**Utamakan penetapan satu identitas kerja yang sah dan selaras dengan model ownership platform.** Karena owner saat ini mungkin bagian workflow managed dan ACL memberikan akses luas, jangan langsung mengambil alih owner atau menambahkan safe.directory.

1. Pengguna/pengelola menentukan apakah pekerjaan harus tetap berjalan sebagai pemilik existing atau menggunakan workspace milik akun kerja yang sekarang. Konfirmasi model eksekusi yang didukung tanpa membuka credential atau mengubah sandbox.
2. Review dan sepakati akses tulis/baca yang benar untuk workspace, `.git` dan calon file secret lokal. Tentukan apakah perbaikan ACL perlu dilakukan sebagai tahap khusus; jangan hanya menghilangkan error Git.
3. Pilih satu opsi pada tabel, termasuk scope dan dampaknya, lalu dapatkan izin eksplisit sebelum mutasi, transfer, pergantian akun atau trust exception. Jika owner berbeda memang disengaja, safe.directory exact hanya layak setelah repository dan writer-nya dipercaya serta risiko ACL ditangani/disetujui.
4. Setelah tindakan berizin selesai, ulangi lima pemeriksaan owner/ACL dan tiga perintah Git pada identitas yang benar. Verifikasi hasil nyata; jangan berasumsi perbaikan berhasil.
5. Baru lanjutkan pemeriksaan tracking/ignore/history yang tertunda dari Stage 4B.3. Jangan membuat `.env`, mengisi secret, menjalankan provisioning atau aplikasi hanya karena Git kemudian dapat membaca repository.

Hanya laporan `docs/git-ownership-audit-stage-4b-4.md` dibuat sesuai izin pengguna. Tidak mengubah Git config/safe.directory, ownership, ACL, registry, environment Windows, permission, source atau file lain. Tidak melakukan operasi Git mutatif, pembacaan remote URL/secret, koneksi database atau eksekusi Composer/Artisan/npm/migration/seeder/test/aplikasi.

**STOP — audit selesai. Tidak ada perbaikan otomatis dilakukan.**
