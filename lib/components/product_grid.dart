import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/Product.dart';
import '../screens/details/details_screen.dart';
import 'product_card.dart';

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products});
  final List<Product> products;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final columns = bounds.maxWidth < 600
            ? (scale > 1.3 ? 1 : 2)
            : math.max(
                2,
                math.min(4,
                    (bounds.maxWidth / (230 * math.min(scale, 1.6))).floor()));
        final spacing = bounds.maxWidth < 600 ? 12.0 : 20.0;
        final width = (bounds.maxWidth - spacing * (columns - 1)) / columns;
        return GridView.builder(
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent:
                width / 1.3 + (width < 190 ? 220 : 180) * scale + 16,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
          ),
          itemBuilder: (context, index) => ProductCard(
            width: width,
            product: products[index],
            onPress: () => Navigator.pushNamed(context, DetailsScreen.routeName,
                arguments: ProductDetailsArguments(product: products[index])),
          ),
        );
      });
}
