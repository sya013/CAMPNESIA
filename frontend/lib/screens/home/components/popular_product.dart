import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../components/data_state.dart';
import '../../../components/product_card.dart';
import '../../../components/product_grid.dart';
import '../../../components/shop_layout.dart';
import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../../models/product.dart';
import '../../details/details_screen.dart';
import 'section_title.dart';

class PopularProducts extends StatefulWidget {
  const PopularProducts({super.key});

  @override
  State<PopularProducts> createState() => _PopularProductsState();
}

class _PopularProductsState extends State<PopularProducts> {
  bool _newest = false;

  void _showAll() {
    final newest = _newest;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => Builder(
          builder: (context) {
            final state = context.watch<GlobalState>();
            return ShopPage(
              title: newest ? 'Perlengkapan terbaru' : 'Perlengkapan terlaris',
              description: '',
              child: ProductGrid(
                products: newest
                    ? state.newestProducts
                    : state.mostRentedProducts,
                badgeLabel: (product) =>
                    newest ? 'Baru' : 'Disewa ${product.totalRented}x',
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();

    if (state.productsLoading) {
      return const AppLoadingState(label: 'Memuat peralatan…');
    }

    if (state.productsError != null) {
      return AppErrorState(
        message: state.productsError!,
        onRetry: state.loadProducts,
      );
    }

    if (state.products.isEmpty) {
      return const AppEmptyState(
        icon: Icons.search_off,
        title: 'Belum ada peralatan',
        description: 'Peralatan akan ditampilkan setelah tersedia.',
      );
    }

    final products = (_newest ? state.newestProducts : state.mostRentedProducts)
        .take(6)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title: 'Pilihan Perlengkapan', press: _showAll),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final newest in [false, true])
              ChoiceChip(
                label: Text(newest ? 'Terbaru' : 'Terlaris'),
                selected: _newest == newest,
                showCheckmark: false,
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: _newest == newest
                      ? CampnesiaColors.surface
                      : CampnesiaColors.text,
                ),
                onSelected: (_) => setState(() => _newest = newest),
              ),
          ],
        ),
        SizedBox(height: context.layout.space(2)),
        _productStrip(context, products),
      ],
    );
  }

  Widget _productStrip(BuildContext context, List<Product> products) =>
      LayoutBuilder(
        builder: (context, bounds) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final width = (180 * scale)
              .clamp(180.0, 280.0)
              .clamp(0.0, bounds.maxWidth);
          return SingleChildScrollView(
            key: ValueKey(_newest),
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < products.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    ProductCard(
                      width: width,
                      product: products[i],
                      badgeLabel: _newest
                          ? 'Baru'
                          : 'Disewa ${products[i].totalRented}x',
                      onPress: () => Navigator.pushNamed(
                        context,
                        DetailsScreen.routeName,
                        arguments: ProductDetailsArguments(
                          product: products[i],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
}
