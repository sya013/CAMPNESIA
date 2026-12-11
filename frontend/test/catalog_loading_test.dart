import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/components/product_grid.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/products/products_screen.dart';

import 'support/app_fonts.dart';
import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

void main() {
  setUpAll(loadAppFonts);

  final products = List.generate(
    36,
    (index) => Product(
      id: index,
      images: const [],
      colors: const [],
      title: 'Peralatan $index',
      price: 10000,
      description: 'Peralatan camping.',
      stock: 4,
    ),
  );

  testWidgets('Scrolling reveals the full catalog and filtering replaces it', (
    tester,
  ) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    Future<void> showProducts(List<Product> items) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scrollController,
            child: ProductGrid(products: items),
          ),
        ),
      ),
    );

    await showProducts(products);
    expect(find.byType(ProductCard), findsNWidgets(12));
    for (var attempt = 0; attempt < 4; attempt++) {
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();
    }
    expect(find.byType(ProductCard), findsNWidgets(36));
    expect(find.text('Peralatan 35'), findsOneWidget);
    expect(find.text('Tampilkan lebih banyak'), findsNothing);

    await showProducts([products.last]);
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.text('Peralatan 35'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Catalog is opened on demand and preserves search across tabs', (
    tester,
  ) async {
    final auth = await testAuth();
    addTearDown(auth.dispose);
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    await pumpApp(tester, auth: auth);

    expect(find.byType(ProductsScreen, skipOffstage: false), findsNothing);
    await tapVisible(tester, find.byTooltip('Katalog'));
    await tester.enterText(find.byType(TextField), 'Carrier');
    await tester.pumpAndSettle();
    final catalogElement = tester.element(find.byType(ProductsScreen));
    expect(find.byType(ProductCard), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Beranda'));
    await tapVisible(tester, find.byTooltip('Katalog'));
    expect(tester.element(find.byType(ProductsScreen)), same(catalogElement));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Carrier',
    );
    expect(find.byType(ProductCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sorting keeps each card attached to the same product', (
    tester,
  ) async {
    Future<void> showProducts(List<Product> items) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ProductGrid(products: items)),
        ),
      ),
    );

    Finder card(int id) => find.byWidgetPredicate(
      (widget) => widget is ProductCard && widget.product.id == id,
    );

    await showProducts(products.take(2).toList());
    final firstCard = tester.element(card(0));
    final secondCard = tester.element(card(1));
    expect(
      tester.getTopLeft(card(0)).dx,
      lessThan(tester.getTopLeft(card(1)).dx),
    );

    await showProducts(products.take(2).toList().reversed.toList());
    expect(tester.element(card(0)), same(firstCard));
    expect(tester.element(card(1)), same(secondCard));
    expect(
      tester.getTopLeft(card(1)).dx,
      lessThan(tester.getTopLeft(card(0)).dx),
    );
    expect(tester.takeException(), isNull);
  });
}
