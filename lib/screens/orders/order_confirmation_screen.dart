import 'package:flutter/material.dart';
import '../../components/price_text.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../models/Order.dart';
import '../init_screen.dart';
import 'order_detail_screen.dart';
import 'order_history_screen.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});
  final Order order;
  static const routeName = '/order-confirmation';

  void _home(BuildContext context) => Navigator.pushNamedAndRemoveUntil(
      context, InitScreen.routeName, (_) => false);

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _home(context);
        },
        child: ShopPage(
          title: 'Pesanan berhasil dibuat',
          description: '',
          embedded: true,
          actions: [
            IconButton(
                tooltip: 'Kembali ke beranda',
                onPressed: () => _home(context),
                icon: const Icon(Icons.home_outlined))
          ],
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(order.displayNumber,
                style: Theme.of(context).textTheme.headlineSmall),
            SizedBox(height: context.layout.space(4)),
            for (final item in order.items) ...[
              Text('${item.productName} · ${item.quantity} unit',
                  style: Theme.of(context).textTheme.titleMedium),
              Text(dateRange(item.startDate ?? order.pickupAt,
                  item.endDate ?? order.returnDate)),
              SizedBox(height: context.layout.space(3)),
            ],
            PriceText('Total sewa ${rupiah(order.totalRent)}',
                style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: context.layout.space(4)),
            Text('Jumlah yang harus dibayar',
                style: Theme.of(context).textTheme.bodySmall),
            PriceText(rupiah(order.amountDueNow),
                key: const Key('confirmation-due-now'),
                style: Theme.of(context).textTheme.headlineSmall),
            if (order.paymentOption == 'deposit_50')
              PriceText(
                  'Sisanya ${rupiah(order.totalRent - order.amountDueNow)}',
                  style: Theme.of(context).textTheme.bodySmall),
            SizedBox(height: context.layout.space(3)),
            Text(order.paymentDueAt == null
                ? 'Batas kirim bukti belum tersedia.'
                : 'Batas kirim bukti: ${wibDateTime(order.paymentDueAt!)}'),
            SizedBox(height: context.layout.space(4)),
            Text(order.bank?['is_demo'] == true
                ? 'Rekening pesanan ini masih simulasi. Jangan transfer uang.'
                : 'Buka rincian pesanan untuk petunjuk transfer, lalu unggah bukti pembayaran.'),
            SizedBox(height: context.layout.space(5)),
            FilledButton(
                onPressed: order.canPay
                    ? () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => OrderDetailScreen(order: order)))
                    : null,
                child: const Text('Bayar sekarang')),
            if (!order.canPay)
              Text('Pembayaran belum tersedia untuk pesanan ini.',
                  style: Theme.of(context).textTheme.bodySmall),
            OutlinedButton(
                onPressed: () => Navigator.pushReplacementNamed(
                    context, OrderHistoryScreen.routeName),
                child: const Text('Lihat pesanan saya')),
          ]),
        ),
      );
}
