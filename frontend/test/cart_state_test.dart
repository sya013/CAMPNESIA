import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product.dart';

const user = AuthUser(
    id: 1, name: 'Ayu', email: 'ayu@example.com', phone: '081234567890');
const other = AuthUser(
    id: 2, name: 'Budi', email: 'budi@example.com', phone: '081234567891');

void main() {
  late GlobalState state;
  late DateTime start, end;
  setUp(() {
    state = GlobalState(initialProducts: demoProducts)..setSessionUser(user);
    start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
    end = start.add(const Duration(days: 2));
  });
  tearDown(() => state.dispose());

  void add(int index, {int quantity = 1, DateTime? from, DateTime? to}) =>
      state.addToCart(
          product: demoProducts[index],
          quantity: quantity,
          startDate: from ?? start,
          endDate: to ?? end);

  test(
      'New cart is empty; exact products, quantities, periods and totals survive reads',
      () {
    expect(state.carts, isEmpty);
    expect(state.cartTotal, 0);
    add(0, quantity: 2);
    add(1);
    expect(state.carts.map((c) => c.product.id), [1, 2]);
    expect(state.carts.first.numOfItem, 2);
    expect(state.carts.first.startDate, start);
    expect(state.carts.first.endDate, end);
    expect(state.cartTotal, 585000);
    expect(state.minimumDp, 292500);
    expect(() => state.carts.clear(), throwsUnsupportedError);
  });

  test(
      'Same product and calendar period merge, different periods stay separate',
      () {
    add(0);
    add(0, quantity: 2, from: start.add(const Duration(hours: 8)));
    expect(state.carts.single.numOfItem, 3);
    add(0,
        from: end.add(const Duration(days: 1)),
        to: end.add(const Duration(days: 3)));
    expect(state.carts.length, 2);
    expect(state.carts.map((c) => c.id).toSet().length, 2);
  });

  test('Quantity, dates and removing only one item update totals and notify',
      () {
    var notifications = 0;
    state.addListener(() => notifications++);
    add(0);
    add(1);
    final id = state.carts.first.id;
    state.updateCartQuantity(id, 3);
    expect(state.cartTotal, 810000);
    state.updateCartDates(id, start, end.add(const Duration(days: 1)));
    expect(state.cartTotal, 1035000);
    state.removeCartItem(state.carts.last.id);
    expect(state.carts.single.product.id, 1);
    expect(state.cartTotal, 900000);
    state.removeCartItem(state.carts.single.id);
    expect(state.carts, isEmpty);
    expect(state.minimumDp, 0);
    expect(notifications, 6);
  });

  test('Invalid dates/quantity and overlapping stock cannot mutate the cart',
      () {
    expect(() => add(0, quantity: 0), throwsArgumentError);
    expect(() => add(0, quantity: -1), throwsArgumentError);
    expect(() => add(0, quantity: 9), throwsArgumentError);
    expect(() => add(0, from: end, to: start), throwsArgumentError);
    expect(() => add(0, from: DateTime(2000), to: end), throwsArgumentError);
    expect(state.carts, isEmpty);
    add(0, quantity: 7);
    expect(() => add(0, quantity: 2), throwsArgumentError);
    expect(() => add(0, quantity: 2, from: start.add(const Duration(days: 1))),
        throwsArgumentError);
    expect(() => state.updateCartQuantity(state.carts.single.id, 0),
        throwsArgumentError);
    expect(state.carts.single.numOfItem, 7);
    add(0,
        quantity: 8,
        from: end.add(const Duration(days: 1)),
        to: end.add(const Duration(days: 2)));
    expect(state.carts.length, 2);
  });

  test('Editing periods merges a matching entry without losing quantities', () {
    add(0, quantity: 2);
    add(0,
        quantity: 3,
        from: end.add(const Duration(days: 2)),
        to: end.add(const Duration(days: 4)));
    state.updateCartDates(state.carts.last.id, start, end);
    expect(state.carts.single.numOfItem, 5);
    expect(state.cartTotal, 1125000);
  });

  test('Each item has its own duration; same-day rental is one day', () {
    add(0, quantity: 2, to: start);
    add(1, to: start.add(const Duration(days: 3)));
    expect(state.carts.map((c) => c.rentalDays), [1, 4]);
    expect(state.cartTotal, 330000);
    expect(
        Cart.durationDays(DateTime(2026, 3, 7, 23), DateTime(2026, 3, 10, 1)),
        4);
  });

  test('Integer price snapshot survives catalog changes; odd DP rounds up', () {
    final odd = Product(
        id: 77,
        images: const [],
        colors: const [],
        title: 'Tarif ganjil',
        price: 10001,
        description: '',
        stock: 5);
    state.addProduct(odd);
    state.addToCart(
        product: odd, quantity: 1, startDate: start, endDate: start);
    expect(state.cartTotal, 10001);
    expect(state.minimumDp, 5001);
    expect(state.remainingAfterMinimumDp, 5000);
    state.updateProduct(Product(
        id: 77,
        images: const [],
        colors: const [],
        title: odd.title,
        price: 20000,
        description: '',
        stock: 5));
    state.updateCartQuantity(state.carts.single.id, 2);
    expect(state.carts.single.dailyRate, 10001);
    expect(state.cartTotal, 20002);
  });

  test('Batch additions validate all items before changing the cart', () {
    add(0);
    var notifications = 0;
    state.addListener(() => notifications++);
    expect(
        () => state.addSelectionsToCart([
              Cart(
                  product: demoProducts[1],
                  numOfItem: 1,
                  startDate: start,
                  endDate: end),
              Cart(
                  product: demoProducts[0],
                  numOfItem: demoProducts[0].stock,
                  startDate: start,
                  endDate: end),
            ]),
        throwsArgumentError);
    expect(state.carts, hasLength(1));
    expect(state.carts.single.numOfItem, 1);
    expect(notifications, 0);
    state.addSelectionsToCart([
      Cart(
          product: demoProducts[1],
          numOfItem: 1,
          startDate: start,
          endDate: end),
      Cart(
          product: demoProducts[0],
          numOfItem: 1,
          startDate: start,
          endDate: end),
    ]);
    expect(state.carts, hasLength(2));
    expect(state.carts.first.numOfItem, 2);
    expect(notifications, 1);
  });

  test('Profile refresh keeps cart; switching accounts and logout clear it',
      () {
    add(0);
    state.setSessionUser(const AuthUser(
        id: 1,
        name: 'Ayu baru',
        email: 'ayu@example.com',
        phone: '081234567890'));
    expect(state.carts.length, 1);
    state.setSessionUser(other);
    expect(state.carts, isEmpty);
    add(1);
    state.setSessionUser(null);
    expect(state.carts, isEmpty);
    expect(() => add(0), throwsStateError);
    state.setSessionUser(user);
    expect(state.carts, isEmpty);
  });
}
