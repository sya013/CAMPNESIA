// Also runnable with `flutter test --platform chrome test/cart_browser_test.dart`.
// Tests production widgets with an isolated catalog fixture; no account/database writes.
import 'package:flutter/material.dart';
import 'support/app_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/Cart.dart';
import 'package:shop_app/models/Product.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/details/details_screen.dart';
import 'package:shop_app/theme.dart';
import 'widget_test.dart' show FixtureCatalog;

void main() {
  setUpAll(() async {
    await loadAppFonts();
  });
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1440, 900)
  ]) {
    testWidgets(
        'Rental widgets render and update in browser-compatible test at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = GlobalState(
          initialProducts: demoProducts, productApiService: FixtureCatalog())
        ..setSessionUser(const AuthUser(
            id: 71,
            name: 'Pengujian',
            email: 'test@example.test',
            phone: '081234567890'));
      addTearDown(state.dispose);
      final source = demoProducts.first;
      final fixture = Product(
          id: source.id,
          images: const [],
          colors: source.colors,
          title: source.title,
          price: source.price,
          description: source.description,
          stock: source.stock,
          category: source.category);
      state.updateProduct(fixture);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: state,
          child: Builder(
              builder: (context) => MaterialApp(
                    navigatorKey: navigator,
                    theme: AppTheme.lightTheme(context),
                    home: const CartScreen(),
                    routes: {
                      DetailsScreen.routeName: (_) => const DetailsScreen()
                    },
                  ))));
      await tester.pumpAndSettle();
      expect(find.text('Keranjangmu masih kosong'), findsOneWidget);
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
      state.addToCart(
          product: fixture,
          quantity: 2,
          startDate: start,
          endDate: start.add(const Duration(days: 2)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('Tambah jumlah'));
      await tester.tap(find.byTooltip('Tambah jumlah'));
      await tester.pumpAndSettle();
      expect(find.text('Subtotal Rp675.000'), findsOneWidget);
      await tester.ensureVisible(find.text('DP 50%'));
      await tester.tap(find.text('DP 50%'));
      await tester.pumpAndSettle();
      expect(find.text('3 unit × 3 hari × Rp75.000'), findsOneWidget);
      expect(find.text('Rp337.500'), findsWidgets);
      expect(state.orders, isEmpty);
      navigator.currentState!.pushNamed(DetailsScreen.routeName,
          arguments: ProductDetailsArguments(product: fixture));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Tambah ke keranjang'));
      expect(
          Theme.of(tester.element(find.text('Tambah ke keranjang')))
              .textTheme
              .bodyMedium!
              .fontFamily,
          'Raleway');
      expect(
          Theme.of(tester.element(find.text('Tambah ke keranjang')))
              .textTheme
              .headlineMedium!
              .fontFamily,
          'Lato');
      final price = tester
          .widget<RichText>(find
              .byWidgetPredicate((widget) =>
                  widget is RichText &&
                  widget.text.toPlainText().contains('Rp'))
              .first)
          .text;
      expect(
          price
              .getSpanForPosition(
                  TextPosition(offset: price.toPlainText().indexOf('Rp') + 1))!
              .style!
              .fontFamily,
          'Montserrat');
      expect(tester.takeException(), isNull);
    });
  }
}
