import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_repository.dart';
import '../../components/data_state.dart';
import '../../components/price_text.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../helper/stock_unavailable.dart';
import '../../models/cart.dart';
import '../init_screen.dart';
import '../orders/order_detail_screen.dart';
import 'components/payment_choice.dart';

class DirectCheckoutScreen extends StatefulWidget {
  const DirectCheckoutScreen({super.key, required this.item})
    : assert(item != null),
      _items = null,
      title = null;
  DirectCheckoutScreen.bundle({
    super.key,
    required List<Cart> items,
    required this.title,
  }) : item = null,
       _items = List<Cart>.unmodifiable(items) {
    if (items.isEmpty) {
      throw ArgumentError('Paket tidak memiliki perlengkapan.');
    }
  }
  final Cart? item;
  final List<Cart>? _items;
  final String? title;
  List<Cart> get selections => _items ?? [item!];

  @override
  State<DirectCheckoutScreen> createState() => _DirectCheckoutScreenState();
}

class _DirectCheckoutScreenState extends State<DirectCheckoutScreen> {
  late final int _userId;
  String _requestKey = GlobalState.newOrderRequestKey();
  bool _fullPayment = true;
  String? _error;
  bool _stockChanged = false;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    _userId = context.read<GlobalState>().userId;
  }

  Future<void> _submit() async {
    final state = context.read<GlobalState>();
    if (state.isSubmitting ||
        _stockChanged ||
        state.userId != _userId ||
        _userId == 0) {
      return;
    }
    setState(() {
      _error = null;
      _attempted = true;
    });
    try {
      final order = await state.submitDirectItems(
        widget.selections,
        _requestKey,
        fullPayment: _fullPayment,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: OrderDetailScreen.routeName),
          builder: (_) => OrderDetailScreen(order: order, newlyCreated: true),
        ),
        (route) => route.settings.name == InitScreen.routeName,
      );
    } on StockUnavailableFailure catch (failure) {
      if (mounted) {
        setState(() {
          _error =
              '${failure.message} Kembali ke detail produk untuk menyesuaikan jumlah atau tanggal.';
          _stockChanged = true;
        });
      }
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } on ArgumentError catch (failure) {
      if (mounted) setState(() => _error = failure.message.toString());
    } on StateError catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Pesanan belum dapat dikonfirmasi. Periksa Pesanan atau coba lagi.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final items = widget.selections;
    final item = items.first;
    final total = items.fold<int>(0, (sum, item) => sum + item.subtotal);
    final dp = (total + 1) ~/ 2;
    final sessionValid = _userId != 0 && state.userId == _userId;
    return PopScope(
      canPop: !state.isSubmitting,
      child: ShopPage(
        title: 'Konfirmasi pesanan',
        description: '',
        maxWidth: 640,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            color: Theme.of(context).colorScheme.surface,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .4,
              ),
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 16,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Dibayar sekarang',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            PriceText(
                              rupiah(_fullPayment ? total : dp),
                              key: const Key('checkout-due-now'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed:
                              state.hasOrderService &&
                                  sessionValid &&
                                  !state.isSubmitting &&
                                  !_stockChanged
                              ? _submit
                              : null,
                          child: Text(
                            state.isSubmitting
                                ? 'Membuat pesanan...'
                                : 'Buat Pesanan',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.title == null &&
                          item.product.images.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            item.product.images.first,
                            width: 64,
                            height: 64,
                            cacheWidth: 192,
                            webHtmlElementStrategy:
                                WebHtmlElementStrategy.fallback,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            errorBuilder: (_, error, stack) => const SizedBox(
                              width: 64,
                              height: 64,
                              child: Icon(Icons.inventory_2_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Text(
                          widget.title ?? item.product.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: context.layout.space(3)),
                  if (widget.title != null)
                    for (final selection in items)
                      Text(
                        '${selection.numOfItem} × ${selection.product.title}',
                      ),
                  Text('Durasi sewa: ${item.rentalDays} hari'),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, bounds) {
                      final stacked =
                          bounds.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(14) > 20;
                      final width = stacked
                          ? bounds.maxWidth
                          : (bounds.maxWidth - 16) / 2;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 14,
                        children: [
                          for (final date in [
                            ('Ambil', item.startDate),
                            ('Kembali', item.endDate),
                          ])
                            SizedBox(
                              width: width,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    date.$1,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    shortDate(date.$2),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Total sewa',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  PriceText(
                    rupiah(total),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text('Opsi pembayaran', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            PaymentChoice(
              full: _fullPayment,
              total: total,
              dp: dp,
              disabledReason: state.isSubmitting
                  ? 'Tunggu hingga pengajuan selesai.'
                  : 'Cara bayar tetap digunakan saat mencoba kembali.',
              onChanged: state.isSubmitting || !sessionValid || _attempted
                  ? null
                  : (full) {
                      if (_fullPayment == full) return;
                      setState(() {
                        _fullPayment = full;
                        _requestKey = GlobalState.newOrderRequestKey();
                        _error = null;
                      });
                    },
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (!sessionValid)
              const Text('Sesi berubah. Silakan masuk kembali.'),
            if (state.isSubmitting)
              const AppLoadingState(label: 'Membuat pesanan.'),
            TextButton(
              onPressed: state.isSubmitting
                  ? null
                  : () => Navigator.pop(context),
              child: const Text('Kembali ke detail produk'),
            ),
          ],
        ),
      ),
    );
  }
}
