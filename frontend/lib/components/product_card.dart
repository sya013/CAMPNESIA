import 'package:flutter/material.dart';

import '../constants.dart';
import '../helper/display_format.dart';
import '../models/product.dart';
import 'price_text.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    this.width = 140,
    this.aspectRetio = 4 / 3,
    required this.product,
    required this.onPress,
  });
  final double width, aspectRetio;
  final Product product;
  final VoidCallback onPress;

  Widget _photo(BuildContext context) => ClipRRect(
    borderRadius: context.layout.cardRadius,
    child: product.images.isEmpty
        ? ColoredBox(
            color: Theme.of(context).colorScheme.secondary,
            child: const Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                semanticLabel: 'Foto belum tersedia',
              ),
            ),
          )
        : Image.network(
            product.images.first,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            frameBuilder: (context, child, frame, synchronous) => frame == null
                ? ColoredBox(
                    color: Theme.of(context).colorScheme.secondary,
                    child: const Center(child: Icon(Icons.image_outlined)),
                  )
                : child,
            errorBuilder: (context, error, stackTrace) => ColoredBox(
              color: Theme.of(context).colorScheme.secondary,
              child: const Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  semanticLabel: 'Foto belum dapat dimuat',
                ),
              ),
            ),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final available = product.isAvailable;
    final lowStock = available && product.stock <= 2;
    final statusColor = !available
        ? const Color(0xFFB42318)
        : lowStock
        ? const Color(0xFFB54708)
        : const Color(0xFF067647);
    final statusBg = !available
        ? const Color(0xFFFEF3F2)
        : lowStock
        ? const Color(0xFFFFFAEB)
        : const Color(0xFFECFDF3);
    final statusLabel = !available
        ? 'Stok habis'
        : lowStock
        ? 'Sisa ${product.stock} unit'
        : 'Tersedia (${product.stock} unit)';

    return SizedBox(
      width: width,
      child: Tooltip(
        message: 'Lihat detail ${product.title}',
        child: Material(
          color: CampnesiaColors.panel,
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
                    aspectRatio: aspectRetio,
                    child: _photo(context),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.layout.space(3),
                    context.layout.space(1),
                    context.layout.space(3),
                    context.layout.space(3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (product.isRecommended || product.totalRented > 0) ...[
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (product.isRecommended)
                              _MiniTag(
                                label: 'Rekomendasi',
                                color: CampnesiaColors.primary,
                                background: CampnesiaColors.primary.withValues(
                                  alpha: 0.12,
                                ),
                              ),
                            if (product.totalRented > 0)
                              _MiniTag(
                                label: 'Disewa ${product.totalRented}x',
                                color: CampnesiaColors.text,
                                background: CampnesiaColors.background,
                              ),
                          ],
                        ),
                        SizedBox(height: context.layout.space(1)),
                      ],
                      Text(
                        product.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      SizedBox(height: context.layout.space(1)),
                      Wrap(
                        spacing: context.layout.space(1),
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PriceText(
                            rupiah(product.price),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          Text(
                            '/ hari',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ],
                      ),
                      SizedBox(height: context.layout.space(1)),
                      Text(
                        product.category,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      SizedBox(height: context.layout.space(1)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusLabel,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: color, fontWeight: FontWeight.w600, fontSize: 10),
    ),
  );
}
