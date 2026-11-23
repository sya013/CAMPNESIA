# Campnesia UAS — Stage 4B.7: Final Ownership & Permission Plan

Tanggal: 23 November 2026, Asia/Jakarta. Workspace: `C:\hehe\campnesia\integration-workspace`.

## 1. Keputusan rencana final

**Opsi utama: pertahankan workspace existing, selaraskan ownership dengan identitas kerja yang sah, dan terapkan batas DACL terkontrol di workspace.** Pertahankan seluruh source, state lokal, struktur frontend/backend/docs dan cakupan lifestyle. Tidak menggunakan safe.directory sebagai penyelesaian utama dan tidak mengubah permission parent/drive.

Alasan: perubahan dapat difokuskan pada workspace yang sudah digunakan, tanpa transfer source/history/perubahan belum committed dan tanpa menambah lokasi kerja baru. Ini **pilihan rencana**, bukan pernyataan bahwa hardening existing sudah layak dieksekusi. Pemetaan identitas managed, owner yang diizinkan platform, recovery dan risiko ancestor harus lolos terlebih dahulu.

**Alternatif:** transfer terkontrol ke lokasi privat baru hanya bila lokasi existing tidak dapat diamankan dalam batas workspace atau alignment ownership tidak didukung platform. Jangan berpindah otomatis. Path tujuan, akses tool, salinan state lokal dan izin transfer memerlukan keputusan terpisah.

Audit ini hanya membaca bagian relevan laporan Stage 4B.3–4B.6 dan membuat laporan ini. Tidak melakukan audit ACL/Git/source ulang, membuat `.env`, membaca secret, atau melakukan perbaikan. Tanggal/status hasil terdahulu tetap bukti dokumenter, bukan hasil pengujian terkini.

## 2. Dasar keputusan dan batas kepastian

| Dasar | Hasil yang dipakai |
|---|---|
| Stage 4B.3 | Ignore environment inti tersedia, backup nama bebas belum menyeluruh; tracking/history belum lulus; cache/log/mail dapat menyimpan secret |
| Stage 4B.4 | Owner workspace/.git berbeda dari proses; Git rev-parse/status exit 128; query safe.directory tidak mengembalikan nilai. Tidak diuji ulang pada tahap ini |
| Stage 4B.5 | ACL luas diwariskan dari parent; tiga principal tambahan berasal dari aturan explicit parent. Peran managed/effective access belum dipastikan; desain allowlist dan protected DACL belum diterapkan |
| Stage 4B.6 | `.env` lokal tetap keputusan desain; debug/log/mail perlu penyesuaian, tanpa config cache lokal; runtime/transport/redaction belum terbukti |

Kesimpulan yang belum boleh dibuat: repository bersih dari secret, owner existing salah secara administratif, principal tambahan tidak diperlukan, atau aplikasi akan berjalan setelah ACL diubah. Perbaikan permission tidak menyelesaikan dependency, provisioning database, UI atau logging dengan sendirinya.

## 3. Model identitas kerja dan Codex

### Model utama untuk demo lokal

Gunakan **satu identitas kerja Windows biasa yang disetujui platform** untuk pengembangan/Git dan proses Laravel lokal. Owner workspace dan `.git` diselaraskan dengan identitas kerja tersebut melalui tindakan berizin, atau platform menjalankan pekerjaan pada owner existing bila itu identitas yang memang ditetapkan. Tidak memilih nama akun/SID di laporan ini dan tidak membuat akun OS baru.

Ini satu model alignment, bukan izin mengganti identitas proses atau mengambil alih owner managed. Jika platform tidak mendukung alignment tanpa trust exception/perubahan eksternal yang tidak disetujui, rencana berhenti untuk keputusan alternatif.

Model satu identitas mengurangi kebutuhan konfigurasi service/account baru untuk UAS. **Konsekuensinya: Laravel mempunyai hak NTFS akun kerja; kebutuhan read-only runtime bukan isolasi yang ditegakkan dari pemilik source.** Pengembangan/runtime tidak dijalankan sebagai administrator atau SYSTEM untuk mengatasi error akses.

Codex dapat memakai token/principal managed berbeda dari akun interaktif. Sebelum perubahan, pemetaan privat wajib menjelaskan principal mana yang diperlukan untuk read/edit source, menjalankan Git, dan akses tool yang didukung. Restricted token mungkin membutuhkan beberapa kondisi akses sekaligus; kesamaan nama tampilan atau grant satu akun belum membuktikan akses tool cukup.

