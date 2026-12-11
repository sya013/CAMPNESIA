import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../../components/product_grid.dart';
import '../../../components/data_state.dart';

class SearchResults extends StatelessWidget {
  const SearchResults({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final products = state.searchProducts(query);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Hasil pencarian "$query"',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (state.productsLoading)
          const AppLoadingState(label: 'Memuat perlengkapan...')
        else if (state.productsError != null)
          AppErrorState(
            message: state.productsError!,
            onRetry: state.loadProducts,
          )
        else ...[
          Text(
            '${products.length} perlengkapan ditemukan',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: CampnesiaColors.muted),
          ),
          const SizedBox(height: 16),
          if (products.isNotEmpty)
            ProductGrid(products: products)
          else
            const AppEmptyState(
              icon: Icons.search_off_rounded,
              title: 'Hasil pencarian tidak ditemukan',
              description: 'Coba nama perlengkapan atau kategori lainnya.',
            ),
        ],
      ],
    );
  }
}
