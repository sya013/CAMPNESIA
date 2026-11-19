import 'package:flutter/material.dart';
import '../../../components/price_text.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../models/Product.dart';

class ProductDescription extends StatelessWidget {
  const ProductDescription(
      {super.key, required this.product, this.pressOnSeeMore});
  final Product product;
  final GestureTapCallback? pressOnSeeMore;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 8),
        Text(product.title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        PriceText('${rupiah(product.price.round())} / hari',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontFamily: CampnesiaTypography.family)),
        const SizedBox(height: 8),
        Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Stok alat: '),
              TextSpan(
                  text: '${product.stock}',
                  style:
                      const TextStyle(fontFamily: CampnesiaTypography.price)),
              const TextSpan(text: ' unit'),
            ]),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(fontFamily: CampnesiaTypography.family)),
        const SizedBox(height: 16),
        Text(product.description),
        if (pressOnSeeMore != null)
          TextButton(
              onPressed: pressOnSeeMore,
              child: const Text('Lihat detail lengkap')),
      ]);
}