Principal managed yang belum dipahami adalah **blocker implementasi**, bukan kandidat penghapusan otomatis. Jangan mempertahankan grant luas selamanya sebagai alasan tidak memetakan kebutuhan. Setelah pemetaan, beri hanya principal terverifikasi pada area yang dibutuhkan; pemisahan file sensitif tetap ditinjau khusus.

### Batas perlindungan secret

- Codex/operator/PHP dengan identitas sama dan hak baca `.env` tidak dapat dibedakan berdasarkan niat proses oleh ACL. Larangan membaca `.env` tetap aturan workflow, bukan jaminan isolasi NTFS.
- Principal yang dapat mengubah source yang dijalankan pembaca `.env` tetap bagian batas kepercayaan; menolak akses langsung ke file secret saja tidak membuktikan isolasi kuat dari writer kode tersebut.
- Akun Windows berbeda untuk PHP dapat menjadi penguatan nanti, setelah kebutuhan dan dukungan platform disetujui. Itu bukan prasyarat diam-diam atau akun baru yang dibuat pada rencana utama.
- `campnesia_app`, `campnesia_migrate`, `campnesia_test` adalah peran MySQL yang direncanakan, bukan principal Windows untuk ACL. Tidak ada akun/database/credential dibuat oleh tahap ownership.

## 4. Allowlist ACL per area

Seluruh matriks adalah **target rancangan**, belum diterapkan. M = Modify; RX = ReadAndExecute; R = Read; F = FullControl. SYSTEM dan Administrators mendapat F pada area terkelola sebagai jalur administrasi/recovery, bukan akses runtime sehari-hari. Akun kerja memakai M untuk operasi normal, tanpa tambahan F hanya untuk editing/Git. Owner tetap pihak tepercaya dengan kemampuan pengelolaan DACL sesuai Windows.

| Area | Akun kerja | Principal managed terverifikasi | Kebutuhan Laravel | Boundary |
|---|---|---|---|---|
| Workspace root | M | Traverse/read dan M hanya area yang perlu dikelola; jangan otomatis grant seluruh subtree | Traverse menuju backend | Protected DACL baseline; tidak menerima grant umum parent |
| `frontend`, `docs` dan source biasa | M | R/RX atau M sesuai tugas yang disetujui | Tidak perlu akses frontend/docs | Warisi baseline aman; tambahan scoped bila diperlukan |
| `.git` | M untuk lock/temp/rename/metadata Git | R untuk inspeksi; M hanya bila workflow Git tulis kelak memang diizinkan dan memerlukan | Tidak diperlukan secara fungsional | Tidak dibuka ke semua Users/Authenticated Users; kebutuhan Git bukan izin commit/push |
| `backend` source/config/vendor/public | M | R/RX atau M untuk source yang ditugaskan, bukan otomatis secret/runtime data | RX fungsional | Source writer harus dipercaya; jangan memberi F untuk menjalankan PHP |
| `backend/.env` kelak | Read/Write; hak replace/delete hanya sesuai workflow editor berizin | Tidak ada grant terpisah secara default; jika token akun sama, hak akun kerja tetap berlaku | R fungsional | File protected dengan allowlist explicit; tidak diwarisi managed/source wildcard secara otomatis |
| `backend/.env.testing` kelak | Privat untuk pengelola test yang disetujui | Tidak dibuka otomatis | Tidak diperlukan runtime demo | Pengecualian protected terpisah; model satu identitas tidak memberi isolasi antarproses |
| `backend/storage/framework/sessions` | M | Tidak dibuka untuk inspeksi isi oleh Codex; akses tambahan hanya kebutuhan terverifikasi | M fungsional | Payload sensitif; pengecualian scoped dari baseline source |
| `backend/storage/framework/cache` | M | Tidak ada grant tambahan tanpa kebutuhan tool yang jelas | M pada data/locks yang diperlukan | Cache aplikasi terpisah dari config cache; bukan area public |
| `backend/storage/framework/views` | M | Sesuai kebutuhan build/tool yang terverifikasi | M untuk compiled views | Jangan reset seluruh storage hanya demi folder ini |
| `backend/storage/app/private` | M untuk pengelolaan berizin | Tidak dibuka otomatis | M untuk upload/cleanup aplikasi | Bukti pembayaran tidak dibaca untuk verifikasi permission |
| `backend/storage/app/public` | M | Sesuai kebutuhan asset yang disetujui | R/M sesuai operasi aplikasi | Hanya aset yang memang boleh dipublikasikan; `.env`/log tidak ditempatkan di sini |
| `backend/storage/logs` | M untuk pengelolaan berizin | Tidak otomatis membaca log aktual | Create/write yang diperlukan handler; M bila rotasi memerlukannya | ACL privat dan redaction Stage 4B.6 tetap wajib |
| `backend/bootstrap/cache` | M untuk maintenance berizin | Hanya kebutuhan dependency/tool yang disetujui | R; write hanya bila kebutuhan framework terbukti | Tidak mengizinkan config cache secret sebagai efek samping start |

