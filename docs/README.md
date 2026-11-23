# Indeks dokumentasi Campnesia

Diperbarui 23 November 2026. Indeks ini menggunakan dokumen yang tersedia dan menunjuk file implementasi/test untuk perubahan sesi terbaru. Tidak ada test, aplikasi, migrasi, instalasi, atau operasi Git dijalankan dalam pembaruan dokumentasi ini.

Dokumen berlabel audit atau laporan menyimpan bukti pada tanggal dan workspace yang disebut di dalamnya. Hasil test lulus, kondisi database, identitas proses, permission, serta status Git historis tidak otomatis berlaku untuk kandidat sekarang. Dokumen rencana bukan bukti pelaksanaan.

## Panduan aktif

| Dokumen | Penggunaan |
| --- | --- |
| [README proyek](../README.md) | Pintu masuk struktur baru, pembagian aplikasi, status implementasi, dan batas verifikasi. |
| [Indeks dokumentasi](README.md) | Memilih rujukan sesuai kategori dan konteks waktunya. |

Belum tersedia panduan menjalankan kandidat secara lengkap yang sudah diverifikasi. [Pengembangan lokal](local-development.md) memberi target folder dan URL; [instalasi](installation.md) memberi rencana persiapan. Keduanya ditempatkan sebagai rencana di bawah, bukan launcher siap pakai.

Status perubahan terbaru:

| Jenis bukti | Rujukan dan cara membacanya |
| --- | --- |
| Implementasi tersedia | [Repository sesi](../frontend/lib/auth/api/api_auth_repository.dart) dan [controller](../frontend/lib/auth/auth_controller.dart) memuat penanganan 401, generasi sesi, expiry/cleanup, serta retry restore. Pernyataan tahap awal bahwa mekanisme ini belum diaktifkan perlu dibaca sesuai tanggalnya. |
| Test tersedia | [Transport](../frontend/test/auth_api_service_test.dart), [generation guard](../frontend/test/session_generation_test.dart), [expiry lifecycle](../frontend/test/session_expiry_lifecycle_test.dart), [offline restore](../frontend/test/offline_session_restore_test.dart), dan [layout audit](../frontend/test/layout_audit_test.dart). File test menunjukkan cakupan yang ditulis, bukan hasil lulus. |
| Test dijalankan dan lulus pada sumber lama | [Integrasi 11 November](../frontend/docs/laravel-integration.md) dan [backend 13 November](../backend/docs/laporan-tahap-5-2026-11-13.md). Klaim kelulusan hanya berlaku dalam konteks laporan tersebut; laporan backend tetap menyatakan verifikasi UI belum lulus. |
| Belum diverifikasi di sini | Kelulusan seluruh perubahan sesi/layout terbaru serta kesiapan runtime demo integrasi. Diperlukan laporan hasil baru yang menyebut cakupan, waktu, environment, dan bukti eksekusi. |

## Rencana yang belum dilaksanakan

Kategori ini berisi rencana atau bagian pekerjaan yang belum memiliki bukti penyelesaian kandidat dalam rujukan berikut. Keputusan atau pemeriksaan parsial di dalamnya tidak berarti seluruh rencana sudah dilaksanakan.

| Dokumen | Ruang lingkup dan batas |
| --- | --- |
| [Pengembangan lokal](local-development.md) | Target folder kerja, URL Laravel, dan pemisahan launcher legacy. Masih berupa rencana. |
| [Persiapan instalasi](installation.md) | Prasyarat dan kebutuhan dependency/environment; daftar versi merupakan hasil identifikasi sumber pada saat dokumen dibuat. |
| [Rencana database 3D](integration-database-plan-stage-3d.md) | Perencanaan database integrasi, bukan bukti provisioning berhasil. |
| [Rencana provisioning 4A](provisioning-plan-stage-4a.md) | Usulan provisioning dan penanganan konfigurasi. |
| [Desain provisioning 4A.2](provisioning-final-design-stage-4a-2.md) | Desain privilege dan executor. Usulan pemisahan scope di dalamnya harus dibaca bersama keputusan scope pada [audit 4A.3](full-lifestyle-demo-audit-stage-4a-3.md). |
| [Desain environment dan secret handling 4B.2](environment-secret-design-stage-4b-2.md) | Rancangan penanganan konfigurasi; tidak menyediakan nilai secret dan bukan bukti penerapan. |
| [Desain permission folder 4B.5](local-folder-permission-design-stage-4b-5.md) | Rancangan permission, bukan catatan perubahan ACL yang sudah dijalankan. |
| [Desain environment dan logging 4B.6](environment-logging-design-stage-4b-6.md) | Rancangan environment/logging kandidat. |
| [Rencana ownership/permission 4B.7](final-ownership-permission-plan-stage-4b-7.md) | Implementasi ditahan menurut [audit kesiapan recovery 4B.8](identity-recovery-readiness-stage-4b-8.md); tidak dianggap sudah diterapkan. |

