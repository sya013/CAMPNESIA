import 'dart:convert';

import 'package:flutter/material.dart';

import 'support/app_fonts.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';
import 'package:shop_app/screens/init_screen.dart';

import 'widget_test.dart' show pumpApp, tapVisible;

class FixtureService {
  Map<String, dynamic> user = {
    'id': 9,
    'name': 'Ayu',
    'email': 'ayu@example.test',
    'phone': '081234567890',
  };
  final orders = <Map<String, dynamic>>[];
  final requests = <Map<String, dynamic>>[];
  bool rejectProfile = false, rejectOrder = false;
  Future<http.Response?> Function(http.Request)? interceptOrder;
  late final client = MockClient((request) async {
    Map<String, dynamic> data = {};
    var status = 200;
    if (request.url.path.endsWith('/user')) {
      data = {'user': user};
    } else if (request.url.path.endsWith('/login')) {
      data = {
        'data': {'user': user, 'token': 'test-session'},
      };
    } else if (request.url.path.endsWith('/profile')) {
      if (rejectProfile) {
        return http.Response(
          jsonEncode({
            'message': 'Profil gagal disimpan.',
            'errors': {'phone': 'Nomor belum dapat digunakan.'},
          }),
          422,
        );
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      user = {...user, 'name': body['name'], 'phone': body['phone']};
      data = {'user': user};
    } else if (RegExp(r'/orders/\d+$').hasMatch(request.url.path)) {
      data = {
        'data': orders.firstWhere(
          (o) => o['id'].toString() == request.url.pathSegments.last,
        ),
      };
    } else if (request.url.path.endsWith('/orders') &&
        request.method == 'GET') {
      data = {
        'data': orders,
        'meta': {'last_page': 1},
      };
    } else if (request.url.path.endsWith('/orders') &&
        request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      requests.add(body);
      final intercepted = await interceptOrder?.call(request);
      if (intercepted != null) return intercepted;
      if (rejectOrder) {
        return http.Response(
          jsonEncode({'message': 'Server belum dapat menyimpan pengajuan.'}),
          503,
        );
      }
      final items = (body['items'] as List).cast<Map<String, dynamic>>().map((
        item,
      ) {
        final product = demoProducts.firstWhere(
          (p) => p.id == item['product_id'],
        );
        return {
          ...item,
          'product_name': product.title,
          'category_name': product.category,
          'price': product.price.round(),
          'rental_days': Cart.durationDays(
            DateTime.parse(body['start_date'] as String),
            DateTime.parse(body['end_date'] as String),
          ),
          'subtotal':
              product.price.round() *
              (item['quantity'] as int) *
              Cart.durationDays(
                DateTime.parse(body['start_date'] as String),
                DateTime.parse(body['end_date'] as String),
              ),
        };
      }).toList();
      final total = items.fold(
        0,
        (sum, item) =>
            sum +
            (item['price'] as int) *
                (item['quantity'] as int) *
                Cart.durationDays(
                  DateTime.parse(body['start_date'] as String),
                  DateTime.parse(body['end_date'] as String),
                ),
      );
      final order = <String, dynamic>{
        'id': 1,
        'order_number': 'CMP-TEST-00001',
        'start_date': body['start_date'],
        'end_date': body['end_date'],
        'user_id': 9,
        'items': items,
        'total_price': total,
        'dp_amount': 0,
        'paid_amount': 0,
        'payment_status': 'unpaid',
        'payment_option': body['payment_option'],
        'minimum_payment': (total + 1) ~/ 2,
        'payment_due_at': DateTime.now()
            .toUtc()
            .add(const Duration(hours: 24))
            .toIso8601String(),
        'can_pay': true,
        'bank': {
          'bank_name': 'BCA',
          'account_number': '0001234567',
          'account_holder': 'CAMPNESIA RENTAL',
          'is_demo': true,
        },
        'status': 'pending',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };
      orders.add(order);
      data = {'data': order};
      status = 201;
    } else {
      throw StateError(
        'Unexpected request ${request.method} ${request.url.path}',
      );
    }
    return http.Response(jsonEncode(data), status);
  });
  AuthController controller(SessionTokenStore store) => AuthController(
    ApiAuthRepository(
      baseUri: Uri.parse('http://localhost/api/v1/'),
      client: client,
      tokenStore: store,
      useCookies: false,
    ),
  );
}

void main() {
  setUpAll(() async {
    await loadAppFonts();
  });
  testWidgets(
    'Previous checkout action saves server order and restores history after reopening app',
    (tester) async {
      final service = FixtureService();
      final tokens = MemorySessionTokenStore();
      final auth = service.controller(tokens);
      await auth.initialize();
      await auth.signIn('ayu@example.test', 'Camping2026!');
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth);
      final context = tester.element(find.byType(InitScreen));
      final state = context.read<GlobalState>();
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
      state.addToCart(
        product: demoProducts.first,
        quantity: 2,
        startDate: start,
        endDate: start.add(const Duration(days: 2)),
      );
      state.addToCart(
        product: demoProducts[1],
        quantity: 1,
        startDate: start,
        endDate: start.add(const Duration(days: 2)),
      );
      Navigator.pushNamed(context, CartScreen.routeName);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('DP 50%'));
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Pesanan dicatat, silakan transfer'), findsOneWidget);
      expect(service.requests.single['payment_option'], 'deposit_50');
      expect(find.textContaining('Batas kirim bukti:'), findsOneWidget);
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Menunggu pembayaran DP'), findsOneWidget);
      expect(state.carts, isEmpty);
      expect(state.orders.single.totalRent, 585000);
      expect(state.orders.single.dpAmount, 0);
      expect(service.requests.single['items'], hasLength(2));
      expect(find.text('CMP-TEST-00001'), findsOneWidget);
      expect(find.text('Bayar DP sekarang'), findsOneWidget);
      expect(find.text('Rp292.500'), findsOneWidget);
      expect(find.text('Kirim bukti DP'), findsOneWidget);
      expect(find.textContaining('SIMULASI'), findsNothing);
      expect(find.text('Durasi'), findsOneWidget);
      expect(find.text('3 hari'), findsOneWidget);
      expect(find.text('Skema bayar'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      final restored = service.controller(tokens);
      await restored.initialize();
      addTearDown(restored.dispose);
      await pumpApp(tester, auth: restored);
      await tapVisible(tester, find.byTooltip('Pesanan'));
      expect(find.text('Menunggu pembayaran DP'), findsOneWidget);
      expect(find.text('Rp585.000'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Failed checkout keeps cart and retry uses the same request key',
    (tester) async {
      final service = FixtureService()..rejectOrder = true;
      final auth = service.controller(MemorySessionTokenStore());
      await auth.initialize();
      await auth.signIn('ayu@example.test', 'Camping2026!');
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth);
      final context = tester.element(find.byType(InitScreen));
      final state = context.read<GlobalState>();
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
      state.addToCart(
        product: demoProducts.first,
        quantity: 1,
        startDate: start,
        endDate: start,
      );
      Navigator.pushNamed(context, CartScreen.routeName);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(
        find.text('Layanan sedang bermasalah. Coba lagi sebentar, ya.'),
        findsOneWidget,
      );
      expect(state.carts, hasLength(1));
      expect(state.orders, isEmpty);
      service.rejectOrder = false;
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(
        service.requests.first['request_key'],
        service.requests.last['request_key'],
      );
      expect(state.orders.single.totalRent, 75000);
      expect(state.carts, isEmpty);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Profile edit validates, keeps failed input, saves and updates session at text scale $scale',
      (tester) async {
        final service = FixtureService();
        final tokens = MemorySessionTokenStore();
        final auth = service.controller(tokens);
        await auth.initialize();
        await auth.signIn('ayu@example.test', 'Camping2026!');
        addTearDown(auth.dispose);
        await pumpApp(
          tester,
          auth: auth,
          size: const Size(320, 568),
          textScale: scale,
        );
        await tapVisible(tester, find.byTooltip('Profil'));
        final state = tester
            .element(find.byType(ProfileScreen))
            .read<GlobalState>();
        final start = Cart.dateOnly(DateTime.now())
            .add(const Duration(days: 5));
        state.addToCart(
          product: demoProducts.first,
          quantity: 1,
          startDate: start,
          endDate: start,
        );
        await tapVisible(tester, find.text('Ubah profil'));
        await tester.enterText(find.byType(TextFormField).first, '');
        await tapVisible(tester, find.text('Simpan perubahan'));
        expect(find.text('Nama lengkap tidak boleh kosong.'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).first, 'Ayu Pendaki');
        await tester.enterText(find.byType(TextFormField).last, '081299998888');
        service.rejectProfile = true;
        await tapVisible(tester, find.text('Simpan perubahan'));
        expect(auth.user!.name, 'Ayu');
        expect(find.text('Profil gagal disimpan.'), findsOneWidget);
        service.rejectProfile = false;
        await tapVisible(tester, find.text('Simpan perubahan'));
        expect(auth.user!.name, 'Ayu Pendaki');
        expect(auth.user!.phone, '081299998888');
        expect(state.userName, 'Ayu Pendaki');
        expect(state.carts, hasLength(1));
        expect(find.text('Profil berhasil diperbarui.'), findsOneWidget);
        final restored = service.controller(tokens);
        await restored.initialize();
        addTearDown(restored.dispose);
        expect(restored.user!.name, 'Ayu Pendaki');
        expect(restored.user!.email, 'ayu@example.test');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
