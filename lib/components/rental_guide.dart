import 'package:flutter/material.dart';

import '../constants.dart';

const rentalSteps = [
  (
    'Pilih perlengkapan',
    'Buka detail alat, tentukan jumlah serta tanggal pengambilan dan pengembalian.'
  ),
  (
    'Bayar penuh atau DP 50%',
    'Stok diperiksa otomatis saat checkout. Transfer dan unggah bukti dalam 24 jam. Admin memverifikasi pembayaran.'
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
    backgroundColor: CampnesiaColors.surface,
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
                  style: const TextStyle(
                      color: CampnesiaColors.primary,
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 16),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(rentalSteps[i].$1,
                        style: const TextStyle(
                            fontFamily: CampnesiaTypography.heading,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(rentalSteps[i].$2,
                        style: const TextStyle(
                            color: CampnesiaColors.muted, height: 1.6)),
                  ])),
            ]),
          ),
        const Divider(height: 28),
        const Text('Sebelum berangkat',
            style: TextStyle(
                fontFamily: CampnesiaTypography.heading,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text(
            'Stok ditahan sementara setelah checkout dan tetap ditahan saat bukti diperiksa. '
            'Siapkan KTP, SIM, STNK, atau KIA asli saat pengambilan. '
            'Pembayaran diperiksa secara manual. Jangan melakukan transfer nyata ketika halaman menampilkan mode simulasi.',
            style: TextStyle(color: CampnesiaColors.muted, height: 1.7)),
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
