import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/auth_repository.dart';
import '../../components/product_grid.dart';
import '../../components/cart_button.dart';
import '../../components/data_state.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/display_format.dart';
import '../../helper/global_state.dart';
import '../../models/Cart.dart';
import '../../models/Product.dart';
import '../home/components/categories.dart';
import '../home/components/search_field.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, this.embedded = false});
  static String routeName = '/products';
  final bool embedded;
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _sort = 'Rekomendasi';
  bool _inStockOnly = false, _filterLoading = false;
  DateTime? _start, _end;
  List<Product>? _availableProducts;
  String? _filterError;
  int _request = 0;

  Future<void> _loadAvailable({VoidCallback? refreshSheet}) async {
    final start = _start, end = _end;
    if (!_inStockOnly || start == null || end == null) return;
    final request = ++_request;
    setState(() {
      _filterLoading = true;
      _filterError = null;
      _availableProducts = null;
    });
    refreshSheet?.call();
    try {
      final products =
          await context.read<GlobalState>().availableProducts(start, end);
      if (!mounted || request != _request) return;
      setState(() => _availableProducts = products);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _filterError = error is AuthFailure
          ? error.message
          : 'Peralatan yang tersedia belum dapat dimuat. Coba lagi.');
    } finally {
      if (mounted && request == _request) {
        setState(() => _filterLoading = false);
        refreshSheet?.call();
      }
    }
  }

  Future<void> _selectDate(bool start, VoidCallback refreshSheet) async {
    final today = Cart.dateOnly(DateTime.now());
    final first = start ? today : _start!;
    final previous = (start ? _start : _end) ?? first;
    final picked = await showDatePicker(
        context: context,
        initialDate: previous.isBefore(first) ? first : previous,
        firstDate: first,
        lastDate: DateTime(today.year + 1, today.month, today.day),
        helpText: start ? 'Ambil' : 'Kembali',
        confirmText: 'Pilih',
        cancelText: 'Batal');
    if (!mounted || picked == null) return;
    setState(() {
      _request++;
      _filterError = null;
      _availableProducts = null;
      if (start) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) {
          _end = null;
          _inStockOnly = false;
        }
      } else {
        _end = picked;
      }
    });
    refreshSheet();
    if (_inStockOnly) await _loadAvailable(refreshSheet: refreshSheet);
  }

  void _clearFilters() {
    context.read<GlobalState>().resetFilters();
    setState(() {
      _request++;
      _sort = 'Rekomendasi';
      _start = _end = null;
      _inStockOnly = _filterLoading = false;
      _availableProducts = null;
      _filterError = null;
    });
  }

  Future<void> _filters() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => StatefulBuilder(builder: (context, refresh) {
          void refreshSheet() {
            if (sheetContext.mounted) refresh(() {});
          }

          return SafeArea(
              child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .85),
            child: SingleChildScrollView(
                padding: context.layout.pagePadding,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Filter peralatan',
                          style: Theme.of(context).textTheme.titleLarge),
                      SizedBox(height: context.layout.space(4)),
                      const Categories(),
                      SizedBox(height: context.layout.space(4)),
                      OutlinedButton.icon(
                          key: const Key('filter-start-date'),
                          onPressed: _filterLoading
                              ? null
                              : () => _selectDate(true, refreshSheet),
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(_start == null
                              ? 'Ambil'
                              : 'Ambil: ${shortDate(_start!)}')),
                      OutlinedButton.icon(
                          key: const Key('filter-end-date'),
                          onPressed: _filterLoading || _start == null
                              ? null
                              : () => _selectDate(false, refreshSheet),
                          icon: const Icon(Icons.event_outlined),
                          label: Text(_end == null
                              ? 'Kembali'
                              : 'Kembali: ${shortDate(_end!)}')),
                      if (_start == null)
                        Text('Pilih tanggal Ambil terlebih dahulu.',
                            style: Theme.of(context).textTheme.bodySmall),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Stok tersedia'),
                          value: _inStockOnly,
                          subtitle: Text(_start == null || _end == null
                              ? 'Pilih tanggal dulu'
                              : 'Tersedia sepanjang rentang pilihanmu.'),
                          onChanged:
                              _start == null || _end == null || _filterLoading
                                  ? null
                                  : (value) async {
                                      setState(() {
                                        _inStockOnly = value;
                                        _filterError = null;
                                        _availableProducts = null;
                                        _request++;
                                      });
                                      refreshSheet();
                                      if (value) {
                                        await _loadAvailable(
                                            refreshSheet: refreshSheet);
                                      }
                                    }),
                      if (_filterLoading)
                        const AppLoadingState(label: 'Memeriksa ketersediaan…'),
                      if (_filterError != null)
                        AppErrorState(
                            message: _filterError!,
                            onRetry: () =>
                                _loadAvailable(refreshSheet: refreshSheet)),
                      SizedBox(height: context.layout.space(3)),
                      const Text('Urutkan'),
                      DropdownButton<String>(
                          value: _sort,
                          isExpanded: true,
                          items: [
                            for (final label in [
                              'Rekomendasi',
                              'Harga terendah',
                              'Harga tertinggi'
                            ])
                              DropdownMenuItem(value: label, child: Text(label))
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _sort = value);
                              refreshSheet();
                            }
                          }),
                      SizedBox(height: context.layout.space(5)),
                      FilledButton(
                          onPressed: _filterLoading
                              ? null
                              : () => Navigator.pop(sheetContext),
                          child: Text(_filterLoading
                              ? 'Memeriksa ketersediaan…'
                              : 'Tampilkan alat')),
                      if (_filterLoading)
                        Text('Tunggu pemeriksaan selesai.',
                            style: Theme.of(context).textTheme.bodySmall),
                      TextButton(
                          onPressed: () {
                            _clearFilters();
                            refreshSheet();
                          },
                          child: const Text('Hapus filter')),
                    ])),
          ));
        }),
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final products = _inStockOnly
        ? state.filterProducts(_availableProducts ?? [])
        : state.filteredProducts;
    if (_sort == 'Harga terendah') {
      products.sort((a, b) => a.price.compareTo(b.price));
    }
    if (_sort == 'Harga tertinggi') {
      products.sort((a, b) => b.price.compareTo(a.price));
    }
    final loading = _inStockOnly ? _filterLoading : state.productsLoading;
    final error = _inStockOnly ? _filterError : state.productsError;
    final filtered = state.searchQuery.trim().isNotEmpty ||
        state.selectedCategory != 'Semua' ||
        _inStockOnly;
    return ShopPage(
      embedded: widget.embedded,
      title: 'Katalog peralatan',
      description: '',
      actions: const [CartButton()],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SearchField(),
        SizedBox(height: context.layout.space(4)),
        Row(children: [
          Expanded(
              child: Semantics(
                  liveRegion: true,
                  child: Text(
                      loading
                          ? 'Memuat peralatan…'
                          : error != null
                              ? 'Katalog belum dapat dimuat'
                              : '${products.length} peralatan',
                      style: Theme.of(context).textTheme.titleMedium))),
          Tooltip(
              message: 'Filter peralatan',
              child: TextButton.icon(
                  onPressed: _filters,
                  icon: const Icon(Icons.tune),
                  label: const Text('Filter'))),
        ]),
        if (_inStockOnly && _start != null && _end != null)
          Text('Tersedia ${dateRange(_start!, _end!)}',
              style: Theme.of(context).textTheme.bodySmall),
        SizedBox(height: context.layout.space(4)),
        if (loading)
          const AppLoadingState(label: 'Memuat katalog…')
        else if (error != null)
          AppErrorState(
              message: error,
              onRetry: _inStockOnly ? _loadAvailable : state.loadProducts)
        else if (products.isEmpty)
          AppEmptyState(
              icon: Icons.search_off,
              title: filtered
                  ? 'Belum ada peralatan yang sesuai'
                  : 'Belum ada peralatan',
              description: filtered
                  ? 'Coba kata kunci, kategori, atau periode lain.'
                  : 'Peralatan akan ditampilkan setelah tersedia.',
              actionLabel: filtered ? 'Hapus filter' : null,
              onAction: filtered ? _clearFilters : null)
        else
          ProductGrid(products: products),
      ]),
    );
  }
}
