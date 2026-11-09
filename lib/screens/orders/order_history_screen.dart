import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../models/Order.dart';
import '../products/products_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen(
      {super.key, this.embedded = false, this.onOpenCatalog});
  static const routeName = '/order_history';
  final bool embedded;
  final VoidCallback? onOpenCatalog;
  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  String _filter = 'Semua';
  static bool active(Order order) => ![
        OrderStatus.completed,
        OrderStatus.cancelled,
        OrderStatus.rejected
      ].contains(order.status);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final mine = state.orders.where((o) => o.userId == state.userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final orders = mine
        .where((o) =>
            _filter == 'Semua' ||
            (_filter == 'Berlangsung'
                ? active(o)
                : o.status == OrderStatus.completed))
        .toList();
    void browse() {
      if (widget.onOpenCatalog != null) {
        widget.onOpenCatalog!();
      } else {
        Navigator.pushNamed(context, ProductsScreen.routeName);
      }
    }

    return ShopPage(
      embedded: widget.embedded,
      title: 'Pesanan saya',
      maxWidth: 1040,
      description:
          'Pantau jadwal, status pemeriksaan, dan rincian penyewaanmu.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final label in ['Semua', 'Berlangsung', 'Selesai'])
            ChoiceChip(
                label: Text(label),
                selected: _filter == label,
                onSelected: (_) => setState(() => _filter = label)),
          if (state.hasOrderService)
            TextButton.icon(
                onPressed: state.ordersLoading ? null : state.loadOrders,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang')),
        ]),
        const SizedBox(height: 24),
        if (state.ordersLoading)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator())),
        if (state.ordersError != null)
          ShopEmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Pesanan belum dapat dimuat',
              description: state.ordersError!,
              actionLabel: 'Coba lagi',
              onAction: state.loadOrders),
        if (orders.isEmpty && !state.ordersLoading && state.ordersError == null)
          ShopEmptyState(
              icon: Icons.receipt_long_outlined,
              title: mine.isEmpty
                  ? 'Belum ada pesanan'
                  : 'Tidak ada pesanan di bagian ini',
              description: mine.isEmpty
                  ? 'Mulai dari perlengkapan yang kamu butuhkan. Pesanan dan jadwal pengambilan akan tampil di sini.'
                  : 'Pilih bagian lain untuk melihat penyewaanmu.',
              actionLabel:
                  mine.isEmpty ? 'Jelajahi katalog' : 'Lihat semua pesanan',
              onAction: mine.isEmpty
                  ? browse
                  : () => setState(() => _filter = 'Semua'))
        else ...[
          for (final order in orders)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _OrderCard(
                    order: order, onOpen: () => _showDetails(context, order)))
        ]
      ]),
    );
  }

  void _showDetails(BuildContext context, Order order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: CampnesiaColors.surface,
      constraints: const BoxConstraints(maxWidth: 680),
      builder: (context) => SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Rincian pesanan',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Text('Nomor pesanan: ${order.id}'),
          const SizedBox(height: 12),
          Text(order.status,
              style: const TextStyle(
                  color: CampnesiaColors.primary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 24),
          for (final item in order.items)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(item.productName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(
                                '${item.quantity} unit × ${rupiah(item.dailyRate)} / hari',
                                style: const TextStyle(
                                    color: CampnesiaColors.muted,
                                    fontSize: 13)),
                          ])),
                      const SizedBox(width: 12),
                      Text(rupiah(item.subtotalFor(order.rentalDays))),
                    ])),
          for (final item
              in order.items.where((item) => item.startDate != null))
            Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                    '${item.productName}: ${shortDate(item.startDate!)} – ${shortDate(item.endDate!)} · ${item.rentalDays} hari')),
          const Divider(height: 28),
          Text('Ambil: ${shortDate(order.pickupAt)}'),
          const SizedBox(height: 8),
          Text('Kembali: ${shortDate(order.returnDate)}'),
          const SizedBox(height: 8),
          if (order.items.every((item) => item.startDate == null))
            Text('Durasi perhitungan: ${order.rentalDays} hari'),
          const Divider(height: 28),
          _DetailRow(label: 'Total sewa', value: rupiah(order.totalRent)),
          _DetailRow(label: 'Minimum DP (50%)', value: rupiah(order.minimumDp)),
          _DetailRow(
              label: 'Pembayaran DP terverifikasi',
              value: rupiah(order.dpAmount)),
          _DetailRow(
              label: 'Sisa pelunasan',
              value: rupiah(order.totalRent - order.dpAmount)),
          if (order.status == OrderStatus.pending)
            const Text('Tunggu persetujuan Admin sebelum membayar DP.',
                style: TextStyle(color: CampnesiaColors.muted)),
          if (order.fineAmount > 0) ...[
            _DetailRow(
                label: 'Denda tercatat', value: rupiah(order.fineAmount)),
            if (order.fineReason != null)
              Text(order.fineReason!,
                  style: const TextStyle(
                      color: CampnesiaColors.muted, height: 1.5)),
          ],
          const SizedBox(height: 20),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup rincian')),
        ]),
      )),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onOpen});
  final Order order;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final cancelled =
        [OrderStatus.cancelled, OrderStatus.rejected].contains(order.status);
    final color = cancelled ? CampnesiaColors.error : CampnesiaColors.primary;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: CampnesiaColors.surface,
          border: Border.all(color: CampnesiaColors.border),
          borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 12,
            children: [
              Text(
                  'Pesanan #${order.id.length > 8 ? order.id.substring(order.id.length - 8) : order.id}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(order.status,
                  style: TextStyle(
                      color: color, fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
        const Divider(height: 32),
        Text(
            order.items.isEmpty
                ? 'Penyewaan peralatan'
                : order.items.first.productName,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Text(
            'Ambil ${shortDate(order.pickupAt)} · Kembali ${shortDate(order.returnDate)}',
            style: const TextStyle(
                color: CampnesiaColors.muted, height: 1.6, fontSize: 13)),
        const SizedBox(height: 20),
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Total sewa',
                    style:
                        TextStyle(color: CampnesiaColors.muted, fontSize: 12)),
                const SizedBox(height: 4),
                Text(rupiah(order.totalRent),
                    style: const TextStyle(
                        color: CampnesiaColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
              ]),
              OutlinedButton(
                  onPressed: onOpen, child: const Text('Lihat rincian')),
            ]),
      ]),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          runSpacing: 6,
          children: [
            Text(label),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700))
          ]));
}
