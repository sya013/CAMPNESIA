import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../components/product_grid.dart';
import '../../../components/shop_layout.dart';
import '../../../constants.dart';
import '../../../helper/global_state.dart';
import 'section_title.dart';

class PopularProducts extends StatelessWidget {
  const PopularProducts({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final filtering = state.searchQuery.trim().isNotEmpty ||
        state.selectedCategory != 'Semua';
    final products =
        filtering ? state.filteredProducts : state.products.take(4).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(
          title: filtering ? 'Hasil pencarian' : 'Perlengkapan pilihan',
          press: onBrowse),
      const SizedBox(height: 6),
      Semantics(
          liveRegion: true,
          child: Text(
              filtering
                  ? '${products.length} peralatan sesuai pilihanmu.'
                  : 'Harga sewa per hari. Buka detail untuk memilih tanggal.',
              style:
                  const TextStyle(color: CampnesiaColors.muted, height: 1.5))),
      const SizedBox(height: 20),
      if (products.isEmpty)
        ShopEmptyState(
            icon: Icons.search_off,
            title: 'Peralatan belum ditemukan',
            description: 'Coba kata kunci lain atau tampilkan semua kategori.',
            actionLabel: 'Reset pencarian',
            onAction: state.resetFilters)
      else
        ProductGrid(products: products),
    ]);
  }
}
