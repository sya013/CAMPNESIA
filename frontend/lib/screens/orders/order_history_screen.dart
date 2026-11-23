import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../components/data_state.dart';
import '../../components/order_status_badge.dart';
import '../../components/price_text.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../models/order.dart';
import '../products/products_screen.dart';
import 'order_detail_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen(
      {super.key, this.embedded = false, this.onOpenCatalog});
  static const routeName = '/order_history';
  final bool embedded;
  final VoidCallback? onOpenCatalog;
  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with WidgetsBindingObserver {
  String _filter = 'Semua';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<GlobalState>().loadOrders();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final mine = state.orders
        .where((order) => order.userId == state.userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final orders = mine
        .where((order) =>
            _filter == 'Semua' ||
            (_filter == 'Selesai'
                ? order.status == OrderStatus.completed
                : !order.isClosed && order.paymentStatus != 'expired'))
        .toList();
    void browse() => widget.onOpenCatalog != null
        ? widget.onOpenCatalog!()
        : Navigator.pushNamed(context, ProductsScreen.routeName);
    return Scaffold(
      appBar: AppBar(
          title: const Text('Pesanan saya'),
          automaticallyImplyLeading: !widget.embedded,
          actions: [
            IconButton(
                tooltip: 'Muat ulang',
                onPressed: state.ordersLoading ? null : state.loadOrders,
                icon: const Icon(Icons.refresh)),
          ]),
      body: RefreshIndicator(
          onRefresh: state.loadOrders,
          child: ListView(
            key: const Key('order-history-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: context.layout.pagePadding,
            children: [
              Wrap(
                  spacing: context.layout.space(2),
                  runSpacing: context.layout.space(2),
                  children: [
                    for (final label in ['Semua', 'Berlangsung', 'Selesai'])
                      ChoiceChip(
                          label: Text(label),
                          selected: _filter == label,
                          onSelected: (_) => setState(() => _filter = label)),
                  ]),
              SizedBox(height: context.layout.space(6)),
              if (state.ordersLoading)
                const AppLoadingState(label: 'Memuat pesanan…'),
              if (state.ordersError != null)
                AppErrorState(
                    message: state.ordersError!, onRetry: state.loadOrders),
              if (orders.isEmpty &&
                  !state.ordersLoading &&
                  state.ordersError == null)
                AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada pesanan',
                  description: mine.isEmpty
                      ? 'Pilih alat dan tanggal sewa untuk membuat pesanan pertamamu.'
                      : 'Belum ada pesanan pada bagian ${_filter.toLowerCase()}.',
                  actionLabel:
                      mine.isEmpty ? 'Pilih alat' : 'Lihat semua pesanan',
                  onAction: mine.isEmpty
                      ? browse
                      : () => setState(() => _filter = 'Semua'),
                ),
              for (final order in orders)
                Padding(
                  padding: EdgeInsets.only(bottom: context.layout.space(5)),
                  child: Material(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: context.layout.cardRadius,
                      child: InkWell(
                        borderRadius: context.layout.cardRadius,
                        onTap: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) =>
                                      OrderDetailScreen(order: order)));
                          if (context.mounted) {
                            await context.read<GlobalState>().loadOrders();
                          }
                        },
                        child: Padding(
                            padding: EdgeInsets.all(context.layout.space(5)),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  OrderStatusBadge(
                                      label: order.customerStatus,
                                      tone: orderTone(order)),
                                  SizedBox(height: context.layout.space(3)),
                                  Text(
                                      order.items.isEmpty
                                          ? 'Penyewaan peralatan'
                                          : order.items.first.productName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  if (order.items.length > 1)
                                    Text(
                                        '+${order.items.length - 1} alat lainnya',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  SizedBox(height: context.layout.space(2)),
                                  Text(
                                      dateRange(
                                          order.pickupAt, order.returnDate),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                  Text(order.displayNumber,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                  Divider(height: context.layout.space(7)),
                                  Wrap(
                                      spacing: context.layout.space(4),
                                      runSpacing: context.layout.space(2),
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        PriceText(rupiah(order.totalRent),
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium),
                                        const Text('Lihat rincian'),
                                      ]),
                                ])),
                      )),
                ),
            ],
          )),
    );
  }
}
