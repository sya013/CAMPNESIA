import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/helper/display_format.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/Cart.dart';
import 'package:shop_app/models/Product.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/cart/components/cart_card.dart';
import 'package:shop_app/screens/details/details_screen.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';

import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

Future<void> selectDate(WidgetTester tester, String key, DateTime date) async {
  await tapVisible(tester, find.byKey(Key(key)));
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  await tester.enterText(
      find.byType(TextFormField), '${date.month}/${date.day}/${date.year}');
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader('Plus Jakarta Sans')
          ..addFont(rootBundle
              .load('assets/fonts/plus_jakarta_sans/PlusJakartaSans.ttf')))
        .load();
  });

  testWidgets(
      'Catalog to detail carries quantity and dates; cart and checkout stay synchronized',
      (tester) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth);
    final context =
        tester.element(find.byType(ProfileScreen, skipOffstage: false));
    final state = context.read<GlobalState>();
    Navigator.pushNamed(context, CartScreen.routeName);
    await tester.pumpAndSettle();
    expect(find.text('Keranjangmu masih kosong'), findsOneWidget);
    await tapVisible(tester, find.text('Jelajahi katalog'));
    await tapVisible(tester, find.text(demoProducts.first.title));
    expect(find.byType(DetailsScreen), findsOneWidget);
    expect(find.text(demoProducts.first.title), findsOneWidget);
    await tapVisible(tester, find.text('Tambah ke Keranjang'));
    expect(
        find.text('Pilih tanggal mulai dan tanggal kembali.'), findsOneWidget);
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
    final end = start.add(const Duration(days: 2));
    await selectDate(tester, 'start-date', start);
    await selectDate(tester, 'end-date', end);
    await tapVisible(tester, find.byTooltip('Tambah jumlah'));
    expect(find.text('Estimasi Rp300.000'), findsOneWidget);
    await tapVisible(tester, find.text('Tambah ke Keranjang'));
    expect(state.carts.single.product.id, 1);
    expect(state.carts.single.numOfItem, 2);
    expect(state.carts.single.startDate, start);
    expect(state.carts.single.endDate, end);
    expect(find.text('Subtotal Rp300.000'), findsOneWidget);
    state.addToCart(
        product: demoProducts[1],
        quantity: 1,
        startDate: start,
        endDate: end.add(const Duration(days: 1)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Tambah jumlah').first);
    expect(state.cartTotal, 585000);
    await tapVisible(tester, find.text('Lihat rincian checkout'));
    expect(find.text('Rincian checkout'), findsOneWidget);
    expect(find.text('Mulai: ${shortDate(start)}'), findsNWidgets(2));
    expect(find.text('3 unit × 2 hari × Rp75.000 / hari'), findsOneWidget);
    expect(find.text('1 unit × 3 hari × Rp45.000 / hari'), findsOneWidget);
    expect(find.text('Rp585.000').last, findsOneWidget);
    expect(find.text('Rp292.500').last, findsOneWidget);
    expect(
        find.text(
            'Periksa periode dan biaya sebelum mengajukan sewa.'),
        findsOneWidget);
    expect(state.orders, isEmpty);
    await tapVisible(tester, find.text('Kembali ke keranjang'));
    await tapVisible(tester, find.text('Hapus alat').last);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(state.carts.single.product.id, 1);
    await tapVisible(tester, find.text('Ubah periode'));
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0),
        '${start.month}/${start.day}/${start.year}');
    final newEnd = end.add(const Duration(days: 1));
    await tester.enterText(find.byType(TextField).at(1),
        '${newEnd.month}/${newEnd.day}/${newEnd.year}');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(state.carts.single.endDate, newEnd);
    expect(state.cartTotal, 675000);
    final navigator = Navigator.of(tester.element(find.byType(CartScreen)));
    navigator.pop();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lihat keranjang'));
    expect(state.carts.single.numOfItem, 3);
    expect(find.text(demoProducts[1].title), findsNothing);
    await tapVisible(tester, find.text('Hapus alat'));
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjangmu masih kosong'), findsOneWidget);
    expect(find.text('Lihat rincian checkout'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 600),
    const Size(1440, 900)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Detail, cart and checkout fit $size at text scale $scale',
          (tester) async {
        final auth = await testAuth();
        await auth.signIn(DemoAccount.email, DemoAccount.password);
        addTearDown(auth.dispose);
        await pumpApp(tester, auth: auth, size: size, textScale: scale);
        final context =
            tester.element(find.byType(ProfileScreen, skipOffstage: false));
        final state = context.read<GlobalState>();
        Navigator.pushNamed(context, DetailsScreen.routeName,
            arguments: ProductDetailsArguments(product: demoProducts.first));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Tambah ke Keranjang'));
        expect(tester.takeException(), isNull);
        final start =
            Cart.dateOnly(DateTime.now()).add(const Duration(days: 4));
        state.addToCart(
            product: demoProducts.first,
            quantity: 2,
            startDate: start,
            endDate: start.add(const Duration(days: 2)));
        Navigator.pushNamed(
            tester.element(find.byType(DetailsScreen)), CartScreen.routeName);
        await tester.pumpAndSettle();
        expect(find.byType(CartCard), findsOneWidget);
        await tapVisible(tester, find.text('Lihat rincian checkout'));
        expect(find.text('Rincian checkout'), findsOneWidget);
        await tapVisible(tester, find.text('Kembali ke keranjang'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
