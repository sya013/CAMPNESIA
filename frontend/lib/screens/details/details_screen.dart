import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_repository.dart';
import '../../components/cart_button.dart';
import '../../components/data_state.dart';
import '../../components/price_text.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../models/cart.dart';
import '../../models/product.dart';
import '../../models/product_availability.dart';
import '../cart/direct_checkout_screen.dart';
import 'components/product_description.dart';
import 'components/product_images.dart';
import 'components/rental_quantity_selector.dart';

class DetailsScreen extends StatefulWidget {
  static String routeName = '/details';
  const DetailsScreen({super.key});
  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  DateTime? _startDate, _endDate;
  Set<DateTime> _fullDays = {};
  bool _calendarLoaded = false, _calendarEmpty = false, _busy = false;
  int _quantity = 1, _request = 0;
  ProductAvailability? _availability;
  String? _error;
  Future<void> Function()? _retry;

  bool get _valid =>
      !_busy && _error == null && (_availability?.minimum ?? 0) > 0;

  Future<void> _selectDate(
    bool start,
    Product product, {
    bool refresh = false,
  }) async {
    if (_busy || (!start && _startDate == null)) return;
    final today = Cart.dateOnly(DateTime.now());
    final last = DateTime(today.year + 1, today.month, today.day);
    if (!_calendarLoaded || refresh) {
      final request = ++_request;
      setState(() {
        _busy = true;
        _calendarEmpty = false;
        _error = null;
        _availability = null;
      });
      try {
        final days = await context.read<GlobalState>().unavailableDates(
          product.id,
          today,
          last,
        );
        if (!mounted || request != _request) return;
        setState(() {
          _fullDays = days;
          _calendarLoaded = true;
        });
      } catch (error) {
        if (!mounted || request != _request) return;
        setState(() {
          _error = error is AuthFailure
              ? error.message
              : 'Tanggal tersedia belum dapat dimuat. Coba lagi.';
          _retry = () => _selectDate(start, product, refresh: true);
        });
        return;
      } finally {
        if (mounted && request == _request) setState(() => _busy = false);
      }
    }
    if (!mounted) return;
    final first = start || _startDate!.isBefore(today) ? today : _startDate!;
    var initial = (start ? _startDate : _endDate) ?? first;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = first;
    while (!initial.isAfter(last) && _fullDays.contains(initial)) {
      initial = DateTime(initial.year, initial.month, initial.day + 1);
    }
    if (initial.isAfter(last)) {
      setState(() {
        _availability = null;
        _calendarEmpty = true;
      });
      return;
    }
    final picked = await showDatePicker(
      context: context,
      helpText: start ? 'Ambil' : 'Kembali',
      confirmText: 'Pilih',
      cancelText: 'Batal',
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      selectableDayPredicate: (day) => !_fullDays.contains(Cart.dateOnly(day)),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _request++;
      _error = null;
      _availability = null;
      if (start) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
    if (_startDate != null && _endDate != null) {
      await _checkAvailability(product);
    }
  }

  Future<void> _checkAvailability(Product product) async {
    final start = _startDate, end = _endDate;
    if (start == null || end == null) return;
    final request = ++_request;
    setState(() {
      _busy = true;
      _error = null;
      _availability = null;
    });
    try {
      final result = await context.read<GlobalState>().availability(
        product.id,
        start,
        end,
      );
      if (!mounted || request != _request) return;
      setState(() {
        for (final day in result.days.entries) {
          if (day.value == 0) {
            _fullDays.add(day.key);
          } else {
            _fullDays.remove(day.key);
          }
        }
        if (result.minimum == 0) {
          final full = result.days.entries
              .firstWhere((day) => day.value == 0)
              .key;
          _error =
              'Rentang ${dateRange(start, end)} melewati tanggal penuh pada ${shortDate(full)}. Pilih tanggal lain.';
          _retry = () => _checkAvailability(product);
        } else {
          _availability = result;
          _quantity = _quantity.clamp(1, result.minimum);
        }
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error is AuthFailure
            ? error.message
            : 'Ketersediaan belum dapat diperiksa. Coba lagi.';
        _retry = () => _checkAvailability(product);
      });
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  void _add(Product product) {
    if (!_valid) return;
    try {
      context.read<GlobalState>().addToCart(
        product: product,
        quantity: _quantity,
        startDate: _startDate!,
        endDate: _endDate!,
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('Produk ditambahkan ke keranjang.'),
          ),
        );
    } on ArgumentError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message.toString())));
    } on StateError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _orderNow(Product product) {
    if (!_valid) return;
    final item = Cart(
      product: product,
      numOfItem: _quantity,
      startDate: _startDate!,
      endDate: _endDate!,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DirectCheckoutScreen(item: item)),
    );
  }

  Widget _dateButton(bool start, Product product) {
    final date = start ? _startDate : _endDate;
    return OutlinedButton(
      key: Key(start ? 'start-date' : 'end-date'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 72),
        padding: const EdgeInsets.all(12),
      ),
      onPressed: _busy || (!start && _startDate == null)
          ? null
          : () => _selectDate(start, product),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(start ? 'Ambil' : 'Kembali'),
          const SizedBox(height: 4),
          Text(
            date == null ? 'Pilih tanggal' : shortDate(date),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ProductDetailsArguments) {
      return const ShopPage(
        title: 'Detail peralatan',
        description: '',
        child: AppEmptyState(
          icon: Icons.search,
          title: 'Pilih alat dari katalog',
          description: 'Buka katalog untuk melihat detail peralatan.',
        ),
      );
    }
    final product = args.product;
    final days = _valid ? Cart.durationDays(_startDate!, _endDate!) : null;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductDescription(product: product, showStock: !_valid),
        SizedBox(height: context.layout.space(8)),
        Text('Periode sewa', style: Theme.of(context).textTheme.titleLarge),
        SizedBox(height: context.layout.space(3)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _dateButton(true, product)),
            SizedBox(width: context.layout.space(3)),
            Expanded(child: _dateButton(false, product)),
          ],
        ),
        if (_busy) const AppLoadingState(label: 'Memeriksa ketersediaan…'),
        if (_calendarEmpty)
          AppEmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Belum ada tanggal tersedia',
            description:
                'Peralatan ini penuh dalam periode yang dapat dipilih.',
            actionLabel: 'Coba lagi',
            onAction: () => _selectDate(true, product, refresh: true),
          ),
        if (_error != null) AppErrorState(message: _error!, onRetry: _retry!),
        SizedBox(height: context.layout.space(4)),
        if (_valid)
          Semantics(
            liveRegion: true,
            child: Text(
              'Tersedia ${_availability!.minimum} unit pada tanggal ini',
              key: const Key('available-quantity'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        RentalQuantitySelector(
          quantity: _quantity,
          maxQuantity: _availability?.minimum ?? 0,
          enabled: _valid,
          limitLabel: 'Jumlah sudah mencapai ketersediaan pada tanggal ini.',
          onChanged: (quantity) => setState(() => _quantity = quantity),
        ),
        if (days != null) ...[
          SizedBox(height: context.layout.space(5)),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: context.layout.controlRadius,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PriceText(
                  '$_quantity unit × $days hari × ${rupiah(product.price.round())}',
                  key: const Key('rental-formula'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    const Text('Estimasi'),
                    PriceText(
                      rupiah(product.price.round() * _quantity * days),
                      key: const Key('detail-estimate'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: context.layout.space(5)),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            disabledForegroundColor: Theme.of(context).colorScheme.onSurface
                .withValues(alpha: .38),
          ),
          onPressed: _valid ? () => _add(product) : null,
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('Masukkan Keranjang'),
        ),
        SizedBox(height: context.layout.space(2)),
        FilledButton.icon(
          onPressed: _valid ? () => _orderNow(product) : null,
          icon: const Icon(Icons.shopping_bag_outlined),
          label: const Text('Pesan Langsung'),
        ),
      ],
    );
    return ShopPage(
      title: 'Detail peralatan',
      actions: const [CartButton()],
      maxWidth: 1040,
      description: '',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProductImages(product: product),
          form,
        ],
      ),
    );
  }
}

class ProductDetailsArguments {
  final Product product;
  ProductDetailsArguments({required this.product});
}
