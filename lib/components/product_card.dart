import 'package:flutter/material.dart';
import '../constants.dart';
import '../helper/display_format.dart';
import '../models/Product.dart';
import 'price_text.dart';

class ProductCard extends StatelessWidget {
  const ProductCard(
      {super.key,
      this.width = 140,
      this.aspectRetio = 4 / 3,
      required this.product,
      required this.onPress});
  final double width, aspectRetio;
  final Product product;
  final VoidCallback onPress;

  Widget _photo(BuildContext context) => ClipRRect(
        borderRadius: context.layout.cardRadius,
        child: product.images.isEmpty
            ? ColoredBox(
                color: Theme.of(context).colorScheme.secondary,
                child: const Center(
                    child: Icon(Icons.image_not_supported_outlined,
                        semanticLabel: 'Foto belum tersedia')))
            : Image.network(product.images.first,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                frameBuilder: (context, child, frame, synchronous) => frame ==
                        null
                    ? ColoredBox(
                        color: Theme.of(context).colorScheme.secondary,
                        child: const Center(child: Icon(Icons.image_outlined)))
                    : child,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: Theme.of(context).colorScheme.secondary,
                    child: const Center(
                        child: Icon(Icons.image_not_supported_outlined,
                            semanticLabel: 'Foto belum dapat dimuat')))),
      );

  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      child: Tooltip(
        message: 'Lihat detail ${product.title}',
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: context.layout.cardRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: onPress,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                        padding: EdgeInsets.all(context.layout.space(2)),
                        child: AspectRatio(
                            aspectRatio: aspectRetio, child: _photo(context))),
                    Padding(
                        padding: EdgeInsets.fromLTRB(
                            context.layout.space(3),
                            context.layout.space(1),
                            context.layout.space(3),
                            context.layout.space(3)),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(product.title,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              SizedBox(height: context.layout.space(1)),
                              Wrap(
                                  spacing: context.layout.space(1),
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    PriceText(rupiah(product.price),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge),
                                    Text('/ hari',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium),
                                  ]),
                              SizedBox(height: context.layout.space(1)),
                              Text(product.category,
                                  style: Theme.of(context).textTheme.bodySmall),
                              Text('Stok ${product.stock} unit',
                                  style: Theme.of(context).textTheme.bodySmall),
                            ])),
                  ])),
        ),
      ));
}
