import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product_availability.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/details/details_screen.dart';
import 'package:shop_app/screens/home/components/equipment_checklist.dart';
import 'package:shop_app/screens/home/home_screen.dart';

import 'cart_flow_test.dart' show selectDate;
import 'destination_recommendations_test.dart'
    show equipment, pumpRecommendations;
import 'support/app_fonts.dart';
import 'widget_test.dart' show tapVisible;

class ChecklistCatalog extends ProductApiService {
  final limits = <int, int>{};
  Completer<ProductAvailability>? pending;
  int checks = 0;
  @override
  Future<ProductAvailability> fetchAvailability(
      int productId, DateTime start, DateTime end) async {
    checks++;
    if (pending != null) return pending!.future;
    final minimum = limits[productId] ?? 4;
    return ProductAvailability(
      productId: productId,
      start: start,
      end: end,
      minimum: minimum,
      days: {
        for (var day = start;
            !day.isAfter(end);
            day = DateTime(day.year, day.month, day.day + 1))
          day: minimum,
      },
    );
  }
}

const testUser = AuthUser(
    id: 1,
    name: 'Penguji',
    email: 'tester@example.test',
    phone: '081234567890');

Future<void> openSelection(WidgetTester tester, GlobalState state,
    {double textScale = 1}) async {
  await pumpRecommendations(tester, state,
      textScale: textScale,
      home: const HomeScreen(showEquipmentSelection: true),
      routes: {
        CartScreen.routeName: (_) => const CartScreen(),
      });
  final entry = find.text('Pilih perlengkapan');
  expect(tester.getTopLeft(entry).dy,
      greaterThan(tester.getBottomLeft(find.text('Gunung')).dy));
  await tapVisible(tester, entry);
  expect(find.byType(EquipmentChecklist), findsOneWidget);
}

