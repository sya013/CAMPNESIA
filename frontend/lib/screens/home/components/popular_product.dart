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
    final filtering = state.searchQuery.trim().isNotEmpty ||
        state.selectedCategory != 'Semua';
    final products =
        filtering ? state.filteredProducts : state.products.take(4).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(
          title: filtering ? 'Hasil pencarian' : 'Peralatan sewa',
          press: onBrowse),
      SizedBox(height: context.layout.space(1)),
      if (state.productsLoading)
        const AppLoadingState(label: 'Memuat peralatan…')
      else if (state.productsError != null)
        AppErrorState(
            message: state.productsError!, onRetry: state.loadProducts)
      else if (products.isEmpty)
        AppEmptyState(
            icon: Icons.search_off,
            title:
                filtering ? 'Peralatan belum ditemukan' : 'Belum ada peralatan',
            description: filtering
                ? 'Coba kata kunci lain atau hapus filter.'
                : 'Peralatan akan ditampilkan setelah tersedia.',
            actionLabel: filtering ? 'Hapus filter' : null,
            onAction: filtering ? state.resetFilters : null)
      else
        ProductGrid(products: products),
    ]);
  }
}
