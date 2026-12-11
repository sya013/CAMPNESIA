import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/product.dart';

Map<String, dynamic> orderJson({int id = 1, String status = 'pending'}) => {
      'id': id,
      'order_number': 'CMP-20261111-TEST$id',
      'user_id': 9,
      'start_date': '2026-11-12',
      'end_date': '2026-11-14',
      'total_price': 450000,
      'status': status,
      'created_at': '2026-11-11T10:00:00Z',
      'items': [
        {
          'product_id': 2,
          'product_name': 'Tenda',
          'category_name': 'Tenda',
          'price': 75000,
          'quantity': 2,
          'rental_days': 3,
          'subtotal': 450000
        }
      ]
    };

void main() {
  test('Laravel snapshot totals and every supported status are mapped honestly',
      () {
    for (final entry in {
      'pending': OrderStatus.pending,
      'confirmed': OrderStatus.approved,
      'ongoing': OrderStatus.rented,
      'completed': OrderStatus.completed,
      'cancelled': OrderStatus.cancelled
    }.entries) {
      final order = Order.fromApi(orderJson(status: entry.key));
      expect(order.id, '1');
      expect(order.userId, 9);
      expect(order.displayNumber, 'CMP-20261111-TEST1');
      expect(order.status, entry.value);
      expect(order.totalRent, 450000);
      expect(order.items.single.subtotalFor(order.rentalDays), 450000);
      expect(order.hasPaymentData, isFalse);
      expect(order.rentalDays, 3);
    }
  });
  test('One day and multiple days use inclusive calendar dates', () {
    expect(
        Cart.durationDays(DateTime(2026, 11, 12), DateTime(2026, 11, 12)), 1);
    expect(
        Cart.durationDays(DateTime(2026, 11, 12), DateTime(2026, 11, 14)), 3);
  });
  test(
      'Orders submit only quantities, dates and retry key; history loads every page',
      () async {
    final store = MemorySessionTokenStore();
    await store.write('test-bearer');
    final requests = <http.Request>[];
    final repo = ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        tokenStore: store,
        client: MockClient((request) async {
          requests.add(request);
          expect(request.headers['authorization'], 'Bearer test-bearer');
          if (request.url.path.endsWith('/user')) {
            return http.Response(
                jsonEncode({
                  'data': {
                    'id': 9,
                    'name': 'User',
                    'email': 'user@example.test',
                    'phone': null
                  }
                }),
                200);
          }
          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body.keys.toSet(), {
              'request_key',
              'payment_option',
              'start_date',
              'end_date',
              'items'
            });
            expect(body['payment_option'], 'full');
            expect(body['items'], [
              {'product_id': demoProducts.first.id, 'quantity': 2}
            ]);
            return http.Response(jsonEncode({'data': orderJson()}), 201);
          }
          final page = int.parse(request.url.queryParameters['page']!);
          return http.Response(
              jsonEncode({
                'data': [orderJson(id: page)],
                'meta': {'last_page': 2}
              }),
              200);
        }));
    expect((await repo.restoreSession())?.phone, '');
    final item = Cart(
        product: demoProducts.first,
        numOfItem: 2,
        startDate: DateTime(2026, 11, 12),
        endDate: DateTime(2026, 11, 14));
    expect((await repo.submitOrder([item], 'retry-key-123456789')).totalRent,
        450000);
    expect((await repo.loadOrders()).map((order) => order.id), ['1', '2']);
    expect(
        requests
            .where((r) => r.method == 'GET' && r.url.path.endsWith('/orders'))
            .length,
        2);
  });
  test('Different rental periods are rejected before posting', () async {
    var sent = false;
    final repo = ApiAuthRepository(client: MockClient((request) async {
      sent = true;
      return http.Response('{}', 500);
    }));
    final a = Cart(
        product: demoProducts.first,
        numOfItem: 1,
        startDate: DateTime(2026, 11, 12),
        endDate: DateTime(2026, 11, 14));
    final b = Cart(
        product: demoProducts[1],
        numOfItem: 1,
        startDate: DateTime(2026, 11, 13),
        endDate: DateTime(2026, 11, 14));
    await expectLater(repo.submitOrder([a, b], 'retry-key-123456789'),
        throwsA(isA<AuthFailure>()));
    expect(sent, isFalse);
  });
  test('Catalog keeps the configured host for both pagination and image URLs',
      () async {
    final service = ProductApiService(
        baseUri: Uri.parse('http://10.0.2.2:8000/api/v1/'),
        client: MockClient((request) async {
          expect(request.url.host, '10.0.2.2');
          expect(request.url.queryParameters['per_page'], '100');
          final page = int.parse(request.url.queryParameters['page']!);
          return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': page,
                    'name': 'Alat $page',
                    'price_per_day': 50000,
                    'stock': 2,
                    'description': null,
                    'image': 'products/test.jpg',
                    'image_url':
                        'http://127.0.0.1:8000/storage/products/test.jpg',
                    'category': {'name': 'Tenda'}
                  }
                ],
                'meta': {'last_page': 2}
              }),
              200);
        }));
    final products = await service.fetchProducts();
    expect(products.length, 2);
    expect(products.first.images.single,
        'http://10.0.2.2:8000/storage/products/test.jpg');
  });
}