Pekerjaan dokumentasi berikutnya yang belum tersedia: runbook demo lokal terpadu, laporan implementasi Session Fix 1–4, serta matriks hasil pengujian terkini. Daftar ini merupakan kebutuhan dokumentasi, bukan prosedur eksekusi baru.

## Laporan dan arsip historis

| Kelompok | Dokumen dan konteks |
| --- | --- |
| Baseline dan rekonsiliasi | [Audit baseline](baseline-audit.md), [ledger tahap 1](reconciliation.md), [validasi tahap 1](validation-stage-1.json), dan [inventaris](inventory/). Mempertahankan provenance dan keadaan tahap awal; tidak diperbarui diam-diam menjadi inventaris perubahan terbaru. |
| Kontrak dan pengujian awal | [Kontrak API awal](api-integration.md) dan [status pengujian tahap 1](testing.md). Gap sesi dan pernyataan test salinan di dalamnya mendahului perubahan terbaru. Catatan risiko test database tetap perlu diperhatikan. |
| Environment 3A | [Audit persiapan environment](environment-preparation-stage-3a.md). Hasil pemeriksaan bertanggal, bukan jaminan runtime saat ini. |
| MySQL 3C dan preflight 3E | [Audit awal MySQL](mysql-database-audit-stage-3c-pre.md), [diagnosis runtime 3C.1](mysql-runtime-diagnosis-stage-3c-1.md), [metadata 3C.2](mysql-metadata-audit-stage-3c-2.md), [metadata 3C.3](mysql-metadata-audit-stage-3c-3.md), [preflight 3E](database-preflight-stage-3e.md). Bukan pembacaan ulang database sekarang. |
| Verifikasi desain dan scope 4A | [Verifikasi provisioning 4A.1](provisioning-verification-stage-4a-1.md), [audit demo 4A.3](full-lifestyle-demo-audit-stage-4a-3.md). Menjelaskan batas bukti dan pembagian fitur pelanggan/panel saat audit. |
| Audit environment 4B | [Launcher 4B.1](environment-launcher-audit-stage-4b-1.md), [keamanan environment lokal 4B.3](environment-local-env-security-audit-stage-4b-3.md), [ownership Git 4B.4](git-ownership-audit-stage-4b-4.md), [identity/recovery 4B.8](identity-recovery-readiness-stage-4b-8.md). Temuan bersifat kontekstual dan tidak menyatakan seluruh rencana telah dijalankan. |
| Dokumen sumber Flutter | [Direktori dokumen Flutter](../frontend/docs/) memuat laporan tahap 1–5, audit/refinement UI, PRD, serta dokumentasi integrasi lama. [README Flutter](../frontend/README.md) dan [panduan Laravel sumber](../frontend/docs/laravel-integration.md) masih memuat lokasi/task lama dan batas fitur yang perlu direkonsiliasi. |
| Dokumen sumber backend | [Panduan backend sumber](../backend/docs/CAMPNESIA.md), [laporan 13 November](../backend/docs/laporan-tahap-5-2026-11-13.md), dan [README template Laravel](../backend/README.md). Jangan menyalin prosedur instalasi/database sumber sebagai runbook kandidat tanpa peninjauan. |
| Backend legacy | [README Dart/SQLite](../legacy/dart-backend/README.md), [auth lokal lama](../frontend/docs/local-auth.md), dan [pesanan/profil lama](../frontend/docs/orders-profile-integration.md). Backend port 8081 dan kontraknya berbeda dari Laravel aktif. |

Laporan tahap 5B belum tersedia di workspace integrasi dan belum dipulihkan oleh langkah dokumentasi ini. Jika dipulihkan dari sumber/backup, tempatkan sebagai arsip historis dengan provenance dan tanggal aslinya, bukan sebagai bukti kelulusan source terkini. Jangan menautkan file arsip yang belum ada.

Tautan pada kedua pintu masuk dokumentasi memakai lokasi relatif di workspace baru. Dokumen sumber dan arsip yang ditautkan tetap dapat memuat path lama atau tautan artefak pengujian yang sudah tidak tersedia; hal itu tidak membuatnya menjadi panduan aktif.
