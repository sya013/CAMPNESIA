import 'package:flutter/material.dart';

import '../../../components/price_text.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../models/product.dart';

class ProductDescription extends StatelessWidget {
  const ProductDescription({
    super.key,
    required this.product,
    this.pressOnSeeMore,
    this.availableUnits,
    this.showStock = true,
  });
  final Product product;
  final int? availableUnits;
  final bool showStock;
  final GestureTapCallback? pressOnSeeMore;

  String get _description => product.description.trim().replaceFirst(
    RegExp(
      '^${RegExp.escape(product.title.trim())}(?:[.!:]\\s+|\\s*\\n\\s*|\\s*\$)',
      caseSensitive: false,
    ),
    '',
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 8),
      Text(product.title, style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 12),
      PriceText(
        '${rupiah(product.price.round())}/hari',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: CampnesiaColors.primary,
          fontFamily: CampnesiaTypography.family,
        ),
      ),
      if (showStock) ...[
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: availableUnits == null
                    ? 'Stok total: '
                    : 'Tersedia pada periode pilihan: ',
              ),
              TextSpan(
                text: '${availableUnits ?? product.stock}',
                style: const TextStyle(fontFamily: CampnesiaTypography.price),
              ),
              const TextSpan(text: ' unit'),
            ],
          ),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(fontFamily: CampnesiaTypography.family),
        ),
      ],
      const SizedBox(height: 16),
      if (_description.isNotEmpty) Text(_description),
      if (pressOnSeeMore != null)
        TextButton(
          onPressed: pressOnSeeMore,
          child: const Text('Lihat detail lengkap'),
        ),
    ],
  );
}
