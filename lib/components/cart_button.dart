import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../helper/global_state.dart';
import '../screens/cart/cart_screen.dart';

class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select<GlobalState, int>((state) =>
        state.carts.fold(0, (total, item) => total + item.numOfItem));
    return Semantics(
      label: 'Keranjang sewa, $count item',
      child: IconButton(
        tooltip: 'Keranjang sewa',
        onPressed: () => Navigator.pushNamed(context, CartScreen.routeName),
        icon: Badge(
          isLabelVisible: count > 0,
          label: ExcludeSemantics(child: Text('$count')),
          child: const Icon(Icons.shopping_bag_outlined),
        ),
      ),
    );
  }
}
