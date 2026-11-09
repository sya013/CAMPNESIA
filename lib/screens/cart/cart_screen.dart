import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../components/shop_layout.dart';
import '../../constants.dart';
import '../../helper/global_state.dart';
import '../products/products_screen.dart';
import 'components/cart_card.dart';
import 'components/check_out_card.dart';

class CartScreen extends StatelessWidget {
  static String routeName = '/cart';
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final carts = state.carts;
    return ShopPage(
        title: 'Keranjang sewa',
        maxWidth: 1040,
        description:
            '${carts.length} pilihan alat · Periode dan jumlah tersimpan selama sesi ini.',
        bottomNavigationBar: carts.isEmpty ? null : const CheckoutCard(),
        child: carts.isEmpty
            ? ShopEmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'Keranjangmu masih kosong',
                description:
                    'Yuk, pilih perlengkapan camping untuk perjalananmu!',
                actionLabel: 'Jelajahi katalog',
                onAction: () =>
                    Navigator.pushNamed(context, ProductsScreen.routeName))
            : AbsorbPointer(
                absorbing: state.isSubmitting,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final cart in carts)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Dismissible(
                                key: ValueKey(cart.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.all(20),
                                    color: CampnesiaColors.border,
                                    child: const Icon(Icons.delete_outline,
                                        color: CampnesiaColors.error)),
                                confirmDismiss: (_) => showDialog<bool>(
                                    context: context,
                                    builder: (dialogContext) => AlertDialog(
                                            title: const Text('Hapus alat?'),
                                            content: Text(
                                                'Hapus ${cart.product.title} dari keranjang?'),
                                            actions: [
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          dialogContext, false),
                                                  child: const Text('Batal')),
                                              TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          dialogContext, true),
                                                  child: const Text('Hapus')),
                                            ])),
                                onDismissed: (_) => context
                                    .read<GlobalState>()
                                    .removeCartItem(cart.id),
                                child: CartCard(cart: cart))),
                    ])));
  }
}
