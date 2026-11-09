import 'package:flutter/material.dart';

import '../constants.dart';
import '../helper/display_format.dart';
import '../models/Product.dart';

class ProductCard extends StatelessWidget {
  const ProductCard(
      {super.key,
      this.width = 140,
      this.aspectRetio = 1.3,
      required this.product,
      required this.onPress});
  final double width, aspectRetio;
  final Product product;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Tooltip(
          message: 'Lihat detail ${product.title}',
          child: Material(
            color: CampnesiaColors.surface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: CampnesiaColors.border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPress,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: aspectRetio,
                      child: Image.network(
                        product.images.first,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        frameBuilder: (context, child, frame, synchronous) =>
                            frame == null
                                ? const ColoredBox(
                                    color: CampnesiaColors.softGreen,
                                    child: Center(
                                        child: Icon(Icons.terrain_outlined,
                                            color: CampnesiaColors.muted,
                                            size: 32)))
                                : child,
                        errorBuilder: (_, __, ___) => const ColoredBox(
                            color: CampnesiaColors.softGreen,
                            child: Center(
                                child: Icon(Icons.terrain_outlined,
                                    color: CampnesiaColors.muted, size: 32))),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.category,
                                style: const TextStyle(
                                    color: CampnesiaColors.muted,
                                    fontSize: 12)),
                            const SizedBox(height: 6),
                            Text(product.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: CampnesiaColors.text,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    height: 1.35)),
                            const SizedBox(height: 12),
                            Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  Text(rupiah(product.price),
                                      style: const TextStyle(
                                          color: CampnesiaColors.primary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                  const Text('/ hari',
                                      style: TextStyle(
                                          color: CampnesiaColors.muted,
                                          fontSize: 12)),
                                ]),
                            const SizedBox(height: 10),
                            Text(
                                product.stock > 0
                                    ? 'Stok katalog: ${product.stock} unit'
                                    : 'Stok habis',
                                style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: product.stock > 0
                                        ? CampnesiaColors.muted
                                        : CampnesiaColors.error)),
                            const SizedBox(height: 14),
                            const Row(children: [
                              Expanded(
                                  child: Text('Lihat detail',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: CampnesiaColors.primary,
                                          fontWeight: FontWeight.w700))),
                              Icon(Icons.arrow_forward,
                                  size: 16, color: CampnesiaColors.primary),
                            ]),
                          ]),
                    ),
                  ]),
            ),
          ),
        ),
      );
}
