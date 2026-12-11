import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/data_state.dart';
import '../../components/order_status_badge.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../models/order.dart';
import '../products/products_screen.dart';
import 'order_detail_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({
    super.key,
    this.embedded = false,
    this.onOpenCatalog,
  });
  static const routeName = '/order_history';
  final bool embedded;
  final VoidCallback? onOpenCatalog;
  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with WidgetsBindingObserver {
  String _filter = 'Semua';
  GlobalState? _state;
  Set<String> _rentedIds = {};
  Timer? _refreshTimer;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<GlobalState>();
    if (identical(_state, state)) return;
    _state?.removeListener(_syncRentalFilter);
    _state = state;
    _rentedIds = {};
    state.addListener(_syncRentalFilter);
    _syncRentalFilter();
  }

  void _syncRentalFilter() {
    final state = _state;
    if (!mounted || state == null) return;
    final rentedIds = state.orders
        .where((order) =>
            order.userId == state.userId && order.status == OrderStatus.rented)
        .map((order) => order.id)
        .toSet();
    final newlyRented = rentedIds.difference(_rentedIds).isNotEmpty;
    _rentedIds = rentedIds;
    if (newlyRented && _filter != 'Berlangsung') {
      setState(() => _filter = 'Berlangsung');
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted ||
          !TickerMode.valuesOf(context).enabled ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final state = context.read<GlobalState>();
      if (!state.ordersLoading && state.hasOrderService) {
        state.loadOrders();
      }
    });
  }

  @override
  void dispose() {
    _state?.removeListener(_syncRentalFilter);
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.of(context)?.isCurrent == true) {
      context.read<GlobalState>().loadOrders();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: CampnesiaTypography.heading),
      ),
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final state = context.watch<GlobalState>();
    final mine =
        state.orders.where((order) => order.userId == state.userId).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final orders = mine
        .where(
          (order) =>
              _filter == 'Semua' ||
              (_filter == 'Selesai'
                  ? order.status == OrderStatus.completed
                  : !order.isClosed && order.paymentStatus != 'expired'),
        )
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
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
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
                    showCheckmark: false,
                    selectedColor: Theme.of(context).colorScheme.primary,
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    side: BorderSide(
                      color: _filter == label
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outline,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    labelStyle: TextStyle(
                      fontFamily: CampnesiaTypography.heading,
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: _filter == label
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: _filter == label
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                    selected: _filter == label,
                    onSelected: (_) => setState(() => _filter = label),
                  ),
              ],
            ),
            SizedBox(height: context.layout.space(6)),
            if (state.ordersLoading)
              const AppLoadingState(label: 'Memuat pesanan…'),
            if (state.ordersError != null)
              AppErrorState(
                message: state.ordersError!,
                onRetry: state.loadOrders,
              ),
            if (orders.isEmpty &&
                !state.ordersLoading &&
                state.ordersError == null)
              AppEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Belum ada pesanan',
                description: mine.isEmpty
                    ? 'Pilih alat dan tanggal sewa untuk membuat pesanan pertamamu.'
                    : 'Belum ada pesanan pada bagian ${_filter.toLowerCase()}.',
                actionLabel: mine.isEmpty
                    ? 'Pilih alat'
                    : 'Lihat semua pesanan',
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
                          builder: (_) => OrderDetailScreen(order: order),
                        ),
                      );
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
                            tone: orderTone(order),
                          ),
                          SizedBox(height: context.layout.space(3)),
                          Text(
                            order.items.isEmpty
                                ? 'Penyewaan peralatan'
                                : order.items.first.productName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (order.items.length > 1)
                            Text(
                              '+${order.items.length - 1} alat lainnya',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          SizedBox(height: context.layout.space(2)),
                          Text(
                            dateRange(order.pickupAt, order.returnDate),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            order.displayNumber,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          SizedBox(height: context.layout.space(7)),
                          Wrap(
                            spacing: context.layout.space(4),
                            runSpacing: context.layout.space(2),
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                rupiah(order.totalRent),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (order.isSettlement && order.canSubmitProof)
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        Theme.of(context).colorScheme.primary,
                                    minimumSize: const Size(48, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    textStyle: const TextStyle(
                                      fontFamily: CampnesiaTypography.heading,
                                      fontSize: 14,
                                      height: 1.3,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  onPressed: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            OrderDetailScreen(order: order),
                                      ),
                                    );
                                    if (context.mounted) {
                                      await context
                                          .read<GlobalState>()
                                          .loadOrders();
                                    }
                                  },
                                  child: Text(
                                    'Lunasi ${rupiah(order.remainingAmount)}',
                                  ),
                                )
                              else
                                const Text('Lihat rincian'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
