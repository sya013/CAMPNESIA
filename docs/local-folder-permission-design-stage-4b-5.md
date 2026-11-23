# Campnesia UAS — Stage 4B.5: Local Folder Permission Design

Tanggal: 23 November 2026, Asia/Jakarta. Workspace: `C:\hehe\campnesia\integration-workspace`.

## 1. Putusan dan batas pekerjaan

**Rekomendasi: buat batas DACL terbatas pada workspace yang disepakati, selaraskan owner dengan identitas kerja yang sah, lalu lindungi `.env` secara khusus sebelum diisi secret.** Ini rancangan, bukan konfigurasi yang sudah diterapkan. Tidak menyarankan perubahan permission seluruh drive atau otomatis mengambil alih owner managed.

Dasar: laporan Stage 4B.3–4B.4 dan pembacaan ulang ACL parent/workspace pada sesi ini. Keputusan `.env` lokal tetap berlaku; tidak memakai DPAPI atau Credential Manager. Tidak ada isi `.env`, credential, log, payment proof atau data database dibaca. Hanya laporan ini dibuat; tidak ada owner, ACL, inheritance, permission, Git config atau source diubah.

Nama akun pribadi dan SID diperiksa hanya untuk pembandingan internal dan tidak dicantumkan. Label **akun kerja** di bawah berarti identitas Windows yang nantinya disepakati, bukan nama akun baru atau izin membuatnya.

## 2. Hasil pemeriksaan statis

