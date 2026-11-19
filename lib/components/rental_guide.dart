import 'package:flutter/material.dart';

const rentalSteps = [
  (
    'Pilih perlengkapan',
    'Buka detail alat, tentukan jumlah serta tanggal pengambilan dan pengembalian.'
  ),
  (
    'Bayar penuh atau DP 50%',
    'Stok diperiksa otomatis saat mengajukan sewa. Transfer dan unggah bukti dalam 24 jam. Admin memverifikasi pembayaran.'
  ),
  (
    'Lunasi dari aplikasi',
    'Jika memilih DP, bayar sisa tagihan dan unggah bukti dari rincian pesanan sebelum mengambil alat.'
  ),
  (
    'Ambil alat di toko',
    'Setelah lunas, tunjukkan nomor pesanan dan identitas asli saat mengambil alat.'
  ),
  (
    'Kembalikan sesuai jadwal',
    'Petugas memeriksa kondisi alat dan menyelesaikan pesanan.'
  ),
];

void showRentalGuide(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    constraints: const BoxConstraints(maxWidth: 680),
    builder: (context) => SafeArea(
        child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          24, 8, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Panduan penyewaan',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 24),
        for (var i = 0; i < rentalSteps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('0${i + 1}',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(color: Theme.of(context).colorScheme.primary)),
              const SizedBox(width: 16),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(rentalSteps[i].$1,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Text(rentalSteps[i].$2,
                        style: Theme.of(context).textTheme.bodySmall),
                  ])),
            ]),
          ),
        const Divider(height: 28),
        Text('Sebelum berangkat',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Text(
            'Stok ditahan sementara setelah pengajuan sewa dan tetap ditahan saat bukti diperiksa. '
            'Siapkan KTP, SIM, STNK, atau KIA asli saat pengambilan. '
            'Pembayaran diperiksa secara manual. Jangan melakukan transfer nyata ketika halaman menampilkan mode simulasi.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 24),
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Mengerti'))),
      ]),
    )),
  );
}
