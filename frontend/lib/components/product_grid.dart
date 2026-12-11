import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../constants.dart';

import '../models/product.dart';
import '../screens/details/details_screen.dart';
import 'product_card.dart';

class ProductGrid extends StatefulWidget {
  const ProductGrid({super.key, required this.products, this.badgeLabel});
  final List<Product> products;
  final String Function(Product)? badgeLabel;

  @override
  State<ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<ProductGrid> {
  static const _batchSize = 12;
  int _visibleCount = _batchSize;
  ScrollPosition? _scrollPosition;
  bool _updateScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position == _scrollPosition) return;
    _scrollPosition?.removeListener(_onScroll);
    _scrollPosition = position;
    position?.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(ProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(
      oldWidget.products.map((product) => product.id).toList(),
      widget.products.map((product) => product.id).toList(),
    )) {
      _visibleCount = _batchSize;
    }
  }

  void _showMore() {
    setState(() {
      _visibleCount = math.min(
        _visibleCount + _batchSize,
        widget.products.length,
      );
    });
  }

  void _onScroll() {
    final position = _scrollPosition;
    if (_updateScheduled ||
        _visibleCount >= widget.products.length ||
        position == null ||
        !position.hasContentDimensions ||
        position.extentAfter > 600 ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _updateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScheduled = false;
      if (mounted &&
          TickerMode.valuesOf(context).enabled &&
          _visibleCount < widget.products.length) {
        _showMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = bounds.maxWidth < 600
          ? (scale > 1.3 ? 1 : 2)
          : math.max(
              2,
              math.min(
                4,
                (bounds.maxWidth / (230 * math.min(scale, 1.6))).floor(),
              ),
            );
      final spacing = context.layout.space(bounds.maxWidth < 600 ? 3 : 5);
      final width = (bounds.maxWidth - spacing * (columns - 1)) / columns;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final product in widget.products.take(_visibleCount))
                ProductCard(
                  key: ValueKey(product.id),
                  width: width,
                  product: product,
                  badgeLabel: widget.badgeLabel?.call(product),
                  onPress: () => Navigator.pushNamed(
                    context,
                    DetailsScreen.routeName,
                    arguments: ProductDetailsArguments(product: product),
                  ),
                ),
            ],
          ),
          if (_visibleCount < widget.products.length) ...[
            SizedBox(height: spacing),
            Center(
              child: OutlinedButton(
                onPressed: _showMore,
                child: const Text('Tampilkan lebih banyak'),
              ),
            ),
          ],
        ],
      );
    },
  );
}
