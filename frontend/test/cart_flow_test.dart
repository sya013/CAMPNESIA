import 'package:flutter/material.dart';

import 'support/app_fonts.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/helper/display_format.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/cart/components/cart_card.dart';
import 'package:shop_app/screens/details/details_screen.dart';
import 'package:shop_app/screens/details/components/product_images.dart';

import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

Future<void> selectDate(
  WidgetTester tester,
  String key,
  DateTime date, {
  bool settle = true,
}) async {
  await tapVisible(tester, find.byKey(Key(key)));
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  final locale = MaterialLocalizations.of(
    tester.element(find.byType(DatePickerDialog)),
  );
  await tester.enterText(
    find.byType(TextFormField),
    locale.formatCompactDate(date),
  );
  await tester.tap(find.text('Pilih'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('Gallery thumbnails select the requested product image', (
    tester,
  ) async {
    final product = Product(
      id: 77,
      title: 'Tenda dua foto',
      description: 'Peralatan pengujian',
      price: 75000,
      stock: 2,
      category: 'Tenda',
      colors: const [],
      images: const [
        'https://example.test/one.jpg',
        'https://example.test/two.jpg',
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ProductImages(product: product)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Pilih foto 2'));
    final image =
        tester.widget<Image>(find.byType(Image).first).image as NetworkImage;
    expect(image.url, product.images[1]);
    expect(tester.takeException(), isNull);
  });

  setUpAll(() async {
    await loadAppFonts();
  });

  testWidgets(
    'Catalog to detail carries quantity and dates; cart and checkout stay synchronized',
    (tester) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth);
      final context = tester.element(find.byType(Navigator).first);
      final state = context.read<GlobalState>();
      Navigator.pushNamed(context, CartScreen.routeName);
      await tester.pumpAndSettle();
      expect(find.text('Keranjangmu masih kosong'), findsOneWidget);
      await tapVisible(tester, find.text('Pilih alat'));
      await tapVisible(tester, find.text(demoProducts.first.title));
      expect(find.byType(DetailsScreen), findsOneWidget);
      expect(find.text(demoProducts.first.title), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Masukkan Keranjang'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Pilih tanggal dulu'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Pesan Langsung'),
            )
            .onPressed,
        isNull,
      );
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
      final end = start.add(const Duration(days: 2));
      await selectDate(tester, 'start-date', start);
      await selectDate(tester, 'end-date', end);
      await tapVisible(tester, find.byTooltip('Tambah jumlah'));
      expect(find.text('Rp450.000'), findsOneWidget);
      await tapVisible(tester, find.text('Masukkan Keranjang'));
      expect(state.carts.single.product.id, 1);
      expect(state.carts.single.numOfItem, 2);
      expect(state.carts.single.startDate, start);
      expect(state.carts.single.endDate, end);
      expect(find.byType(DetailsScreen), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Keranjang sewa'));
      expect(find.text('Subtotal Rp450.000'), findsOneWidget);
      state.addToCart(
        product: demoProducts[1],
        quantity: 1,
        startDate: start,
        endDate: end.add(const Duration(days: 1)),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Tambah jumlah').first);
      expect(state.cartTotal, 855000);
      expect(find.text(dateRange(start, end)), findsOneWidget);
      expect(find.text('3 unit × 3 hari × Rp75.000'), findsOneWidget);
      expect(find.text('1 unit × 4 hari × Rp45.000'), findsOneWidget);
      expect(state.cartTotal, 855000);
      await tapVisible(tester, find.text('DP 50%'));
      expect(find.byKey(const Key('checkout-due-now')), findsOneWidget);
      expect(state.minimumDp, 427500);
      expect(state.orders, isEmpty);
      await tapVisible(tester, find.text('Hapus alat').last);
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(state.carts.single.product.id, 1);
      await tapVisible(tester, find.text('Ubah periode'));
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      final locale = MaterialLocalizations.of(
        tester.element(find.byType(DateRangePickerDialog)),
      );
      await tester.enterText(
        find.byType(TextField).at(0),
        locale.formatCompactDate(start),
      );
      final newEnd = end.add(const Duration(days: 1));
      await tester.enterText(
        find.byType(TextField).at(1),
        locale.formatCompactDate(newEnd),
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(state.carts.single.endDate, newEnd);
      expect(state.cartTotal, 900000);
      final navigator = Navigator.of(tester.element(find.byType(CartScreen)));
      navigator.pop();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Keranjang sewa'));
      expect(find.byType(CartScreen), findsOneWidget);
      expect(state.carts.single.numOfItem, 3);
      expect(find.text(demoProducts[1].title), findsNothing);
      await tapVisible(tester, find.text('Hapus alat'));
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjangmu masih kosong'), findsOneWidget);
      expect(find.text('Periksa rincian biaya'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 600),
    const Size(1440, 900),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Detail, cart and checkout fit $size at text scale $scale', (
        tester,
      ) async {
        final auth = await testAuth();
        await auth.signIn(DemoAccount.email, DemoAccount.password);
        addTearDown(auth.dispose);
        await pumpApp(tester, auth: auth, size: size, textScale: scale);
        final context = tester.element(find.byType(Navigator).first);
        final state = context.read<GlobalState>();
        Navigator.pushNamed(
          context,
          DetailsScreen.routeName,
          arguments: ProductDetailsArguments(product: demoProducts.first),
        );
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Masukkan Keranjang'));
        expect(tester.takeException(), isNull);
        final start = Cart.dateOnly(DateTime.now())
            .add(const Duration(days: 4));
        state.addToCart(
          product: demoProducts.first,
          quantity: 2,
          startDate: start,
          endDate: start.add(const Duration(days: 2)),
        );
        Navigator.pushNamed(
          tester.element(find.byType(DetailsScreen)),
          CartScreen.routeName,
        );
        await tester.pumpAndSettle();
        expect(find.byType(CartCard), findsOneWidget);
        await tapVisible(tester, find.text('DP 50%'));
        expect(find.byKey(const Key('checkout-due-now')), findsOneWidget);
        expect(find.byKey(const Key('checkout-remaining')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
