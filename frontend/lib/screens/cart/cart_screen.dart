import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_repository.dart';
import '../../components/data_state.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../helper/stock_unavailable.dart';
import '../../models/cart.dart';
import '../details/components/rental_quantity_selector.dart';
import '../init_screen.dart';
import '../orders/order_detail_screen.dart';
import '../products/products_screen.dart';
import 'components/cart_card.dart';
import 'components/check_out_card.dart';
import 'components/payment_choice.dart';

class CartScreen extends StatefulWidget {
  static String routeName = '/cart';
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final GlobalState _state;
  final Map<String, int> _available = {};
  String _fingerprint = '';
  String? _availabilityError, _checkoutError;
  bool _checking = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _state = context.read<GlobalState>();
    _state.addListener(_cartChanged);
    _cartChanged();
  }

  @override
  void dispose() {
    _generation++;
    _state.removeListener(_cartChanged);
    super.dispose();
  }

  void _cartChanged() {
    final fingerprint = _state.carts
        .map((c) => '${c.id}:${c.numOfItem}')
        .join('|');
    if (fingerprint == _fingerprint) return;
    _fingerprint = fingerprint;
    _generation++;
    _checking = _state.carts.isNotEmpty;
    _availabilityError = null;
    _checkoutError = null;
    _available.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshAvailability();
    });
  }

  Future<void> _refreshAvailability() async {
    final generation = ++_generation;
    final carts = List<Cart>.of(_state.carts);
    setState(() {
      _checking = carts.isNotEmpty;
      _availabilityError = null;
      _available.clear();
    });
    final results = <String, int>{};
    String? error;
    await Future.wait(
      carts.map((cart) async {
        if (cart.isExpired(DateTime.now())) {
          error = 'Perbarui tanggal ambil yang sudah lewat.';
          return;
        }
        try {
          final result = await _state.availability(
            cart.product.id,
            cart.startDate,
            cart.endDate,
          );
          results[cart.id] = result.minimum;
        } on AuthFailure catch (failure) {
          error = failure.message;
        } catch (_) {
          error = 'Ketersediaan belum dapat diperiksa.';
        }
      }),
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _available.addAll(results);
      _availabilityError = error;
      _checking = false;
    });
  }

  Future<void> _reduce(Cart cart, int maximum) async {
    var quantity = cart.numOfItem.clamp(1, maximum);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Jumlah ${cart.product.title}'),
          content: SingleChildScrollView(
            child: RentalQuantitySelector(
              quantity: quantity,
              maxQuantity: maximum,
              onChanged: (value) => setDialogState(() => quantity = value),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (mounted && saved == true) _state.updateCartQuantity(cart.id, quantity);
  }

  Future<void> _stockConflict(StockUnavailableFailure failure) async {
    final matches = _state.carts.where(
      (c) =>
          c.product.id == failure.productId &&
          c.startDate == failure.start &&
          c.endDate == failure.end,
    );
    final cart = matches.firstOrNull;
    if (cart == null) return;
    setState(() => _available[cart.id] = failure.available);
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Stok tidak cukup'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(failure.message),
              Text(
                'Tanggal pertama yang bermasalah: ${shortDate(failure.firstUnavailable)}.',
              ),
              if (failure.available == 0)
                const Text(
                  'Jumlah tidak bisa dikurangi karena stok kosong. Ubah tanggal.',
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: failure.available > 0
                ? () => Navigator.pop(dialogContext, 'quantity')
                : null,
            child: const Text('Kurangi jumlah'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'dates'),
            child: const Text('Ubah tanggal'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'quantity') await _reduce(cart, failure.available);
    if (action == 'dates' && mounted) {
      await CartCard(cart: cart).editDates(context);
    }
  }

  Future<void> _checkout() async {
    if (_state.isSubmitting) return;
    setState(() => _checkoutError = null);
    try {
      final order = await _state.submitOrder();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: OrderDetailScreen.routeName),
          builder: (_) => OrderDetailScreen(order: order, newlyCreated: true),
        ),
        (route) => route.settings.name == InitScreen.routeName,
      );
    } on StockUnavailableFailure catch (failure) {
      if (mounted) await _stockConflict(failure);
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _checkoutError = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _checkoutError = 'Pesanan belum dapat dibuat. Coba lagi; isi keranjang tetap tersimpan.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final carts = state.carts;
    final unavailable = carts.any(
      (cart) => (_available[cart.id] ?? 0) < cart.numOfItem,
    );
    final reason = !state.hasOrderService
        ? 'Layanan pesanan belum terhubung.'
        : _checking
        ? 'Tunggu pemeriksaan ketersediaan.'
        : _availabilityError != null
        ? 'Coba lagi pemeriksaan ketersediaan.'
        : unavailable
        ? 'Kurangi jumlah atau ubah periode alat yang tidak tersedia.'
        : null;
    return ShopPage(
      title: 'Keranjang sewa',
      description: '',
      maxWidth: 1040,
      bottomNavigationBar: carts.isEmpty
          ? null
          : CheckoutCard(
              onSubmit: _checkout,
              canSubmit: reason == null,
              disabledReason: reason,
            ),
      child: carts.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppEmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Keranjangmu masih kosong',
                  description:
                      'Pilih alat, lalu tentukan tanggal ambil dan kembali.',
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, ProductsScreen.routeName),
                  child: const Text('Pilih alat'),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_checking)
                  const AppLoadingState(label: 'Memeriksa ketersediaan…'),
                if (_availabilityError != null)
                  AppErrorState(
                    message: _availabilityError!,
                    onRetry: _refreshAvailability,
                  ),
                if (_checkoutError != null)
                  AppErrorState(message: _checkoutError!, onRetry: _checkout),
                AbsorbPointer(
                  absorbing: state.isSubmitting,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final cart in carts)
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: context.layout.space(4),
                          ),
                          child: CartCard(
                            cart: cart,
                            enabled: !state.isSubmitting,
                            availableQuantity: _available[cart.id],
                            checking: _checking,
                          ),
                        ),
                      Text(
                      'Opsi pembayaran',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      SizedBox(height: context.layout.space(3)),
                      PaymentChoice(
                        full: state.fullPayment,
                        total: state.cartTotal,
                        dp: state.minimumDp,
                        onChanged: state.isSubmitting
                            ? null
                            : state.setFullPayment,
                      ),
                      Text(
                        'Jika memilih DP, lunasi melalui aplikasi sebelum mengambil alat.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      SizedBox(height: context.layout.space(6)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