Hak runtime pada tabel menyatakan kebutuhan fungsional. Pada model satu identitas, PHP tetap mempunyai M akun kerja pada area yang bersangkutan. Jika runtime dipisah nanti, matriks menjadi dasar grant Windows tersendiri: RX kode, R `.env`, write scoped; tanpa akses `.git`, frontend atau `.env.testing`.

Grup umum Everyone/Users/Authenticated Users **tidak mendapat Allow umum pada subtree privat** dalam target akhir. Jangan menambahkan blanket Deny karena akun kerja/managed dapat anggota grup tersebut. Grant lama dihapus/dipersempit hanya setelah kebutuhan pemegangnya dipetakan, akses pengganti dan recovery siap, serta izin implementasi ada.

### Urutan inheritance yang ditargetkan

1. Susun protected DACL workspace dengan allowlist yang disetujui; jangan sekadar mengonversi semua inherited ACE luas menjadi explicit lalu menganggapnya aman.
2. Scope grant managed melalui child/area yang diperlukan. Jika grant M diwariskan ke seluruh source, `.env` dan area data privat harus menjadi pengecualian protected yang tidak menerima grant itu secara otomatis.
3. `.git`, source, runtime data dan file environment diverifikasi sebagai kelompok terpisah. Existing explicit/protected ACE ditinjau sebelum propagasi; tidak reset rekursif buta.
4. `.env` hanya dibuat setelah gate permission/tracking lulus dan izin pembuatan diberikan, tanpa overwrite. Tentukan ACL sejak penciptaan atau sebelum secret diisi. Editor atomic-save harus mempertahankan ACL yang benar pada file pengganti/temp.
5. Risiko hak penghapusan/rename ancestor tetap dinilai. Batas workspace tidak mengubah ACL parent; jangan menjanjikan namespace sepenuhnya terlindungi dari ancestor yang dapat dimodifikasi pihak lain.

Tidak ada ACL recipe final berbasis SID atau command mutasi siap-eksekusi disertakan. Mapping role ke principal nyata serta pengecualian tiap path masih menjadi prasyarat konkret sebelum otorisasi perubahan.

## 5. Recovery dan backup security descriptor

**Snapshot dan rencana pemulihan harus tersedia sebelum owner/DACL diubah.** Snapshot belum dibuat oleh tahap ini.

Operator berwenang menyiapkan snapshot privat yang memuat owner, group, DACL, flags protection/inheritance, relative path, tipe objek dan reparse metadata; sertakan SACL hanya jika memang diperlukan dan privilege pembacaannya disetujui. Ekspor DACL saja tidak otomatis menjadi backup owner atau semua atribut security descriptor. Pastikan metode restore mencakup atribut yang akan diubah.

Snapshot mencakup objek yang akan dimutasi, parent boundary relevan sebagai referensi read-only, serta existing child dengan explicit/protected exceptions. Jangan menyalin isi `.env`, log, sesi, database atau proof sebagai bagian backup permission. Simpan metadata tool/version, manifest scope dan checksum artefak descriptor tanpa memasukkan identitas ke laporan publik.

Pilih **lokasi recovery privat non-repository yang sudah disetujui** dan tetap dapat diakses operator recovery bila ACL workspace gagal. Snapshot dapat memuat nama akun/SID sehingga tidak boleh berada di docs, Git, public, asset atau log umum. Karena lokasi itu di luar workspace, penulisannya membutuhkan **izin pengecualian terpisah untuk artefak recovery saja**; tidak mengubah ACL parent/drive. Jika izin/lokasi recovery tidak tersedia, implementasi existing ditunda. Audit ini tidak memilih/membuat path luar workspace.

Tidak cukup menyimpan satu snapshot di dalam direktori yang mungkin terkunci oleh perubahan yang sama. Jalur SYSTEM/Administrators/pengelola recovery yang sah harus dikonfirmasi terlebih dahulu melalui prosedur yang didukung platform; jangan menganggap label F pada desain membuktikan sesi recovery siap.

### Kondisi berhenti dan pemulihan

