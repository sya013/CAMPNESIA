import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/product_grid.dart';
import '../../components/shop_layout.dart';
import '../../helper/global_state.dart';

import '../products/products_screen.dart';

class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final products = context.watch<GlobalState>().wishlist;
    return ShopPage(
      title: 'Wishlist',
      description: 'Perlengkapan pilihanmu untuk disewa nanti.',
      child: products.isEmpty
          ? ShopEmptyState(
              icon: Icons.favorite_border,
              title: 'Wishlist masih kosong',
              description: 'Tekan ikon hati pada produk untuk menyimpannya.',
              actionLabel: 'Lihat katalog',
              onAction: () => Navigator.pushNamed(context, ProductsScreen.routeName),
            )
          : ProductGrid(products: products),
    );
  }
}
