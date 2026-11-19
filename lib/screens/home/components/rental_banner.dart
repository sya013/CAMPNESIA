import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants.dart';
import '../../../helper/global_state.dart';
import '../../details/details_screen.dart';

class RentalBanner extends StatelessWidget {
  const RentalBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final products = state.products
        .where((product) => product.images.isNotEmpty)
        .take(3)
        .toList();
    if (state.productsLoading ||
        state.productsError != null ||
        products.isEmpty) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
        builder: (context, bounds) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: IntrinsicHeight(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    for (final product in products)
                      Container(
                        width: bounds.maxWidth,
                        padding: EdgeInsets.all(context.layout.space(3)),
                        margin: EdgeInsets.only(right: context.layout.space(3)),
                        decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerLow,
                            borderRadius: context.layout.cardRadius),
                        child: Row(children: [
                          ClipRRect(
                              borderRadius: context.layout.cardRadius,
                              child: Image.network(product.images.first,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                  webHtmlElementStrategy:
                                      WebHtmlElementStrategy.fallback,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.square(
                                          dimension: 64,
                                          child: Icon(Icons
                                              .image_not_supported_outlined)))),
                          SizedBox(width: context.layout.space(3)),
                          Expanded(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(product.title,
                                    style:
                                        Theme.of(context).textTheme.titleSmall),
                                TextButton(
                                    onPressed: () => Navigator.pushNamed(
                                        context, DetailsScreen.routeName,
                                        arguments: ProductDetailsArguments(
                                            product: product)),
                                    child: const Text('Lihat alat')),
                              ])),
                        ]),
                      ),
                  ])),
            ));
  }
}
