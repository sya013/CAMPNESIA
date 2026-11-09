import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../models/Cart.dart';
import '../../models/Product.dart';
import '../cart/cart_screen.dart';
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
  int _quantity = 1;

  Future<void> _selectDate(bool start) async {
    if (!start && _startDate == null) {
      _notice('Pilih tanggal mulai terlebih dahulu.');
      return;
    }
    final today = Cart.dateOnly(DateTime.now());
    final first = start || _startDate!.isBefore(today) ? today : _startDate!;
    final previous = (start ? _startDate : _endDate) ?? first;
    final picked = await showDatePicker(
        context: context,
        initialDate: previous.isBefore(first) ? first : previous,
        firstDate: first,
        lastDate: DateTime(first.year + 5, 12, 31));
    if (!mounted || picked == null) return;
    setState(() {
      if (start) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _add(Product product) {
    if (_startDate == null || _endDate == null) {
      _notice('Pilih tanggal mulai dan tanggal kembali.');
      return;
    }
    try {
      context.read<GlobalState>().addToCart(
          product: product,
          quantity: _quantity,
          startDate: _startDate!,
          endDate: _endDate!);
      Navigator.pushNamed(context, CartScreen.routeName);
    } on ArgumentError catch (error) {
      _notice(error.message.toString());
    } on StateError catch (error) {
      _notice(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ProductDetailsArguments) {
      return const ShopPage(
          title: 'Detail peralatan',
          description: '',
          child: ShopEmptyState(
              icon: Icons.search,
              title: 'Pilih alat dari katalog',
              description: 'Buka katalog untuk melihat detail peralatan.'));
    }
    final product = args.product;
    final days = _startDate == null || _endDate == null
        ? null
        : Cart.durationDays(_startDate!, _endDate!);
    final form =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(product.category, style: Theme.of(context).textTheme.bodySmall),
      ProductDescription(product: product),
      const Divider(height: 32),
      Text('Periode sewa', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 8, children: [
        OutlinedButton.icon(
            key: const Key('start-date'),
            onPressed: () => _selectDate(true),
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(_startDate == null
                ? 'Tanggal mulai'
                : 'Mulai: ${shortDate(_startDate!)}')),
        OutlinedButton.icon(
            key: const Key('end-date'),
            onPressed: () => _selectDate(false),
            icon: const Icon(Icons.event_outlined),
            label: Text(_endDate == null
                ? 'Tanggal kembali'
                : 'Kembali: ${shortDate(_endDate!)}')),
      ]),
      const SizedBox(height: 16),
      RentalQuantitySelector(
          quantity: _quantity,
          maxQuantity: product.stock,
          onChanged: (value) => setState(() => _quantity = value)),
      const SizedBox(height: 16),
      const Text(
          'Stok mengikuti katalog demonstrasi. Ketersediaan pada tanggal pilihan akan diperiksa Admin.',
          style: TextStyle(color: CampnesiaColors.muted)),
      const Divider(height: 32),
      Text(
          days == null
              ? 'Pilih periode untuk melihat estimasi biaya.'
              : '$_quantity unit × $days hari × ${rupiah(product.price.round())}',
          key: const Key('rental-formula')),
      if (days != null) ...[
        const SizedBox(height: 8),
        Text('Estimasi ${rupiah(product.price.round() * _quantity * days)}',
            key: const Key('detail-estimate'),
            style: Theme.of(context).textTheme.titleLarge),
      ],
      const SizedBox(height: 20),
      FilledButton.icon(
          onPressed: product.stock > 0 ? () => _add(product) : null,
          icon: const Icon(Icons.add_shopping_cart),
          label: Text(product.stock > 0
              ? 'Tambah ke Keranjang'
              : 'Stok katalog kosong')),
      TextButton(
          onPressed: () => Navigator.pushNamed(context, CartScreen.routeName),
          child: const Text('Lihat keranjang')),
    ]);
    return ShopPage(
        title: 'Detail peralatan',
        maxWidth: 1040,
        description:
            'Tentukan periode dan jumlah perlengkapan untuk perjalananmu.',
        child: LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth >= 800) {
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: ProductImages(product: product)),
              const SizedBox(width: 32),
              Expanded(child: form),
            ]);
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [ProductImages(product: product), form]);
        }));
  }
}

class ProductDetailsArguments {
  final Product product;
  ProductDetailsArguments({required this.product});
}
