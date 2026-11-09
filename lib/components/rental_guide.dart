import 'package:flutter/material.dart';

import '../constants.dart';

const rentalSteps = [
  (
    'Pilih perlengkapan',
    'Buka detail alat, tentukan jumlah serta tanggal pengambilan dan pengembalian.'
  ),
  (
    'Ajukan & bayar uang muka',
    'Admin memeriksa ketersediaan. Setelah disetujui, bayar uang muka minimal 50% dan kirim bukti pembayaran.'
  ),
  (
    'Ambil & mulai perjalanan',
    'Ambil alat di toko, tunjukkan identitas asli, dan lunasi sisa pembayaran. Kembalikan sesuai jadwal.'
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
        const Text('Panduan penyewaan',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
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
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(rentalSteps[i].$2,
                        style: const TextStyle(
                            color: CampnesiaColors.muted, height: 1.6)),
                  ])),
            ]),
          ),
        const Divider(height: 28),
        const Text('Sebelum berangkat',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text(
            'Ketersediaan akhir dikonfirmasi admin untuk tanggal yang kamu pilih. '
            'Siapkan KTP, SIM, STNK, atau KIA asli saat pengambilan. '
            'Pembayaran diperiksa secara manual. Uang muka tidak dikembalikan jika penyewa membatalkan pesanan.',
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
