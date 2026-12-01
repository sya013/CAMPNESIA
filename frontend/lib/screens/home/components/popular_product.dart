import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../components/data_state.dart';
import '../../../components/product_grid.dart';
import '../../../constants.dart';
import '../../../helper/global_state.dart';
import 'section_title.dart';

class PopularProducts extends StatelessWidget {
  const PopularProducts({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final filtering =
        state.searchQuery.trim().isNotEmpty ||
        state.selectedCategory != 'Semua';

    if (state.productsLoading) {
      return const AppLoadingState(label: 'Memuat peralatan…');
    }

    if (state.productsError != null) {
      return AppErrorState(
        message: state.productsError!,
        onRetry: state.loadProducts,
      );
    }

    if (filtering) {
      final results = state.filteredProducts;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title: 'Hasil pencarian', press: onBrowse),
          SizedBox(height: context.layout.space(1)),
          if (results.isEmpty)
            AppEmptyState(
              icon: Icons.search_off,
              title: 'Peralatan belum ditemukan',
              description: 'Coba kata kunci lain atau hapus filter.',
              actionLabel: 'Hapus filter',
              onAction: state.resetFilters,
            )
          else
            ProductGrid(products: results),
        ],
      );
    }

    if (state.products.isEmpty) {
      return const AppEmptyState(
        icon: Icons.search_off,
        title: 'Belum ada peralatan',
        description: 'Peralatan akan ditampilkan setelah tersedia.',
      );
    }

    final mostRented = state.mostRentedProducts.take(4).toList();
    final recommended = state.recommendedProducts.take(4).toList();
    final newest = state.newestProducts.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title: 'Produk paling banyak disewa', press: onBrowse),
        const SizedBox(height: 4),
        Text(
          'Perlengkapan favorit penyewa lengkap dengan harga sewa dan status stok.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        SizedBox(height: context.layout.space(2)),
        ProductGrid(products: mostRented),
        const SizedBox(height: 24),
        SectionTitle(title: 'Perlengkapan rekomendasi', press: onBrowse),
        const SizedBox(height: 4),
        Text(
          'Pilihan peralatan siap pakai yang direkomendasikan untuk perjalananmu.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        SizedBox(height: context.layout.space(2)),
        ProductGrid(products: recommended),
        const SizedBox(height: 24),
        SectionTitle(title: 'Produk terbaru', press: onBrowse),
        const SizedBox(height: 4),
        Text(
          'Koleksi perlengkapan terbaru yang baru ditambahkan ke katalog.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        SizedBox(height: context.layout.space(2)),
        ProductGrid(products: newest),
      ],
    );
  }
}
