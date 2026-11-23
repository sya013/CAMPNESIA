# Ledger rekonsiliasi tahap 1

Flutter F menjadi basis frontend. Laravel L menjadi basis backend. G-F hanya sumber perbaikan selektif untuk tahap berikutnya. Timestamp bukan dasar pemilihan.

## Sumber
- F: C:/hehe/CAMPNESIA-main
- L: C:/laragon/www/campnesia
- G: C:/hehe/campnesia/CAMPNESIA
- Backup: C:/hehe/campnesia/workspace-backups/campnesia-workspace-backup-20261122-183833-WIB

Sumber dan backup tidak diubah. File yang dikecualikan kandidat tetap ada di sumber dan backup.

## Inventaris
inventory/local-changes.json mencatat 15 modified dan 6 entri untracked. Direktori aset diperinci menjadi file individual. Ukuran, SHA-256, indikator biner dan kecocokan backup disimpan. Hash direktori adalah digest inventaris, bukan Git tree.

Seluruh perubahan tersebut berstatus held_for_manual_reconciliation_not_activated. Tidak ada patch G-F diterapkan. Dua commit ahead dipertahankan pada histori.

inventory/source-refs.json mencatat refs dan URL remote sebagai informasi saja. Kandidat tidak mempunyai remote. Tidak ada koneksi remote, commit, fetch, checkout atau push.

## Keputusan manual berikutnya
1. Ambil mekanisme sesi 401/restore offline bersama transport, controller, entry point dan tests jika disetujui.
2. Tinjau forgot/delete account G-F dengan L serta persetujuan route/UI dan skema.
3. Pertahankan batch cart F dan recommended_for; jangan menimpa GlobalState/model.
4. Petakan cancellation_reason dan tentukan workflow status admin; tests bertentangan.
5. Tetapkan kapitalisasi model dan import secara konsisten.
6. Home/navigasi existing tidak diubah pada tahap 1.
7. Bahan aset G tidak otomatis menjadi katalog aktif.
8. Migration/seeder hanya disalin sebagai source; skema/data aktif belum diverifikasi.
9. backend/.env.example dibuat baru dengan placeholder, bukan dari .env asli.
10. Foto produk publik L disalin lokal dan tetap diabaikan Git sampai distribusinya disepakati.

Refs Git tidak menyimpan modified/untracked. Backup existing dan ledger mempertahankan bukti perubahan working tree.