Future<void> choosePeriod(
    WidgetTester tester, DateTime start, DateTime end) async {
  await selectDate(tester, 'checklist-start-date', start);
  await selectDate(tester, 'checklist-end-date', end);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
      'Select, filter, adjust inline quantities and add all with shared dates',
      (tester) async {
    final state = GlobalState(
      productApiService: ChecklistCatalog(),
      initialProducts: [
        equipment(1, 'Headlamp', ['gunung'], category: 'Penerangan'),
        equipment(2, 'Sleeping Bag', ['gunung']),
        equipment(3, 'Kursi pantai', ['pantai'], category: 'Alat Piknik'),
        equipment(4, 'Gelas tanpa rekomendasi', [], category: 'Alat Masak'),
        equipment(5, 'Stok kosong', [], stock: 0),
      ],
    )..setSessionUser(testUser);
    addTearDown(state.dispose);
    await openSelection(tester, state);
    expect(find.byType(CheckboxListTile), findsNWidgets(5));
    expect(find.text('Gelas tanpa rekomendasi'), findsOneWidget);
    expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const ValueKey('checklist-5')))
            .onChanged,
        isNull);
    await tapVisible(tester, find.byKey(const ValueKey('checklist-1')));
    await tapVisible(tester, find.byKey(const ValueKey('checklist-3')));
    expect(find.text('2 barang dipilih'), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('decrease-1')))
            .onPressed,
        isNull);
    await tapVisible(tester, find.byKey(const ValueKey('increase-3')));
    expect(tester.widget<Text>(find.byKey(const ValueKey('quantity-3'))).data,
        '2');
    expect(find.text('Atur jumlah sewa'), findsNothing);
    expect(state.carts, isEmpty);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('checklist-add-cart')))
            .onPressed,
        isNull);
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 3));
    final end = start.add(const Duration(days: 1));
    await choosePeriod(tester, start, end);

    await tester.ensureVisible(find.byKey(const Key('checklist-search')));
    await tester.enterText(
        find.byKey(const Key('checklist-search')), 'tidak ditemukan');
    await tester.pumpAndSettle();
    expect(find.text('Perlengkapan belum ditemukan'), findsOneWidget);
    expect(find.text('2 barang dipilih'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('checklist-search')), '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapVisible(
        tester, find.byKey(const ValueKey('checklist-category-Semua')));
    await tester.tap(find.text('Alat Masak').last);
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.byKey(const ValueKey('checklist-4')), findsOneWidget);
    expect(find.text('2 barang dipilih'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('checklist-add-cart')));
    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.byType(DetailsScreen), findsNothing);
    expect(state.carts.map((item) => item.product.id), [1, 3]);
    expect(state.carts.map((item) => item.numOfItem), [1, 2]);
    expect(
        state.carts
            .every((item) => item.startDate == start && item.endDate == end),
        isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('0 barang dipilih'), findsOneWidget);
    expect(state.carts, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Inline controls fit large text and enforce catalog quantity limits',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final state = GlobalState(initialProducts: [
      equipment(1, 'Sleeping Bag Ultralight', [], stock: 2),
    ]);
    addTearDown(state.dispose);
    await openSelection(tester, state, textScale: 2);
    await tapVisible(tester, find.byKey(const ValueKey('checklist-1')));
    await tapVisible(tester, find.byKey(const ValueKey('increase-1')));
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('increase-1')))
            .onPressed,
        isNull);
    await tapVisible(tester, find.byKey(const ValueKey('decrease-1')));
    expect(tester.widget<Text>(find.byKey(const ValueKey('quantity-1'))).data,
        '1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Moving rental start beyond return clears the return date',
      (tester) async {
    final state = GlobalState(initialProducts: [equipment(1, 'Headlamp', [])]);
    addTearDown(state.dispose);
    await openSelection(tester, state);
    await tapVisible(tester, find.byKey(const ValueKey('checklist-1')));
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 3));
    final end = start.add(const Duration(days: 1));
    await choosePeriod(tester, start, end);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('checklist-add-cart')))
            .onPressed,
        isNotNull);
    await selectDate(
        tester, 'checklist-start-date', end.add(const Duration(days: 1)));
    expect(find.text('Tanggal kembali'), findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('checklist-add-cart')))
            .onPressed,
        isNull);
    expect(state.carts, isEmpty);
  });

  testWidgets(
      'Unavailable equipment prevents partial cart additions and can be retried',
      (tester) async {
    final api = ChecklistCatalog()..limits[2] = 0;
    final state = GlobalState(productApiService: api, initialProducts: [
      equipment(1, 'Headlamp', []),
      equipment(2, 'Sleeping Bag', []),
    ])
      ..setSessionUser(testUser);
    addTearDown(state.dispose);
    await openSelection(tester, state);
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 3));
    await choosePeriod(tester, start, start);
    await tapVisible(tester, find.byKey(const ValueKey('checklist-1')));
    await tapVisible(tester, find.byKey(const ValueKey('checklist-2')));
    await tapVisible(tester, find.byKey(const Key('checklist-add-cart')));
    expect(
        find.textContaining('Sleeping Bag: tersedia 0 unit'), findsOneWidget);
    expect(find.byType(EquipmentChecklist), findsOneWidget);
    expect(state.carts, isEmpty);
    api.limits[2] = 4;
    await tapVisible(tester, find.byKey(const Key('checklist-add-cart')));
    expect(state.carts, hasLength(2));
    expect(find.byType(CartScreen), findsOneWidget);
  });

  testWidgets('Stock check locks editing and prevents repeated submissions',
      (tester) async {
    final api = ChecklistCatalog()..pending = Completer<ProductAvailability>();
    final state = GlobalState(
        productApiService: api, initialProducts: [equipment(1, 'Headlamp', [])])
      ..setSessionUser(testUser);
    addTearDown(state.dispose);
    await openSelection(tester, state);
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 3));
    await choosePeriod(tester, start, start);
    await tapVisible(tester, find.byKey(const ValueKey('checklist-1')));
    await tapVisible(tester, find.byKey(const Key('checklist-add-cart')));
    expect(find.text('Memeriksa stok...'), findsOneWidget);
    expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('increase-1')))
            .onPressed,
        isNull);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('checklist-add-cart')))
            .onPressed,
        isNull);
    expect(api.checks, 1);
    expect(state.carts, isEmpty);
    api.pending!.complete(ProductAvailability(
        productId: 1, start: start, end: start, minimum: 4, days: {start: 4}));
    await tester.pumpAndSettle();
    expect(state.carts.single.numOfItem, 1);
  });

  testWidgets('Availability includes quantities already in the local cart',
      (tester) async {
    final api = ChecklistCatalog()..limits[1] = 2;
    final state = GlobalState(
        productApiService: api, initialProducts: [equipment(1, 'Headlamp', [])])
      ..setSessionUser(testUser);
    addTearDown(state.dispose);
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 3));
    state.addToCart(
        product: state.products.single,
        quantity: 2,
        startDate: start,
        endDate: start);
    await openSelection(tester, state);
    await choosePeriod(tester, start, start);
    await tapVisible(tester, find.byKey(const ValueKey('checklist-1')));
    await tapVisible(tester, find.byKey(const Key('checklist-add-cart')));
    expect(find.textContaining('Headlamp: tersedia 0 unit'), findsOneWidget);
    expect(state.carts.single.numOfItem, 2);
  });
}
