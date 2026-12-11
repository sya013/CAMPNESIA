import 'package:flutter/material.dart';

import 'support/app_fonts.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';
import 'package:shop_app/screens/init_screen.dart';
import 'package:shop_app/screens/home/components/home_header.dart';
import 'package:shop_app/screens/home/home_screen.dart';
import 'package:shop_app/screens/home/components/categories.dart';
import 'package:shop_app/screens/home/components/search_field.dart';
import 'package:shop_app/screens/home/components/search_results.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';

import 'support/auth_test_support.dart';
import 'widget_test.dart' show pumpApp, tapVisible;

void main() {
  testWidgets(
    'Wide browser keeps the reference phone layout and featured cards open details',
    (tester) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth, size: const Size(1440, 900));
      final home = tester.element(find.byType(HomeScreen));
      expect(MediaQuery.sizeOf(home).width, 430);
      expect(find.byType(ProfileScreen, skipOffstage: false), findsNothing);
      await tapVisible(tester, find.byType(ProductCard).first);
      expect(find.text('Periode sewa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  setUpAll(() async {
    await loadAppFonts();
  });

  testWidgets(
    'Home search stays compact without filter rows and keeps catalog filters separate',
    (tester) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth, size: const Size(320, 568));
      final field = find.descendant(
        of: find.byType(HomeHeader),
        matching: find.byType(TextField),
      );
      expect(
        tester.widget<TextField>(field).decoration!.hintText,
        'Cari perlengkapan camping…',
      );
      expect(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(Categories),
        ),
        findsNothing,
      );
      for (final label in ['Semua', 'Destinasi', 'Perlengkapan', 'Artikel']) {
        expect(
          find.descendant(
            of: find.byType(HomeScreen),
            matching: find.widgetWithText(ChoiceChip, label),
          ),
          findsNothing,
        );
      }
      expect(tester.getSize(field).height, inInclusiveRange(48, 52));
      final state = tester.element(field).read<GlobalState>();
      await tester.enterText(field, 'Carrier');
      await tester.pumpAndSettle();
      expect(state.searchQuery, isEmpty);
      expect(
        tester.widget<SearchResults>(find.byType(SearchResults)).query,
        'Carrier',
      );
      final results = tester.widgetList<ProductCard>(
        find.descendant(
          of: find.byType(SearchResults),
          matching: find.byType(ProductCard),
        ),
      );
      expect(results, isNotEmpty);
      expect(
        results,
        everyElement(
          isA<ProductCard>().having(
            (card) => card.product.title.toLowerCase(),
            'title',
            contains('carrier'),
          ),
        ),
      );
      expect(tester.getSize(field).height, inInclusiveRange(48, 52));
      await tapVisible(tester, find.byTooltip('Hapus pencarian'));
      expect(state.searchQuery, isEmpty);
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.byType(SearchResults), findsNothing);
      state.setSearchQuery('Tenda');
      state.setSelectedCategory('Tenda');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(find.text('Produk paling banyak disewa'), findsOneWidget);
      expect(
        tester
            .widgetList<ProductCard>(find.byType(ProductCard))
            .any((card) => card.product.category != 'Tenda'),
        isTrue,
      );
      state.setSelectedCategory('Semua');
      await tester.enterText(field, 'Tenda');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, 'Tenda');
      await tester.tap(field);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        tester.widget<SearchResults>(find.byType(SearchResults)).query,
        'Tenda',
      );
      expect(find.text('Katalog peralatan'), findsNothing);
      await tapVisible(tester, find.byTooltip('Katalog'));
      expect(find.text('Katalog peralatan'), findsOneWidget);
      final catalogField = find.descendant(
        of: find.byType(SearchField),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(catalogField).controller!.text, 'Tenda');
      expect(
        tester.widgetList<ProductCard>(find.byType(ProductCard)),
        everyElement(
          isA<ProductCard>().having(
            (card) => card.product.title.toLowerCase(),
            'title',
            contains('tenda'),
          ),
        ),
      );
      await tapVisible(tester, find.byTooltip('Beranda'));
      await tapVisible(tester, find.byTooltip('Keranjang sewa'));
      expect(find.byType(CartScreen), findsOneWidget);
      await tapVisible(tester, find.byType(BackButton));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Profil saya'));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 600),
    const Size(1440, 900),
    const Size(1920, 1080),
  ]) {
    testWidgets('Shop pages fit $size and use real catalog/order tabs', (
      tester,
    ) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth, size: size);
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.notifications_outlined), findsNothing);
      expect(find.text('Special for you'), findsNothing);
      await tapVisible(tester, find.byTooltip('Katalog'));
      expect(find.text('Katalog peralatan'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Filter peralatan'));
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Tenda'));
      await tapVisible(tester, find.text('Tampilkan alat'));
      final cards = tester
          .widgetList<ProductCard>(find.byType(ProductCard))
          .toList();
      expect(cards.length, 1);
      expect(cards.single.product.category, 'Tenda');
      await tapVisible(tester, find.byTooltip('Pesanan'));
      expect(find.text('Belum ada pesanan'), findsOneWidget);
      await tapVisible(tester, find.text('Pilih alat'));
      expect(find.text('Katalog peralatan'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Profil'));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text(DemoAccount.email), findsOneWidget);
      expect(find.text('Ubah profil'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Catalog search, reset and sorting are functional', (
    tester,
  ) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, size: const Size(1440, 900));
    await tapVisible(tester, find.byTooltip('Katalog'));
    await tester.enterText(find.byType(TextField), 'tidak-ada-alat-ini');
    await tester.pumpAndSettle();
    expect(find.text('Belum ada peralatan yang sesuai'), findsOneWidget);
    await tapVisible(tester, find.text('Hapus filter'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    await tapVisible(tester, find.byTooltip('Filter peralatan'));
    await tapVisible(tester, find.byType(DropdownButton<String>));
    await tapVisible(tester, find.text('Harga terendah').last);
    await tapVisible(tester, find.text('Tampilkan alat'));
    expect(
      tester
          .widgetList<ProductCard>(find.byType(ProductCard))
          .first
          .product
          .price,
      25000,
    );
    await tester.enterText(find.byType(TextField), 'Carrier');
    await tester.pumpAndSettle();
    expect(find.byType(ProductCard), findsOneWidget);
    expect(find.text('Rp45.000'), findsOneWidget);
  });

  testWidgets('Orders show exact status, scoped data and working details', (
    tester,
  ) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth);
    final state = tester.element(find.byType(InitScreen)).read<GlobalState>();
    state.addOrder(
      Order(
        id: 'TEST-ORDER-001',
        userId: 1,
        items: [OrderItem.fromProduct(demoProducts.first)],
        pickupAt: DateTime(2026, 11, 10, 8),
        returnDate: DateTime(2026, 11, 12),
        totalRent: 150000,
        dpAmount: 75000,
        status: OrderStatus.pending,
        createdAt: DateTime(2026, 11, 4),
      ),
    );
    state.addOrder(
      Order(
        id: 'PRIVATE-OTHER-USER',
        userId: 999,
        items: const [],
        pickupAt: DateTime(2026, 11, 10),
        returnDate: DateTime(2026, 11, 12),
        totalRent: 1,
        dpAmount: 1,
        createdAt: DateTime(2026, 11, 4),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Pesanan'));
    expect(find.text(OrderStatus.pending), findsOneWidget);
    expect(find.textContaining('PRIVATE-OTHER-USER'), findsNothing);
    await tapVisible(tester, find.text('Lihat rincian'));
    expect(find.text('TEST-ORDER-001'), findsOneWidget);
    expect(find.text('Sisa tagihan'), findsOneWidget);
    expect(find.text('Pembayaran diterima'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rincian pesanan'), findsNothing);
  });

  testWidgets('Small viewport and large text keep shop controls reachable', (
    tester,
  ) async {
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, size: const Size(320, 568), textScale: 2);
    await tapVisible(tester, find.byTooltip('Katalog'));
    await tapVisible(tester, find.byTooltip('Pesanan'));
    await tapVisible(tester, find.byTooltip('Profil'));
    await tapVisible(tester, find.text('Panduan dan ketentuan'));
    expect(find.text('Panduan penyewaan'), findsOneWidget);
    await tapVisible(tester, find.text('Mengerti'));
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('Long order number and status fit 320px at text scale $scale', (
      tester,
    ) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(
        tester,
        auth: auth,
        size: const Size(320, 568),
        textScale: scale,
      );
      final state = tester.element(find.byType(InitScreen)).read<GlobalState>();
      state.addOrder(
        Order(
          id: 'CMP-20261111-ABCDE',
          userId: 1,
          items: [OrderItem.fromProduct(demoProducts.first)],
          pickupAt: DateTime(2026, 12, 1),
          returnDate: DateTime(2026, 12, 3),
          totalRent: 225000,
          dpAmount: 0,
          status: OrderStatus.pending,
          createdAt: DateTime(2026, 11, 11),
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Pesanan'));
      expect(find.text('CMP-20261111-ABCDE'), findsOneWidget);
      await tester.ensureVisible(find.text(OrderStatus.pending));
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Lihat rincian'));
      expect(find.text('CMP-20261111-ABCDE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