| Keadaan | Tindakan pada implementasi berizin |
|---|---|
| Snapshot tidak lengkap/tidak dapat dibaca pemulih | Jangan mulai mutation |
| Codex/akun kerja kehilangan akses setelah satu batch | Hentikan batch berikutnya. Gunakan operator recovery sah; jangan memperluas trust/permission sebagai workaround |
| Git tetap menolak ownership | Hentikan, periksa alignment yang disetujui; jangan tambah safe.directory atau membuat repository alternatif untuk bypass |
| Grant grup umum atau managed exception tidak sesuai manifest | Hentikan sebelum secret/aplikasi; review atau restore batch yang disetujui |
| Implementasi parsial/tidak jelas hasilnya | Catat path/status nonrahasia dan minta keputusan; jangan mengulang seluruh reset rekursif |

Restore dilakukan hanya oleh pihak berwenang pada scope batch yang berubah, dengan urutan yang menjaga akses recovery dan mengembalikan atribut owner/DACL yang memang dibackup. Tidak overwrite source/data atau membersihkan Git. Mengembalikan ACL lama berarti dapat mengembalikan risiko luas sebelumnya; setelah rollback, secret belum boleh dibuat/diisi dan tahap dinyatakan belum lulus.

Persetujuan implementasi harus menyatakan apakah rollback ke snapshot batch diperbolehkan serta siapa yang menjalankannya. Tidak mengasumsikan izin memperbaiki satu hal berarti boleh memulihkan semua ACL tanpa batas. Backup file proyek/data dan backup security descriptor adalah dua kebutuhan berbeda.

## 6. Urutan implementasi dan verifikasi dengan gerbang izin

| Fase | Pekerjaan yang direncanakan | Bukti lulus/gerbang |
|---|---|---|
| A — keputusan | Setujui opsi existing, identitas kerja/owner, kebutuhan managed dan batas ancestor yang dapat diterima | Mapping privat role/principal/path dan risiko disetujui. Jika belum lengkap, tidak ada mutation |
| B — persiapan recovery | Snapshot descriptor, manifest batch dan rencana pemulihan pada lokasi privat berizin | Artefak lengkap, checksum dan akses pemulih terverifikasi; tidak menyalin secret |
| C — alignment dan boundary awal | Tindakan owner/workspace boundary oleh operator sah, tanpa mengubah parent/Git config | Owner/protected DACL sesuai manifest; akun kerja dan tool managed masih dapat melakukan operasi yang diizinkan |
| D — child ACL scoped | Terapkan baseline `.git`/source dan pengecualian runtime/private/cache; `.env` belum dibuat | Tidak ada grant umum tak terencana, explicit exceptions dipertahankan/diganti sesuai review; tidak ada reset massal |
| E — verifikasi permission | Metadata sebelum/sesudah, owner, inheritance dan scope ACE; effective access dengan data sintetis nonsecret jika diizinkan | Akses yang dibutuhkan berhasil dan akses pihak tak disetujui ditolak dalam konteks yang diuji. Bukan hasil Get-Acl saja |
| F — verifikasi Git | Ulang rev-parse/status serta tracking/check-ignore/history berbasis nama dalam konteks kerja sah | Exit/status diinterpretasikan benar; tidak menggunakan trust bypass; remote URL/secret tidak dicetak |
| G — editor/backup | Verifikasi create/replace/rename dummy nonsecret, ACL hasil editor dan recovery descriptor | Tidak menggunakan `.env` aktual sebagai probe. Tidak menjalankan aplikasi/test suite |
| H — tahap environment terpisah | Setelah laporan permission lulus dan izin baru, buat `.env` privat tanpa overwrite, isi secret secara lokal | ACL/tracking final valid; konfigurasi/log/mail Stage 4B.6 mendapat persetujuan implementasi tersendiri |

Fase C–G memerlukan izin tindakan dan pengujian yang spesifik. Write probe sintetis tetap operasi tulis, bukan bagian audit read-only ini. Pemeriksaan tracking/history belum aman dinyatakan lulus hanya karena Git status berhasil. Pembacaan status/nama file tidak boleh berkembang menjadi dump konfigurasi/patch bersecret.

Tahap ini tidak menjadwalkan Composer/Artisan/npm, pembuatan akun/database, migration/seeder/test, launcher atau menjalankan Laravel/Flutter. Uji runtime dan backup isi data tetap pekerjaan berizin lain, sesudah permission/secret/logging siap. Cakupan lifestyle tidak dikurangi untuk mengatasi blocker environment.

## 7. Alternatif dan batas kegagalan opsi utama

