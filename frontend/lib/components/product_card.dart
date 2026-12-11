import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants.dart';
import '../helper/display_format.dart';
import '../helper/global_state.dart';
import '../models/product.dart';
import 'price_text.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    this.width = 140,
    this.aspectRetio = 4 / 3,
    required this.product,
    required this.onPress,
    this.badgeLabel,
  });
  final double width, aspectRetio;
  final Product product;
  final VoidCallback onPress;
  final String? badgeLabel;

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
        : ColoredBox(
            color: Colors.white,
            child: Image.network(
              product.images.first,
              key: ValueKey(product.images.first),
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              fit:
                  product.images.first.contains('/flutter-catalog/') ||
                      Uri.tryParse(product.images.first)?.host ==
                          'images.unsplash.com'
                  ? BoxFit.cover
                  : BoxFit.contain,
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, 1024)
                  .toInt(),
              excludeFromSemantics: true,
              frameBuilder: (context, child, frame, synchronous) =>
                  frame == null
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
          ),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.read<GlobalState?>();
    final wishlisted = context.select<GlobalState?, bool>(
      (state) => state?.isWishlisted(product.id) ?? false,
    );
    final available = product.isAvailable;
    final statusColor = !available
        ? const Color(0xFFB42318)
        : CampnesiaColors.muted;
    final statusBg = !available
        ? const Color(0xFFFEF3F2)
        : CampnesiaColors.background;
    final statusLabel = !available
        ? 'Stok total: 0 unit'
        : 'Stok total: ${product.stock} unit';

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
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _photo(context),
                        if (state != null)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.all(6),
                                iconSize: 20,
                                backgroundColor: Colors.transparent,
                              ),
                              tooltip: wishlisted
                                  ? 'Hapus dari Wishlist'
                                  : 'Simpan ke Wishlist',
                              onPressed: () => state.toggleWishlist(product),
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  wishlisted
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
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
                      if (badgeLabel != null ||
                          product.isRecommended ||
                          product.totalRented > 0) ...[
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (badgeLabel != null)
                              _MiniTag(
                                label: badgeLabel!,
                                color: CampnesiaColors.primary,
                                background: CampnesiaColors.background,
                              )
                            else if (product.isRecommended)
                              _MiniTag(
                                label: 'Rekomendasi',
                                color: CampnesiaColors.primary,
                                background: CampnesiaColors.primary.withValues(
                                  alpha: 0.12,
                                ),
                              ),
                            if (badgeLabel == null &&
                                !product.isRecommended &&
                                product.totalRented > 0)
                              _MiniTag(
                                label: 'Disewa ${product.totalRented}x',
                                color: CampnesiaColors.text,
                                background: CampnesiaColors.background,
                              ),
                          ],
                        ),
                        SizedBox(height: context.layout.space(1)),
                      ],
                      SizedBox(
                        height:
                            MediaQuery.textScalerOf(context).scale(
                              Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.fontSize ??
                                  14,
                            ) *
                            (Theme.of(context).textTheme.titleSmall?.height ??
                                1.4) *
                            2,
                        child: Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      SizedBox(height: context.layout.space(1)),
                      Wrap(
                        spacing: context.layout.space(1),
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PriceText(
                            '${rupiah(product.price)}/hari',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ],
                      ),
                      SizedBox(height: context.layout.space(1)),
                      Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
