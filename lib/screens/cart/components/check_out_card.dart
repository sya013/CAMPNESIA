import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../helper/global_state.dart';
import '../../../auth/auth_repository.dart';
import '../../orders/order_history_screen.dart';

class CheckoutCard extends StatelessWidget {
  const CheckoutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    return Container(
        decoration: const BoxDecoration(
            color: CampnesiaColors.surface,
            border: Border(top: BorderSide(color: CampnesiaColors.border))),
        child: SafeArea(
            top: false,
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .5),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1000),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text('Ringkasan pemesanan',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge),
                                  const SizedBox(height: 16),
                                  const RentalCostSummary(),
                                  const SizedBox(height: 8),
                                  FilledButton(
                                      onPressed: state.isSubmitting ||
                                              !state.hasOrderService
                                          ? null
                                          : () => _submit(context),
                                      child: Text(state.isSubmitting
                                          ? 'Mengirim pengajuan…'
                                          : 'Lanjutkan Pemesanan')),
                                  FilledButton(
                                      style: FilledButton.styleFrom(
                                          backgroundColor:
                                              CampnesiaColors.softGreen,
                                          foregroundColor:
                                              CampnesiaColors.primary),
                                      onPressed: () =>
                                          showModalBottomSheet<void>(
                                              context: context,
                                              isScrollControlled: true,
                                              showDragHandle: true,
                                              constraints: const BoxConstraints(
                                                  maxWidth: 720),
                                              builder: (_) =>
                                                  const CheckoutDetails()),
                                      child:
                                          const Text('Lihat rincian checkout')),
                                  const SizedBox(height: 8),
                                  const Text(
                                      'Pengajuan diperiksa Admin sebelum pembayaran DP. Stok katalog masih berupa data demonstrasi.',
                                      style: TextStyle(
                                          color: CampnesiaColors.muted)),
                                  if (!state.hasOrderService)
                                    const Text(
                                        'Layanan pemesanan belum terhubung.',
                                        style: TextStyle(
                                            color: CampnesiaColors.error)),
                                ])))))));
  }

  Future<void> _submit(BuildContext context) async {
    try {
      await context.read<GlobalState>().submitOrder();
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, OrderHistoryScreen.routeName);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pengajuan tersimpan. Menunggu pemeriksaan admin.')));
    } on AuthFailure catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on ArgumentError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message.toString())));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Pengajuan belum dapat dikirim. Keranjangmu tetap tersimpan; silakan coba lagi.')));
      }
    }
  }
}

/// Both summaries observe the same cart; no local dates, totals or fake orders.
class RentalCostSummary extends StatelessWidget {
  const RentalCostSummary({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _CostRow(label: 'Total biaya sewa', amount: state.cartTotal),
      _CostRow(label: 'Minimum DP (50%)', amount: state.minimumDp),
      _CostRow(
          label: 'Sisa jika membayar DP minimum',
          amount: state.remainingAfterMinimumDp),
    ]);
  }
}

class CheckoutDetails extends StatelessWidget {
  const CheckoutDetails({super.key});
  @override
  Widget build(BuildContext context) {
    final carts = context.watch<GlobalState>().carts;
    return SafeArea(
        child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Rincian checkout', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        for (final item in carts) ...[
          Text(item.product.title,
              style: Theme.of(context).textTheme.titleMedium),
          Text('Mulai: ${shortDate(item.startDate)}'),
          Text('Kembali: ${shortDate(item.endDate)}'),
          Text(
              '${item.numOfItem} unit × ${item.rentalDays} hari × ${rupiah(item.dailyRate)} / hari'),
          Text('Subtotal ${rupiah(item.subtotal)}'),
          if (item.isExpired(DateTime.now()))
            const Text('Tanggal mulai sudah lewat. Ubah periode di keranjang.',
                style: TextStyle(color: CampnesiaColors.error)),
          const Divider(height: 28),
        ],
        const RentalCostSummary(),
        const SizedBox(height: 16),
        const Text('Periksa periode dan biaya sebelum mengajukan sewa.'),
        const SizedBox(height: 8),
        const Text(
            'Admin memeriksa pesanan, lalu kamu membayar DP minimal 50%. Pesanan terkonfirmasi setelah bukti DP diverifikasi Admin.',
            style: TextStyle(color: CampnesiaColors.muted)),
        const SizedBox(height: 20),
        OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali ke keranjang')),
      ]),
    ));
  }
}

class _CostRow extends StatelessWidget {
  const _CostRow({required this.label, required this.amount});
  final String label;
  final int amount;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 4,
          children: [
            Text(label),
            Text(rupiah(amount),
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: CampnesiaColors.primary))
          ]));
}