**Aktifkan pembahasan lokasi privat baru bila** owner managed tidak boleh diselaraskan, kebutuhan akses tool tidak dapat dipenuhi tanpa grants yang terlalu luas, atau integritas ancestor tidak dapat diterima tanpa perubahan di luar workspace. Jangan melakukan hardening parent bersama hanya untuk memaksakan opsi utama.

Transfer alternatif harus berupa proyek tindakan terpisah: pilih path privat yang dapat diakses platform secara sah, tetapkan owner/DACL tujuan sebelum membawa data, freeze source, inventaris working tree/index/history dan perubahan belum committed, lalu salin secara terkontrol dan verifikasi integritas. Tidak hanya clone clean/checkout commit, karena dapat kehilangan state lokal.

Pertahankan workspace sumber tanpa perubahan sampai tujuan diverifikasi dan perpindahan kerja disetujui. Tidak menghapus/memindahkan source atau memakai transfer untuk menghindari ownership protection Git. Owner/ACL tidak otomatis menjadi benar hanya karena folder dipindah; mekanisme copy/restore security descriptor harus direview.

Safe.directory spesifik bukan bagian rencana utama maupun fallback otomatis. Jika platform ternyata mengharuskan owner berbeda dan pengguna ingin trust exception, itu keputusan keamanan tersendiri setelah penilaian writer/ACL, bukan substitusi bagi permission privat. Wildcard trust dan bypass tidak diusulkan.

## 8. Keputusan yang membutuhkan persetujuan terpisah

| Keputusan | Ruang lingkup yang harus dinyatakan |
|---|---|
| Opsi lokasi | Hardening existing sebagai utama; alternatif lokasi baru hanya setelah gate kegagalan, tidak otomatis |
| Identitas kerja/owner | Akun yang sah dan dukungan platform; tanpa pengungkapan akun/SID di laporan; tanpa asumsi principal managed dapat dihapus |
| Allowlist final | Pemetaan principal nyata, hak per path, inheritance dan pengecualian; konsekuensi model satu identitas diterima |
| Recovery | Lokasi privat nonrepo dan izin tulis artefak descriptor luar workspace, operator, scope owner/DACL serta otorisasi rollback batch |
| Mutation | Daftar path dan batch C/D yang boleh diubah; larangan menyentuh parent/drive/Git config tetap berlaku kecuali ada izin baru yang spesifik |
| Verifikasi | Metadata/Git read-only, uji effective access dan dummy nonsecret yang boleh dibuat/diubah/dihapus pada fase tersendiri |
| Secret/environment | Pembuatan `.env`, pengisian key/password, redaction/logging/mail dan backup secret hanya melalui izin implementasi berikutnya |

Tidak meminta keputusan baru secara interaktif pada tahap penyusunan ini dan tidak menafsirkan laporan sebagai approval. Nama database/akun yang sudah disepakati sebagai desain bukan izin membuat objek tersebut.

## 9. Risiko tersisa dan hasil akhir

Risiko sebelum implementasi: peran managed belum dipetakan, effective access belum diuji, kemampuan recovery belum dibuktikan, ancestor masih berizin luas menurut bukti terdahulu, dan tracking/history belum terverifikasi. Risiko setelah hardening yang perlu diterima/ditangani: owner/administrator tetap dipercaya; proses satu identitas berbagi hak; source writer dapat memengaruhi runtime; backup, config cache, access log dan email reset dapat menjadi salinan secret jika kebijakan Stage 4B.6 belum diimplementasikan.

**Kriteria selesai tahap implementasi kelak:** owner/model identitas sesuai keputusan; tidak ada grant umum tak terencana; managed/tool tetap berfungsi; permission/runtime exceptions tepat; Git berfungsi tanpa bypass; pemeriksaan exposure diulang; recovery terbukti siap; dan laporan hasil mencatat batas verifikasi. Ini kriteria penerimaan, bukan hasil yang sudah tercapai.

Laporan sumber yang dibaca pada tahap ini: Stage 4B.3 bagian risiko, Stage 4B.4 bagian opsi penyelesaian, Stage 4B.5 bagian desain/workflow/prasyarat, dan Stage 4B.6 bagian risiko/prasyarat. Tidak mengulang pemeriksaan identitas/ACL/Git/source atau mengambil kesimpulan baru tentang state mesin dari dokumen tersebut.

**STOP — hanya `docs/final-ownership-permission-plan-stage-4b-7.md` dibuat. Tidak mengubah ownership, ACL, inheritance, Git, registry, environment Windows atau file lain; tidak membaca secret/membuat `.env` maupun menjalankan aplikasi, database, Composer, Artisan, npm atau test. Implementasi menunggu persetujuan terpisah.**
