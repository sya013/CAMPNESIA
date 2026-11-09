import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/product_grid.dart';
import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/global_state.dart';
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
  bool _inStockOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final products = state.filteredProducts
        .where((p) => !_inStockOnly || p.stock > 0)
        .toList();
    if (_sort == 'Harga terendah') {
      products.sort((a, b) => a.price.compareTo(b.price));
    }
    if (_sort == 'Harga tertinggi') {
      products.sort((a, b) => b.price.compareTo(a.price));
    }
    return ShopPage(
      embedded: widget.embedded,
      title: 'Katalog peralatan',
      description:
          'Cari perlengkapan, bandingkan tarif harian, lalu tentukan tanggal sewamu.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SearchField(),
        const SizedBox(height: 20),
        const Categories(),
        const SizedBox(height: 24),
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Semantics(
                  liveRegion: true,
                  child: Text('${products.length} peralatan',
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilterChip(
                        label: const Text('Stok tersedia'),
                        selected: _inStockOnly,
                        onSelected: (value) =>
                            setState(() => _inStockOnly = value)),
                    DropdownButton<String>(
                      value: _sort,
                      underline: const SizedBox.shrink(),
                      icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                      style: const TextStyle(
                          fontFamily: CampnesiaTypography.family,
                          fontSize: 13,
                          color: CampnesiaColors.text),
                      items: [
                        for (final label in [
                          'Rekomendasi',
                          'Harga terendah',
                          'Harga tertinggi'
                        ])
                          DropdownMenuItem(value: label, child: Text(label))
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _sort = value);
                      },
                    ),
                  ]),
            ]),
        const SizedBox(height: 10),
        const Text(
            'Stok katalog ditampilkan sebagai acuan. Ketersediaan tanggal dikonfirmasi saat pengajuan.',
            style: TextStyle(
                color: CampnesiaColors.muted, fontSize: 12, height: 1.5)),
        const SizedBox(height: 22),
        if (products.isEmpty)
          ShopEmptyState(
              icon: Icons.search_off,
              title: 'Belum ada peralatan yang sesuai',
              description:
                  'Coba kata kunci lain, ubah kategori, atau hapus filter stok.',
              actionLabel: 'Reset filter',
              onAction: () {
                state.resetFilters();
                setState(() => _inStockOnly = false);
              })
        else
          ProductGrid(products: products),
      ]),
    );
  }
}