| Path | Owner vs proses terminal saat ini | Inheritance | ACE | Temuan |
|---|---|---|---|---|
| `C:\` | Berbeda | Aktif; ACE yang terlihat explicit | 6 | Authenticated Users memiliki CreateDirectories pada root serta ACE inherit-only dengan generic write; Users RX; SYSTEM/Administrators F |
| `C:\hehe` | Sama | Aktif | 5, inherited | Authenticated Users Modify pada direktori dan ACE untuk child; Users RX; SYSTEM/Administrators F |
| `C:\hehe\campnesia` | Sama | Aktif | 8 | Lima ACE inherited dengan pola di atas; tiga tambahan explicit Allow Modify untuk principal yang identitasnya disamarkan |
| Workspace root | Berbeda | Aktif | 8, inherited | Owner sama dengan `.git`/backend; hak luas parent diteruskan |
| `.git` | Berbeda | Aktif | 8, inherited | Pola ACL sama dengan workspace |
| `backend` | Berbeda | Aktif | 8, inherited | Pola ACL sama dengan workspace |

F = FullControl, M = Modify, RX = ReadAndExecute. Seluruh ACE pada path yang diperiksa adalah Allow; tidak terlihat Deny pada ACL tersebut. Tidak ada path di tabel ditandai reparse point menurut metadata yang dibaca.

Pada workspace/`.git`/backend, Authenticated Users mendapat M/Synchronize untuk direktori dan ACE inherit-only untuk container/object anak, termasuk generic write. Users mendapat RX/Synchronize yang diwariskan. SYSTEM serta Administrators mendapat F. Tiga principal lain mendapat M yang diwarisi dari aturan explicit pada parent campnesia; jenis/perannya belum dipastikan dan tidak boleh dihapus hanya berdasarkan dugaan.

Bukti ini menunjukkan sumber pewarisan izin luas. Tidak membuktikan siapa yang menetapkan aturan, mengapa owner workspace berbeda dari parent, atau apakah principal tambahan diperlukan oleh platform Codex. Owner berbeda tetap konsisten dengan blocker Git Stage 4B.4; tidak menjalankan Git lagi atau memakai safe.directory pada tahap ini.

`backend/.env` dan `backend/.env.testing` masih tidak ada menurut metadata. Tidak membuat atau membukanya. ACL file yang belum ada dan effective access pengguna lain belum dapat diuji. Tidak menelusuri ACL seluruh child/source/runtime directory atau membaca isi `.git`.

## 3. Risiko `.env` dengan permission sekarang

File baru yang memakai security descriptor default dapat mewarisi ACL parent. Karena backend saat ini mewariskan akses baca/tulis luas, pembuatan `.env` biasa berpotensi menghasilkan file yang dapat dibaca atau diubah oleh pihak selain pemilik demo. Hasil ACL file aktual bergantung cara penciptaan dan harus diperiksa sesudah tahap pembuatan yang berizin; tidak diklaim sudah bocor.

Pihak yang dapat menulis `.env` dapat mengganti konfigurasi target DB/driver/debug/URL. Pihak yang dapat menulis source atau `.git` juga dapat mengubah kode/konfigurasi yang nantinya berjalan dengan hak pembaca `.env`. Karena itu melindungi file secret saja tidak cukup bila source/backend masih writable oleh pihak yang tidak dipercaya.

Ignore Git, APP_DEBUG=false dan owner yang benar tidak menggantikan DACL. Sebaliknya memperketat DACL tanpa menyelaraskan identitas owner/proses tidak otomatis menyelesaikan dubious ownership. File `.env` juga bukan perlindungan dari administrator, SYSTEM, malware beridentitas sama atau proses yang memiliki privilege backup/restore.

Rancangan harus meninjau namespace parent: hak menghapus/rename ancestor atau FILE_DELETE_CHILD pada parent dapat relevan terhadap integritas path. Tidak menyimpulkan hak FILE_DELETE_CHILD dimiliki setiap grup hanya karena ada label Modify. Memutus inheritance child tidak mengamankan seluruh ancestor; jangan menganggap batas ACL workspace menyelesaikan semua risiko parent yang masih luas.

## 4. Rancangan permission minimum

### Identitas dan owner

- Tetapkan satu akun kerja Windows yang sah untuk owner workspace/`.git` dan pekerjaan Git, sesuai model eksekusi platform. Jangan mengganti owner saat audit atau mengasumsikan owner managed boleh diambil alih.
- Akun kerja membutuhkan M untuk pengembangan rutin. Tidak perlu grant F tambahan untuk sekadar edit/build/Git. Namun owner mempunyai kemampuan pengelolaan DACL tertentu; M bukan isolasi dari owner sendiri.
- SYSTEM dan Administrators tetap F sebagai jalur administrasi/recovery yang disepakati, bukan identitas untuk menjalankan Laravel sehari-hari. Ini pengecualian pengelolaan, bukan minimum runtime.
- Akun runtime Laravel, bila benar-benar berbeda dari akun kerja, hanya mendapat Read pada `.env`, RX pada kode yang dibutuhkan dan M pada runtime write directories. Identitas MySQL `campnesia_app` bukan principal Windows dan tidak diberi NTFS ACL.
- Principal managed/Codex tambahan hanya diizinkan berdasarkan kebutuhan yang terverifikasi; jangan mempertahankan seluruh principal lama atau menghapus semuanya otomatis. Nama/SID final disimpan privat dalam rencana implementasi, bukan laporan publik.

### Matriks akses yang diusulkan

Semua baris **RANCANGAN**, belum diterapkan. Kolom runtime berbeda identitas hanya berlaku bila pemisahan itu dipilih/disediakan platform. SYSTEM dan Administrators mempunyai F pada semua objek dalam matriks untuk administrasi/recovery.

| Objek | Akun kerja | Runtime Laravel berbeda identitas | Grup umum |
|---|---|---|---|
| Workspace, frontend, docs | M pada area kerja | Tidak perlu akses menyeluruh; traverse minimum menuju backend sesuai kebutuhan | Tidak diberi Allow umum pada subtree privat |
| `.git` dan metadata Git | M | Tidak diberi akses | Tidak diberi akses |
| Backend source/config/vendor/public | M | RX yang diperlukan, tanpa hak edit source | Tidak diberi Allow umum |
| `backend/.env` | Read/Write dan metadata yang diperlukan untuk edit; replace/delete hanya bila workflow editor disetujui | Read, tanpa write/delete/change-permission | Tidak diberi akses |
| `backend/.env.testing` kelak | Akses privat akun kerja/test yang disetujui | Runtime demo tidak diberi akses bila identitasnya terpisah | Tidak diberi akses |
| `backend/storage` | M | M hanya bagian yang dibutuhkan Laravel: sesi/cache/log/private uploads serta direktori lain yang terverifikasi | Tidak diberi akses |
| `backend/bootstrap/cache` | M saat maintenance berizin | M hanya bila framework memang memerlukan write; keputusan ini jangan otomatis mengizinkan config cache secret | Tidak diberi akses |
| Tujuan backup source | Mengikuti akun/operator backup yang disetujui | Tidak diperlukan | Tidak dibuka umum |
| Backup rahasia terpisah | Read oleh pemulih yang disetujui; write oleh operator backup terpilih | Tidak diperlukan | Tidak diberi akses |

Read/Write `.env` tidak memerlukan execute. Matriks file bukan klaim perlindungan dari penghapusan oleh akun kerja yang memiliki M pada parent; akun kerja tetap pihak tepercaya. Bila editor menyimpan lewat temp-file + rename/replace, hak tambahan dan ACL file pengganti harus dirancang. Jangan memberi FullControl seluruh backend untuk mengatasi error penyimpanan editor.

### Boundary inheritance

1. Setelah persetujuan, workspace dapat memakai **protected DACL** agar aturan luas dari parent tidak terus masuk. Susun allowlist explicit akun kerja, SYSTEM, Administrators dan principal managed yang terbukti perlu.
2. Jangan hanya mengubah inherited ACE menjadi explicit lalu menyebut hasilnya aman: itu akan mempertahankan akses luas yang hendak dihilangkan. Jangan membuat DACL kosong/null atau menghilangkan jalur recovery; keduanya mempunyai konsekuensi berbeda dan berisiko.
3. `.git` dan source dapat mewarisi baseline workspace yang sudah aman. Backend memerlukan pemisahan bila runtime berbeda identitas: izin RX runtime jangan membuat `.git` ikut terbuka. Area write runtime mendapat tambahan terbatas.
4. `.env` mendapat DACL file yang ditinjau khusus. Jika parent memberi RX runtime untuk subtree backend, putus pewarisan file tersebut dan beri runtime Read saja; jangan mewariskan hak execute/write atau grant managed yang tidak perlu. Lindungi sejak penciptaan atau sebelum secret dimasukkan, bukan sesudah sempat berisi secret dengan ACL luas.
5. Hindari blanket Deny untuk Users/Authenticated Users/Everyone: akun kerja maupun runtime dapat anggota grup itu. Gunakan allowlist dan penanganan inheritance yang terencana, bukan Deny yang dapat mengunci operator sendiri.
6. Existing child dapat memiliki explicit ACE/protected DACL berbeda. Audit dan verifikasi per kelompok sebelum propagasi; jangan memakai reset/replacement rekursif membabi buta yang merusak pengecualian private storage/runtime.

Tidak mengusulkan perubahan ACL `C:\` atau seluruh `C:\hehe` sebagai langkah default. Jika integrity parent campnesia tidak dapat dijamin tanpa mengganggu proyek lain, pertimbangkan workspace di lokasi privat yang benar-benar dikendalikan akun kerja. Transfer memerlukan izin, inventaris perubahan lokal, review owner/ACL tujuan dan pemeriksaan integritas; rename/move saja tidak menjamin security descriptor baru.

## 5. Dampak terhadap workflow

| Komponen | Dampak rancangan dan batasnya |
|---|---|
| Codex | Hak baca/edit source harus tetap tersedia pada identitas/principal yang didukung platform. Pembatasan yang menghapus principal managed dapat memutus akses tool. Tidak mencoba membuat akun/impersonation atau mengubah sandbox |
| Perlindungan secret dari Codex | Jika Codex dan operator memakai identitas Windows sama dengan hak baca `.env`, NTFS ACL tidak bisa membedakan niat kedua proses. Larangan membaca `.env` tetap aturan workflow; isolasi kuat memerlukan pemisahan identitas/proses yang didukung, bukan klaim ACL semu |
| Git | Git membutuhkan baca metadata; operasi tulis mendatang membutuhkan M pada `.git` termasuk lock/temp/rename. Keselarasan owner perlu diselesaikan terpisah sesuai platform. Tidak mengubah trust/config, menjalankan Git atau menjamin error ownership sudah hilang |
| Laravel | Runtime membaca `.env` dan kode serta menulis storage yang relevan. Tidak memerlukan F atau akses `.git`. Bila memakai akun kerja yang sama, runtime mempunyai hak akun kerja; matriks terpisah tidak menjadi isolasi nyata |
| Private payment proof/sesi/log | Tetap di area privat dengan M hanya untuk identitas sah; jangan memperluas akses file karena public asset perlu disajikan. Pemeriksaan isi bukti/log tidak diperlukan untuk rancangan ACL |
| Editor dan build | Save/rebuild dapat membuat file baru atau mengganti file lama. ACL hasilnya perlu diverifikasi pada tahap berizin; hindari temp/backup plaintext `.env` di repo/public. Jalankan toolchain sebagai akun kerja, bukan administrator sebagai workaround |
| Backup | Backup source mengecualikan `.env`, backup editor, log sensitif dan cache konfigurasi. Backup secret, bila dipilih, terpisah, terenkripsi dan terbatas aksesnya; bukan ZIP proyek terbuka atau Git. Tidak mengadopsi kembali DPAPI/Credential Manager |
| Restore | Verifikasi owner/ACL dan izin pemulih pada tujuan sebelum secret digunakan. Backup tool dapat mempertahankan ACL lama atau memakai inheritance tujuan; jangan menganggap salah satunya otomatis aman. Identitas backup khusus cukup Read sumber dan write tujuan; penggunaan privilege backup/restore perlu kebijakan eksplisit |

Menyimpan DB_PASSWORD hanya di `.env` juga memerlukan kebijakan tidak membuat salinan secret melalui config cache, log atau export. Permission file tidak meredaksi exception dan tidak menjamin artefak aplikasi bebas secret. Keputusan itu tetap bagian tindak lanjut Stage 4B.3.

## 6. Keterbatasan effective access

TERVERIFIKASI: owner dibanding identitas proses, daftar ACE/inheritance pada enam direktori, metadata keberadaan environment, serta kesesuaian temuan dengan laporan terdahulu yang dibaca.

BELUM TERVERIFIKASI:

- Effective access menggunakan seluruh token grup, restricted token, integrity level, UAC, policy, privilege backup/restore dan pembatasan sandbox. Tidak melakukan AccessCheck/impersonation/write probe.
- Identitas runtime PHP/Codex pada saat aplikasi kelak berjalan, fungsi tiga principal tambahan, dan model owner yang diharuskan platform.
- ACL file/child secara menyeluruh, termasuk `.env` yang belum ada, storage/cache/bukti aktual, link/reparse di bawah subtree dan potensi override explicit.
- Integritas ancestor/namespace di bawah seluruh kombinasi hak penghapusan/rename; tidak mencoba operasi tersebut.
- Keberhasilan Git, konfigurasi efektif Laravel, akses runtime, build, backup dan restore; tidak menjalankan aplikasi atau toolchain untuk mengujinya.

Pola DACL yang terlihat cukup untuk mengidentifikasi risiko dan menyusun desain, tetapi tidak cukup menyatakan pengguna tertentu sudah pasti dapat/tidak dapat membaca secret. Administrator/SYSTEM, owner dan privilege pemulihan adalah batas kepercayaan tersendiri, bukan pihak yang bisa dianggap dibatasi sepenuhnya oleh matriks runtime.

## 7. Prasyarat implementasi dan verifikasi mendatang

1. **Keputusan identitas:** tetapkan owner/akun kerja yang didukung platform; pastikan apakah runtime berbagi identitas atau dipisah. Identifikasi kebutuhan principal managed secara privat, tanpa menaruh akun/SID dalam laporan.
2. **Persetujuan scope:** pilih hardening workspace existing atau transfer ke lokasi privat. Tentukan batas parent yang boleh disentuh; jangan menyentuh drive/proyek tetangga tanpa izin spesifik.
3. **Rencana ACL konkret dan recovery:** review ACE allowlist, inheritance, protected exceptions dan hak runtime/backup per path. Siapkan snapshot security descriptor/owner serta prosedur pemulihan pada lokasi privat yang disetujui; snapshot dapat berisi identitas sehingga bukan lampiran laporan publik. Pastikan jalur administrator/recovery berfungsi sebelum perubahan.
4. **Pelaksanaan hanya setelah izin:** implementasi terkontrol per kelompok, bukan rekursif buta. Tahap ini tidak memuat script/perintah mutasi siap dijalankan dan tidak memberikan izin melakukan perubahan.
5. **Verifikasi metadata terlebih dahulu:** bandingkan owner/ACL sebelum-sesudah dan periksa tidak ada grant umum tertinggal atau akses managed terputus. Uji effective access dengan file sintetis nonsecret hanya dalam tahap pengujian terpisah yang disetujui; jangan memakai `.env` aktual sebagai probe.
6. **Validasi workflow terpisah:** ulangi audit Git read-only setelah alignment yang sah, lalu audit tracking/ignore yang tertunda. Verifikasi editor/runtime/backup di bawah izin masing-masing; jangan memakai safe.directory sebagai pengganti pembuktian keamanan file.
7. **Gerbang secret:** baru setelah permission dan tracking lulus serta izin pembuatan diberikan, siapkan `.env` lokal tanpa overwrite, pastikan ACL final sebelum memasukkan secret. Pembuatan key/password/schema/akun database, migration atau launcher tetap memerlukan persetujuan terpisah.

## 8. Referensi dan penutupan

Dasar lokal: `docs/environment-local-env-security-audit-stage-4b-3.md` (bagian filesystem/ACL) dan `docs/git-ownership-audit-stage-4b-4.md` (dibaca). Bukti terkini berasal dari Get-Acl/Get-Item pada path di bagian 2 dan Test-Path untuk environment; tidak membaca file konfigurasi sensitif.

Referensi primer Microsoft yang diperiksa:

- [ACE Inheritance](https://learn.microsoft.com/en-us/windows/win32/secauthz/ace-inheritance): flags pewarisan dan protected DACL.
- [File Security and Access Rights](https://learn.microsoft.com/en-us/windows/win32/fileio/file-security-and-access-rights): security descriptor default, akses berdasarkan token/objek, dan batas rename/move.
- [File Access Rights Constants](https://learn.microsoft.com/en-us/windows/win32/fileio/file-access-rights-constants): hak file/direktori termasuk delete-child dan write.

**STOP — hanya laporan Stage 4B.5 dibuat. Tidak ada permission, owner, inheritance, Git config atau file lain diubah; tidak membuat/membaca `.env`, secret, menjalankan Git, aplikasi, database, Composer, Artisan, npm, migration, seeder atau test. Rancangan menunggu persetujuan implementasi eksplisit.**
