import 'package:flutter/material.dart';

import '../products/products_screen.dart';

/// Compatibility for callers of the old catalog tab.
class FavoriteScreen extends StatelessWidget {
  const FavoriteScreen({super.key});
  @override
  Widget build(BuildContext context) => const ProductsScreen(embedded: true);
}
