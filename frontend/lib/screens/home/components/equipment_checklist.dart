import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/auth_repository.dart';
import '../../../components/data_state.dart';
import '../../../components/price_text.dart';
import '../../../components/shop_layout.dart';
import '../../../helper/display_format.dart';
import '../../../helper/global_state.dart';
import '../../../models/cart.dart';
import '../../cart/cart_screen.dart';

class EquipmentChecklist extends StatefulWidget {
  const EquipmentChecklist({super.key});

  @override
  State<EquipmentChecklist> createState() => _EquipmentChecklistState();
}

class _EquipmentChecklistState extends State<EquipmentChecklist> {
  final Map<int, int> _selected = {};
  String _query = '', _category = 'Semua';
  DateTime? _startDate, _endDate;
  bool _busy = false;
  String? _error;

  Future<void> _addSelections() async {
    final period = _rentalPeriod;
    if (_busy || period == null || _selected.isEmpty) return;
    final state = context.read<GlobalState>();
    final userId = state.userId;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final selections = state.products
          .where((product) => _selected.containsKey(product.id))
          .map((product) => Cart(
              product: product,
              numOfItem: _selected[product.id]!,
              startDate: period.start,
              endDate: period.end))
          .toList(growable: false);
      final availability = await Future.wait(selections.map((item) =>
          state.availability(item.product.id, period.start, period.end)));
      if (!mounted) return;
      if (state.userId != userId) {
        throw const AuthFailure('Sesi berubah. Silakan pilih barang kembali.');
      }
      for (var index = 0; index < selections.length; index++) {
        final item = selections[index];
        var available = availability[index].minimum;
        for (final day in availability[index].days.entries) {
          final occupied = state.carts
              .where((cart) =>
                  cart.product.id == item.product.id &&
                  !day.key.isBefore(cart.startDate) &&
                  !day.key.isAfter(cart.endDate))
              .fold(0, (sum, cart) => sum + cart.numOfItem);
          final remaining = day.value - occupied;
          if (remaining < available) available = remaining < 0 ? 0 : remaining;
        }
        if (item.numOfItem > available) {
          throw AuthFailure(
              '${item.product.title}: tersedia $available unit pada periode ini. Kurangi jumlah atau ubah tanggal.');
        }
      }
      state.addSelectionsToCart(selections);
      if (!mounted) return;
      setState(() => _selected.clear());
      Navigator.pushNamed(context, CartScreen.routeName);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error is AuthFailure
          ? error.message
          : error is ArgumentError
              ? error.message.toString()
              : error is StateError
                  ? error.message
                  : 'Stok belum dapat diperiksa. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  DateTimeRange? get _rentalPeriod {
    final start = _startDate, end = _endDate;
    if (start == null ||
        end == null ||
        start.isBefore(Cart.dateOnly(DateTime.now())) ||
        end.isBefore(start)) {
      return null;
    }
    return DateTimeRange(start: start, end: end);
  }

