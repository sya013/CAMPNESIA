import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/Order.dart';
import 'package:shop_app/models/Product.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';

import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

void main() {
  setUpAll(() async {
    await (FontLoader('Plus Jakarta Sans')
          ..addFont(rootBundle
              .load('assets/fonts/plus_jakarta_sans/PlusJakartaSans.ttf'))
          ..addFont(rootBundle
              .load('assets/fonts/plus_jakarta_sans/PlusJakartaSans.ttf')))
        .load();
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 600),
    const Size(1440, 900),
    const Size(1920, 1080),
  ]) {
    testWidgets('Shop pages fit $size and use real catalog/order tabs',
        (tester) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth, size: size);
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.notifications_outlined), findsNothing);
      expect(find.text('Special for you'), findsNothing);
      await tapVisible(tester, find.text('Katalog'));
      expect(find.text('Katalog peralatan'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tenda'));
      final cards =
          tester.widgetList<ProductCard>(find.byType(ProductCard)).toList();
      expect(cards.length, 1);
      expect(cards.single.product.category, 'Tenda');
      await tapVisible(tester, find.text('Pesanan'));
      expect(find.text('Belum ada pesanan'), findsOneWidget);
      await tapVisible(tester, find.text('Jelajahi katalog'));
      expect(find.text('Katalog peralatan'), findsOneWidget);
      await tapVisible(tester, find.text('Profil'));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text(DemoAccount.email), findsOneWidget);
      expect(find.text('Ubah Profil'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Catalog search, reset and sorting are functional',
      (tester) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, size: const Size(1440, 900));
    await tapVisible(tester, find.text('Katalog'));
    await tester.enterText(find.byType(TextField), 'tidak-ada-alat-ini');
    await tester.pumpAndSettle();
    expect(find.text('Belum ada peralatan yang sesuai'), findsOneWidget);
    await tapVisible(tester, find.text('Reset filter'));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
    await tapVisible(tester, find.byType(DropdownButton<String>));
    await tapVisible(tester, find.text('Harga terendah').last);
    expect(
        tester
            .widgetList<ProductCard>(find.byType(ProductCard))
            .first
            .product
            .price,
        25000);
    await tester.enterText(find.byType(TextField), 'Carrier');
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.text('Rp45.000'), findsOneWidget);
  });

  testWidgets('Orders show exact status, scoped data and working details',
      (tester) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth);
    final state = tester
        .element(find.byType(ProfileScreen, skipOffstage: false))
        .read<GlobalState>();
    state.addOrder(Order(
        id: 'TEST-ORDER-001',
        userId: 1,
        items: [OrderItem.fromProduct(demoProducts.first)],
        pickupAt: DateTime(2026, 11, 10, 8),
        returnDate: DateTime(2026, 11, 12),
        totalRent: 150000,
        dpAmount: 75000,
        status: OrderStatus.pending,
        createdAt: DateTime(2026, 11, 4)));
    state.addOrder(Order(
        id: 'PRIVATE-OTHER-USER',
        userId: 999,
        items: const [],
        pickupAt: DateTime(2026, 11, 10),
        returnDate: DateTime(2026, 11, 12),
        totalRent: 1,
        dpAmount: 1,
        createdAt: DateTime(2026, 11, 4)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Pesanan'));
    expect(find.text(OrderStatus.pending), findsOneWidget);
    expect(find.textContaining('PRIVATE-OTHER-USER'), findsNothing);
    await tapVisible(tester, find.text('Lihat rincian'));
    expect(find.text('Nomor pesanan: TEST-ORDER-001'), findsOneWidget);
    expect(find.text('Minimum DP (50%)'), findsOneWidget);
    expect(find.text('Pembayaran DP terverifikasi'), findsOneWidget);
    await tapVisible(tester, find.text('Tutup rincian'));
    expect(find.text('Rincian pesanan'), findsNothing);
  });

  testWidgets('Small viewport and large text keep shop controls reachable',
      (tester) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, size: const Size(320, 568), textScale: 2);
    await tapVisible(tester, find.text('Katalog'));
    await tapVisible(tester, find.text('Pesanan'));
    await tapVisible(tester, find.text('Profil'));
    await tapVisible(tester, find.text('Panduan dan ketentuan'));
    expect(find.text('Panduan penyewaan'), findsOneWidget);
    await tapVisible(tester, find.text('Mengerti'));
    expect(tester.takeException(), isNull);
  });
}
