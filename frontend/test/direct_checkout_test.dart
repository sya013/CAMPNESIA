import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/rental_repository.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/cart/direct_checkout_screen.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';

import 'support/app_fonts.dart';

class DirectRentals implements RentalRepository {
  final submissions = <List<Cart>>[];
  final keys = <String>[];
  final paymentOptions = <bool>[];
  Completer<Order>? pending;
  bool fail = false;

  @override
  Future<List<Order>> loadOrders() async => [];

  @override
  Future<Order> submitOrder(
    List<Cart> items,
    String requestKey, {
    bool fullPayment = true,
  }) async {
    submissions.add(List.of(items));
    keys.add(requestKey);
    paymentOptions.add(fullPayment);
    if (fail) throw const AuthFailure('Jaringan terputus.');
    if (pending != null) return pending!.future;
    return Order(
      id: 'direct-order',
      userId: 1,
      items: items
          .map(
            (item) =>
                OrderItem.fromProduct(item.product, quantity: item.numOfItem),
          )
          .toList(),
      pickupAt: items.first.startDate,
      returnDate: items.first.endDate,
      totalRent: items.fold(0, (sum, item) => sum + item.subtotal),
      dpAmount: 0,
      createdAt: DateTime.now(),
    );
  }
}

const user = AuthUser(
  id: 1,
  name: 'Ayu',
  email: 'ayu@example.test',
  phone: '081234567890',
);

void main() {
  setUpAll(loadAppFonts);

  Cart selection() {
    final date = Cart.dateOnly(DateTime.now()).add(const Duration(days: 2));
    return Cart(
      product: demoProducts.first,
      numOfItem: 1,
      startDate: date,
      endDate: date,
    );
  }

  GlobalState createState(DirectRentals repo) {
    final state = GlobalState(
      rentalRepository: repo,
      initialProducts: demoProducts,
    )..setSessionUser(user);
    addTearDown(state.dispose);
    final item = selection();
    state.addToCart(
      product: item.product,
      quantity: item.product.stock,
      startDate: item.startDate,
      endDate: item.endDate,
    );
    state.setFullPayment(false);
    return state;
  }

  test(
    'Direct checkout submits only its selection and preserves the full cart',
    () async {
      final repo = DirectRentals();
      final state = createState(repo);
      await Future<void>.delayed(Duration.zero);
      final before = state.carts.single;
      final order = await state.submitDirectOrder(
        selection(),
        GlobalState.newOrderRequestKey(),
      );

      expect(repo.submissions.single.single.numOfItem, 1);
      expect(repo.paymentOptions.single, true);
      expect(state.carts.single, same(before));
      expect(state.fullPayment, false);
      expect(state.orders.single.id, order.id);
    },
  );

  test(
    'Package checkout submits every component and preserves the cart',
    () async {
      final repo = DirectRentals();
      final state = createState(repo);
      await Future<void>.delayed(Duration.zero);
      final first = selection();
      final second = Cart(
        product: demoProducts.firstWhere(
          (product) => product.id != first.product.id && product.stock > 0,
        ),
        numOfItem: 1,
        startDate: first.startDate,
        endDate: first.endDate,
      );
      final before = List.of(state.carts);
      final order = await state.submitDirectItems(
        [first, second],
        GlobalState.newOrderRequestKey(),
        fullPayment: false,
      );
      expect(repo.submissions.single.map((item) => item.product.id), [
        first.product.id,
        second.product.id,
      ]);
      expect(repo.paymentOptions.single, isFalse);
      expect(order.totalRent, first.subtotal + second.subtotal);
      expect(state.carts, before);
    },
  );

  testWidgets('Creating an order opens details with a banner and no success popup', (tester) async {
    final repo = DirectRentals();
    final state = createState(repo);
    final before = List.of(state.carts);
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(home: DirectCheckoutScreen(item: selection())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat Pesanan'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderDetailScreen), findsOneWidget);
    expect(find.text('Pesanan dicatat, silakan transfer'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(repo.submissions, hasLength(1));
    expect(state.carts, before);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Retry keeps the same request and leaves the cart intact', (
    tester,
  ) async {
    final repo = DirectRentals()..fail = true;
    final state = createState(repo);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: DirectCheckoutScreen(item: selection())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Buat Pesanan'));
    await tester.tap(find.text('Buat Pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Jaringan terputus.'), findsOneWidget);
    await tester.tap(find.text('Buat Pesanan'));
    await tester.pumpAndSettle();
    expect(repo.keys, hasLength(2));
    expect(repo.keys[0], repo.keys[1]);
    expect(state.carts.single.numOfItem, demoProducts.first.stock);
    expect(state.orders, isEmpty);
    expect(tester.takeException(), isNull);
  });

  test(
    'A response after logout cannot attach an order to the next session',
    () async {
      final repo = DirectRentals()..pending = Completer<Order>();
      final state = createState(repo);
      await Future<void>.delayed(Duration.zero);
      final sending = state.submitDirectOrder(
        selection(),
        GlobalState.newOrderRequestKey(),
      );
      final rejected = expectLater(sending, throwsA(isA<AuthFailure>()));
      state.setSessionUser(null);
      repo.pending!.complete(
        Order(
          id: 'old-session',
          userId: 1,
          items: const [],
          pickupAt: DateTime.now(),
          returnDate: DateTime.now(),
          totalRent: 75000,
          dpAmount: 0,
          createdAt: DateTime.now(),
        ),
      );
      await rejected;
      expect(state.orders, isEmpty);
    },
  );
}
