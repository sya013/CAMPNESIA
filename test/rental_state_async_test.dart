import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/rental_repository.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/product.dart';

class DeferredRentals implements RentalRepository {
  final lists = <Completer<List<Order>>>[];
  final submission = Completer<Order>();
  @override
  Future<List<Order>> loadOrders() {
    final result = Completer<List<Order>>();
    lists.add(result);
    return result.future;
  }

  @override
  Future<Order> submitOrder(List<Cart> items, String requestKey,
          {bool fullPayment = true}) =>
      submission.future;
}

const firstUser = AuthUser(
    id: 1, name: 'Ayu', email: 'ayu@example.test', phone: '081234567890');
const secondUser = AuthUser(
    id: 2, name: 'Budi', email: 'budi@example.test', phone: '081234567891');
Order order() => Order(
    id: 'server-confirmed-request',
    userId: 1,
    items: [OrderItem.fromProduct(demoProducts.first)],
    pickupAt: DateTime.now(),
    returnDate: DateTime.now(),
    totalRent: 75000,
    dpAmount: 0,
    createdAt: DateTime.now());

void main() {
  test('A late server response cannot expose the previous account orders',
      () async {
    final repo = DeferredRentals();
    final state =
        GlobalState(rentalRepository: repo, initialProducts: demoProducts)
          ..setSessionUser(firstUser);
    addTearDown(state.dispose);
    await Future<void>.delayed(Duration.zero);
    state.setSessionUser(secondUser);
    await Future<void>.delayed(Duration.zero);
    repo.lists.first.complete([order()]);
    repo.lists.last.complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(state.userId, 2);
    expect(state.orders, isEmpty);
    expect(state.ordersLoading, isFalse);
  });

  test(
      'Double submit and edits are blocked while sending; old list cannot erase saved order',
      () async {
    final repo = DeferredRentals();
    final state =
        GlobalState(rentalRepository: repo, initialProducts: demoProducts)
          ..setSessionUser(firstUser);
    addTearDown(state.dispose);
    await Future<void>.delayed(Duration.zero);
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
    state.addToCart(
        product: demoProducts.first,
        quantity: 1,
        startDate: start,
        endDate: start);
    final sending = state.submitOrder();
    await expectLater(state.submitOrder(), throwsA(isA<AuthFailure>()));
    expect(() => state.updateCartQuantity(state.carts.single.id, 2),
        throwsStateError);
    repo.submission.complete(order());
    await sending;
    repo.lists.single.complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(state.orders.single.id, 'server-confirmed-request');
    expect(state.carts, isEmpty);
    expect(state.isSubmitting, isFalse);
    expect(state.ordersLoading, isFalse);
  });
}