  Future<void> _selectDate(bool start) async {
    if (!start && _startDate == null) return;
    final today = Cart.dateOnly(DateTime.now());
    final last = DateTime(today.year + 1, today.month, today.day);
    final first = start || _startDate!.isBefore(today) ? today : _startDate!;
    var initial = (start ? _startDate : _endDate) ?? first;
    if (initial.isBefore(first) || initial.isAfter(last)) initial = first;
    final picked = await showDatePicker(
      context: context,
      helpText: start ? 'Tanggal sewa' : 'Tanggal kembali',
      confirmText: 'Pilih',
      cancelText: 'Batal',
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _error = null;
      if (start) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final rentalPeriod = _rentalPeriod;
    final products = state.products;
    final categories = {
      'Semua',
      ...products.map((product) => product.category),
    };
    final category = categories.contains(_category) ? _category : 'Semua';
    final selectedProducts = products
        .where(
            (product) => _selected.containsKey(product.id) && product.stock > 0)
        .toList(growable: false);
    final results = products
        .where((product) =>
            (category == 'Semua' || product.category == category) &&
            product.title.toLowerCase().contains(_query.trim().toLowerCase()))
        .toList(growable: false);

    return ShopPage(
      title: 'Pilih perlengkapan',
      description: '',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text('${selectedProducts.length} barang dipilih',
                style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: 8),
          const Text(
              'Pilih tanggal sekali, lalu centang barang yang ingin disewa.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('checklist-start-date'),
                onPressed: _busy ? null : () => _selectDate(true),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(_startDate == null
                    ? 'Tanggal sewa'
                    : 'Sewa: ${shortDate(_startDate!)}'),
              ),
              OutlinedButton.icon(
                key: const Key('checklist-end-date'),
                onPressed: _busy || _startDate == null
                    ? null
                    : () => _selectDate(false),
                icon: const Icon(Icons.event_outlined),
                label: Text(_endDate == null
                    ? 'Tanggal kembali'
                    : 'Kembali: ${shortDate(_endDate!)}'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
              rentalPeriod == null
                  ? 'Pilih tanggal sewa dan kembali sebelum melanjutkan.'
                  : 'Tanggal ini digunakan untuk semua barang pilihan. Stok diperiksa saat ditambahkan ke keranjang.',
              style: Theme.of(context).textTheme.bodySmall),
          for (final product in selectedProducts) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: Text(product.title,
                        style: Theme.of(context).textTheme.titleMedium)),
                const SizedBox(width: 8),
                IconButton.outlined(
                  key: ValueKey('decrease-${product.id}'),
                  tooltip: 'Kurangi ${product.title}',
                  onPressed: _busy || _selected[product.id]! <= 1
                      ? null
                      : () => setState(() =>
                          _selected[product.id] = _selected[product.id]! - 1),
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('${_selected[product.id]}',
                        key: ValueKey('quantity-${product.id}'))),
                IconButton.outlined(
                  key: ValueKey('increase-${product.id}'),
                  tooltip: 'Tambah ${product.title}',
                  onPressed: _busy || _selected[product.id]! >= product.stock
                      ? null
                      : () => setState(() =>
                          _selected[product.id] = _selected[product.id]! + 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ],
          if (selectedProducts.isNotEmpty) ...[
            const SizedBox(height: 16),
            if (_error != null)
              Semantics(
                  liveRegion: true,
                  child: Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error))),
            FilledButton(
              key: const Key('checklist-add-cart'),
              onPressed: _busy || rentalPeriod == null ? null : _addSelections,
              child: Text(_busy ? 'Memeriksa stok...' : 'Tambah ke keranjang'),
            ),
          ],
          const SizedBox(height: 12),
          Text(
              'Pilihan sementara akan dihapus saat halaman ini ditutup. '
              'Barang di keranjang tetap tersimpan selama sesi berjalan.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          TextField(
            key: const Key('checklist-search'),
            decoration: const InputDecoration(
                labelText: 'Cari perlengkapan', prefixIcon: Icon(Icons.search)),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('checklist-category-$category'),
            initialValue: category,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [
              for (final name in categories)
                DropdownMenuItem(value: name, child: Text(name)),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _category = value);
              }
            },
          ),
          const SizedBox(height: 16),
          if (state.productsLoading)
            const AppLoadingState(label: 'Memuat perlengkapan...')
          else if (state.productsError != null)
            AppErrorState(
                message: state.productsError!, onRetry: state.loadProducts)
          else if (results.isEmpty)
            const AppEmptyState(
              icon: Icons.search_off,
              title: 'Perlengkapan belum ditemukan',
              description: 'Coba kata kunci lain atau pilih kategori Semua.',
            )
          else
            for (final product in results)
              CheckboxListTile(
                key: ValueKey('checklist-${product.id}'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(product.title),
                subtitle: PriceText('${rupiah(product.price.round())} / hari'
                    '${product.stock == 0 ? ' · Stok habis' : ''}'),
                value: product.stock > 0 && _selected.containsKey(product.id),
                onChanged: _busy || product.stock <= 0
                    ? null
                    : (value) => setState(() {
                          _error = null;
                          if (value == true) {
                            _selected[product.id] = 1;
                          } else {
                            _selected.remove(product.id);
                          }
                        }),
              ),
        ],
      ),
    );
  }
}
