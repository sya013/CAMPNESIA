# Campnesia integration workspace

Workspace integrasi untuk demo UAS lokal: aplikasi pelanggan Flutter, panel admin/staff Laravel, dan MySQL. Mulai dari [indeks dokumentasi](docs/README.md) untuk membedakan panduan aktif, rencana, dan laporan historis.

Status dokumentasi diperbarui pada 23 November 2026. Pembaruan ini tidak menjalankan aplikasi atau memverifikasi ulang runtime, database, maupun status Git.

## Struktur proyek

| Direktori | Peran |
| --- | --- |
| [frontend/](frontend/) | Flutter pelanggan: katalog dan rekomendasi perlengkapan, keranjang, checkout, pembayaran, pesanan, serta profil. Basis source Flutter F. |
| [backend/](backend/) | Laravel untuk API pelanggan dan panel admin/staff; target database MySQL. Basis source Laravel L. |
| [legacy/](legacy/) | Arsip backend Dart/SQLite di `dart-backend/`; bukan backend aktif integrasi. |
| [docs/](docs/) | Indeks, audit, rencana environment, provenance, inventaris, dan laporan rekonsiliasi. |

Pembagian fitur pelanggan dan panel dijelaskan dalam [audit scope demo tahap 4A.3](docs/full-lifestyle-demo-audit-stage-4a-3.md). Dokumen tersebut merupakan audit bertanggal, bukan bukti bahwa seluruh alur sudah berjalan sekarang.

## Status integrasi dan pembuktian

| Area | Status dan batas bukti |
| --- | --- |
| Implementasi sesi Flutter | Source sudah memuat Session Fix 1–4: penanganan 401, generation guard, koordinasi expiry/cleanup, lifecycle controller, dan retry restore. Lihat [repository API](frontend/lib/auth/api/api_auth_repository.dart) dan [controller autentikasi](frontend/lib/auth/auth_controller.dart). Keberadaan implementasi bukan hasil pengujian runtime. |
| Test terbaru | Test [transport](frontend/test/auth_api_service_test.dart), [generasi sesi](frontend/test/session_generation_test.dart), [lifecycle expiry](frontend/test/session_expiry_lifecycle_test.dart), [restore offline](frontend/test/offline_session_restore_test.dart), dan [audit layout](frontend/test/layout_audit_test.dart) tersedia. Belum ada laporan hasil terkini yang dirujuk di sini untuk menyatakan seluruh perubahan tersebut lulus. |
| Test yang pernah dijalankan dan lulus | [Laporan integrasi 11 November](frontend/docs/laravel-integration.md) mencatat hasil test Flutter/Laravel dan konkurensi pada sumber lama. [Laporan backend 13 November](backend/docs/laporan-tahap-5-2026-11-13.md) juga mencatat test lulus, tetapi verifikasi UI belum lulus. Hasil historis ini bukan bukti kelulusan workspace integrasi sekarang. |
| Runtime kandidat | Kesiapan demo end-to-end, environment, database, launcher, dan visual emulator belum dinyatakan terverifikasi ulang melalui pembaruan dokumentasi ini. [Audit launcher 4B.1](docs/environment-launcher-audit-stage-4b-1.md) dan [audit demo 4A.3](docs/full-lifestyle-demo-audit-stage-4a-3.md) menjelaskan batas pemeriksaan masing-masing. |

[Ledger tahap 1](docs/reconciliation.md), [validasi tahap 1](docs/validation-stage-1.json), dan inventaris dalam `docs/inventory/` tetap menjadi bukti asal source dan keadaan pada tahap tersebut. Pernyataan bahwa perbaikan sesi belum diaktifkan atau test belum berubah dalam dokumen tahap awal tidak menggambarkan seluruh perkembangan berikutnya.

## Sebelum menjalankan proyek

[Rencana pengembangan lokal](docs/local-development.md) menetapkan working directory `frontend/` dan `backend/`, prefix API Laravel `/api/v1/`, serta target port 8000. URL target browser adalah `http://127.0.0.1:8000/api/v1/`; Android Emulator memakai `http://10.0.2.2:8000/api/v1/` melalui `CAMPNESIA_API_BASE_URL`.

[Persiapan instalasi](docs/installation.md) masih merupakan rencana; belum tersedia runbook kandidat yang lengkap dan terverifikasi. Jangan memperlakukan daftar perintah pada dokumen sumber lama sebagai prosedur pemasangan workspace baru. Launcher salinan di `frontend/tool/` masih mengacu pada backend Dart port 8081, sedangkan dokumentasi sumber dapat merujuk folder dan task VS Code lama.

[Catatan pengujian](docs/testing.md) menjelaskan bahwa sebagian test backend dapat menulis database. Konfigurasi dan target database testing perlu diperiksa sebelum eksekusi; hasil audit statis tidak memberikan bukti keamanan atau kelulusan eksekusi baru.
