import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../../components/product_grid.dart';
import '../../../components/data_state.dart';

class SearchResults extends StatelessWidget {
  const SearchResults({
    super.key,
    required this.query,
    this.selectedFilter = 'Semua',
    this.selectedPurpose = 'semua',
  });

  final String query;
  final String selectedFilter;
  final String selectedPurpose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final keyword = query.trim().toLowerCase();
    final purpose = selectedPurpose.toLowerCase();

    const purposeLabels = {
      'semua': 'Semua',
      'gunung': 'Gunung',
      'pantai': 'Pantai',
      'piknik': 'Piknik',
    };

    final purposeLabel = purposeLabels[purpose] ?? selectedPurpose;

    final hasPurpose = purpose != 'semua';

    // Filter perlengkapan berdasarkan kata kunci
    // dan tujuan camping.
    final products = state.products.where((product) {
      final text = '${product.title} ${product.description} ${product.category}'
          .toLowerCase();

      final matchesKeyword = text.contains(keyword);

      final matchesPurpose =
          !hasPurpose ||
          (product.recommendedFor.contains(purpose) && product.stock > 0);

      return matchesKeyword && matchesPurpose;
    }).toList();

    final allowProducts =
        selectedFilter == 'Semua' || selectedFilter == 'Perlengkapan';

    final productsReady = !state.productsLoading && state.productsError == null;

    final showProducts = allowProducts && productsReady && products.isNotEmpty;

    final totalResults = showProducts ? products.length : 0;

    final waitingForProducts = allowProducts && !productsReady;

    final String heading;

    if (keyword.isNotEmpty) {
      heading = 'Hasil pencarian "$query"';
    } else if (hasPurpose && selectedFilter == 'Semua') {
      heading = 'Rekomendasi $purposeLabel';
    } else if (hasPurpose) {
      heading = '$selectedFilter - $purposeLabel';
    } else {
      heading = selectedFilter;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(heading, style: Theme.of(context).textTheme.titleLarge),

        const SizedBox(height: 8),

        if (keyword.isNotEmpty && allowProducts && !waitingForProducts)
          Text(
            '$totalResults hasil ditemukan dari data tersedia',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: CampnesiaColors.muted),
          ),

        const SizedBox(height: 16),

        // Status pemuatan perlengkapan.
        if (allowProducts) ...[
          if (state.productsLoading)
            const AppLoadingState(label: 'Memuat perlengkapan...')
          else if (state.productsError != null)
            AppErrorState(
              message: state.productsError!,
              onRetry: state.loadProducts,
            ),
        ],

        // Hasil perlengkapan.
        if (showProducts) ...[
          Text(
            hasPurpose ? 'Perlengkapan untuk $purposeLabel' : 'Peralatan sewa',
            style: Theme.of(context).textTheme.titleMedium,
          ),

          const SizedBox(height: 12),

          ProductGrid(products: products),

          const SizedBox(height: 24),
        ],

        // Destinasi camping.
        // Menunggu integrasi data destinasi.
        if (selectedFilter == 'Destinasi')
          AppEmptyState(
            icon: Icons.landscape_outlined,
            title: hasPurpose
                ? 'Destinasi $purposeLabel belum tersedia'
                : 'Destinasi belum tersedia',
            description:
                'Rekomendasi destinasi akan ditampilkan '
                'setelah data tersedia.',
          )
        // Artikel camping.
        // Terpisah dari panduan penyewaan.
        else if (selectedFilter == 'Artikel')
          AppEmptyState(
            icon: Icons.article_outlined,
            title: hasPurpose
                ? 'Artikel $purposeLabel belum tersedia'
                : 'Artikel camping belum tersedia',
            description:
                'Tips dan informasi camping akan ditampilkan '
                'setelah data tersedia.',
          )
        // Kondisi hasil kosong.
        else if (totalResults == 0 && !waitingForProducts)
          AppEmptyState(
            icon: Icons.search_off_rounded,
            title: keyword.isNotEmpty
                ? 'Hasil pencarian tidak ditemukan'
                : hasPurpose
                ? 'Belum ada rekomendasi untuk $purposeLabel'
                : 'Belum ada data',
            description: 'Coba gunakan kata kunci atau tujuan lainnya.',
          ),
      ],
    );
  }
}
