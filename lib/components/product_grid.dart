import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../constants.dart';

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
        final spacing = context.layout.space(bounds.maxWidth < 600 ? 3 : 5);
        final width = (bounds.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final product in products)
              ProductCard(
                width: width,
                product: product,
                onPress: () => Navigator.pushNamed(
                    context, DetailsScreen.routeName,
                    arguments: ProductDetailsArguments(product: product)),
              )
          ],
        );
      });
}
