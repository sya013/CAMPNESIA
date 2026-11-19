import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/auth_api_service.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';

import 'api_auth_repository_test.dart' show user;
import 'cart_checkout_test.dart' show openCart;
import 'order_profile_flow_test.dart' show FixtureService;
import 'order_stage4_test.dart'
    show OrderFixture, snapshot, mountOrders, chooseProof;
import 'support/app_fonts.dart';
import 'widget_test.dart' show pumpApp, tapVisible, enterField, field;

class CountingStore extends MemorySessionTokenStore {
  int clears = 0;
  bool failClear = false;
  @override
  Future<void> clear() async {
    clears++;
    if (failClear) throw StateError('fixture storage unavailable');
    await super.clear();
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Parallel protected 401 clears session, cart and navigation once',
      (tester) async {
    final store = CountingStore();
    final gates = <Completer<http.Response>>[];
    final repo = ApiAuthRepository(
        tokenStore: store,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/login')) {
            return http.Response(
                jsonEncode({
                  'data': {'user': user, 'token': 'old'}
                }),
                200);
          }
          if (request.url.path.endsWith('/orders')) {
            return http.Response('{"data":[],"meta":{"last_page":1}}', 200);
          }
          final gate = Completer<http.Response>();
          gates.add(gate);
          return gate.future;
        }));
    final auth = AuthController(repo);
    addTearDown(auth.dispose);
    await auth.initialize();
    await auth.signIn('ayu@example.com', 'Camping2026!');
    await pumpApp(tester, auth: auth);
    final context =
        tester.element(find.byType(ProfileScreen, skipOffstage: false));
    final state = context.read<GlobalState>();
    final date = DateTime.now().add(const Duration(days: 2));
    state.addToCart(
        product: demoProducts.first,
        quantity: 1,
        startDate: date,
        endDate: date);
    Navigator.of(context).pushNamed(CartScreen.routeName);
    await tester.pumpAndSettle();
    final requests = [
      repo.updateProfile(
          const ProfileInput(name: 'Ayu', phone: '081234567890')),
      repo.loadOrder('1'),
      repo.submitPayment(
          '1', 1, Uint8List.fromList([1]), 'bukti.png', 'same-key'),
    ];
    final checks = requests
        .map((request) => expectLater(
            request,
            throwsA(isA<AuthFailure>()
                .having((e) => e.message, 'notice', sessionExpiredMessage))))
        .toList();
    await tester.pump();
    expect(gates, hasLength(3));
    for (final gate in gates) {
      gate.complete(http.Response('{"message":"Unauthenticated"}', 401));
    }
    await tester.pumpAndSettle();
    await Future.wait(checks);
    expect(store.clears, 1);
    expect(await store.read(), isNull);
    expect(auth.isSignedIn, false);
    expect(auth.expiryVersion, 1);
    expect(state.carts, isEmpty);
    expect(state.orders, isEmpty);
    expect(find.byType(SignInScreen, skipOffstage: false), findsOneWidget);
    expect(find.text(sessionExpiredMessage), findsOneWidget);
    expect(Navigator.of(tester.element(find.byType(SignInScreen))).canPop(),
        false);
    expect(tester.takeException(), isNull);
  });

  test('Login 401 never triggers session expiry', () async {
    final store = CountingStore();
    final repo = ApiAuthRepository(
        tokenStore: store,
        client: MockClient((_) async =>
            http.Response('{"message":"Kata sandi salah."}', 401)));
    var expired = 0;
    repo.onSessionExpired = () => expired++;
    await expectLater(
        repo.signIn('ayu@example.com', 'wrong'), throwsA(isA<AuthFailure>()));
    expect(expired, 0);
    expect(store.clears, 0);
  });

  test(
      '401 with HTML still expires; failed token cleanup can be retried before login',
      () async {
    final store = CountingStore();
    final repo = ApiAuthRepository(
        tokenStore: store,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/login')) {
            return http.Response(
                jsonEncode({
                  'data': {'user': user, 'token': 'session'}
                }),
                200);
          }
          return http.Response('<html>Unauthorized</html>', 401);
        }));
    final auth = AuthController(repo);
    addTearDown(auth.dispose);
    await auth.initialize();
    await auth.signIn('ayu@example.com', 'password');
    store.failClear = true;
    await expectLater(
        repo.loadOrder('1'),
        throwsA(isA<AuthFailure>()
            .having((e) => e.message, 'notice', sessionExpiredMessage)));
    expect(auth.isSignedIn, false);
    expect(auth.expiryVersion, 1);
    await expectLater(auth.signIn('ayu@example.com', 'password'),
        throwsA(isA<AuthFailure>()));
    store.failClear = false;
    await auth.signIn('ayu@example.com', 'password');
    expect(auth.isSignedIn, true);
    expect(await store.read(), 'session');
  });

  testWidgets(
      'Offline restore offers retry and returns to the existing account',
      (tester) async {
    var offline = true;
    final store = MemorySessionTokenStore();
    await store.write('existing-session');
    final repo = ApiAuthRepository(
        tokenStore: store,
        client: MockClient((request) async {
          if (offline) throw http.ClientException('fixture');
          if (request.url.path.endsWith('/user')) {
            return http.Response(jsonEncode({'user': user}), 200);
          }
          return http.Response('{"data":[],"meta":{"last_page":1}}', 200);
        }));
    final auth = AuthController(repo);
    addTearDown(auth.dispose);
    await auth.initialize();
    await pumpApp(tester, auth: auth, initialRoute: '/sign_in');
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(await store.read(), 'existing-session');
    offline = false;
    await tapVisible(tester, find.text('Coba lagi'));
    expect(auth.isSignedIn, true);
    expect(find.byType(SignInScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('Late 401 from old session cannot expire a new login', () async {
    final gate = Completer<http.Response>();
    final store = CountingStore();
    var logins = 0, expired = 0;
    final repo = ApiAuthRepository(
        tokenStore: store,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/login')) {
            return http.Response(
                jsonEncode({
                  'data': {'user': user, 'token': 'token-${++logins}'}
                }),
                200);
          }
          return gate.future;
        }))
      ..onSessionExpired = () => expired++;
    await repo.signIn('ayu@example.com', 'password');
    final old = repo.loadOrder('1');
    final check = expectLater(old, throwsA(isA<AuthFailure>()));
    await repo.signIn('ayu@example.com', 'password');
    gate.complete(http.Response('{}', 401));
    await check;
    expect(await store.read(), 'token-2');
    expect(expired, 0);
    expect(store.clears, 0);
  });

  test('Transport enforces its timeout even if request never completes',
      () async {
    final gate = Completer<http.Response>();
    final api = AuthApiService(
        timeout: const Duration(milliseconds: 5),
        client: MockClient((_) => gate.future));
    await expectLater(
        api.request('GET', 'products'),
        throwsA(isA<AuthFailure>()
            .having((e) => e.message, 'timeout', contains('belum merespons'))));
    gate.complete(http.Response('{}', 200));
  });

  for (final kind in ['timeout', 'offline', 'server']) {
    Future<http.Response> fail() async {
      if (kind == 'timeout') throw TimeoutException('fixture');
      if (kind == 'offline') throw http.ClientException('fixture');
      return http.Response('private server details', 503);
    }

    for (final action in ['login', 'register']) {
      testWidgets('$action $kind offers retry without losing entered fields',
          (tester) async {
        var failing = true;
        final repo = ApiAuthRepository(
            tokenStore: MemorySessionTokenStore(),
            client: MockClient((request) async {
              if (request.url.path.endsWith('/$action')) {
                if (failing) return fail();
                return http.Response(
                    jsonEncode({
                      'data': {'user': user, 'token': 'session'}
                    }),
                    200);
              }
              return http.Response('{"data":[],"meta":{"last_page":1}}', 200);
            }));
        final auth = AuthController(repo);
        addTearDown(auth.dispose);
        await auth.initialize();
        await pumpApp(tester,
            auth: auth,
            initialRoute: action == 'login' ? '/sign_in' : '/sign_up',
            size: const Size(360, 640),
            textScale: 2);
        if (action == 'register') {
          await enterField(tester, 'Nama lengkap', 'Ayu');
          await enterField(tester, 'Nomor telepon', '081234567890');
        }
        await enterField(tester, 'Email', 'ayu@example.com');
        await enterField(tester, 'Kata sandi', 'Camping2026!');
        if (action == 'register') {
          await enterField(tester, 'Konfirmasi kata sandi', 'Camping2026!');
        }
        await tapVisible(
            tester,
            find.widgetWithText(
                ElevatedButton, action == 'login' ? 'Masuk' : 'Buat akun'));
        expect(find.text('Coba lagi'), findsOneWidget);
        expect(tester.widget<TextFormField>(field('Email')).controller!.text,
            'ayu@example.com');
        expect(
            tester.widget<TextFormField>(field('Kata sandi')).controller!.text,
            'Camping2026!');
        failing = false;
        await tapVisible(tester, find.text('Coba lagi'));
        expect(auth.isSignedIn, action == 'login');
        expect(find.text('Coba lagi'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Profile $kind offers retry and retains edits', (tester) async {
      var failing = true;
      final repo = ApiAuthRepository(
          tokenStore: MemorySessionTokenStore(),
          client: MockClient((request) async {
            if (request.url.path.endsWith('/profile')) {
              if (failing) return fail();
              return http.Response(
                  jsonEncode({
                    'user': {
                      ...user,
                      ...jsonDecode(request.body) as Map<String, dynamic>
                    }
                  }),
                  200);
            }
            if (request.url.path.endsWith('/login')) {
              return http.Response(
                  jsonEncode({
                    'data': {'user': user, 'token': 'session'}
                  }),
                  200);
            }
            return http.Response('{"data":[],"meta":{"last_page":1}}', 200);
          }));
      final auth = AuthController(repo);
      addTearDown(auth.dispose);
      await auth.initialize();
      await auth.signIn('ayu@example.com', 'Camping2026!');
      await pumpApp(tester,
          auth: auth,
          initialRoute: '/profile',
          size: const Size(360, 640),
          textScale: 2);
      await tapVisible(tester, find.text('Ubah profil'));
      await tester.enterText(
          find.byType(TextFormField).first, 'Nama diperbarui');
      await tapVisible(tester, find.text('Simpan perubahan'));
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(
          tester
              .widget<TextFormField>(find.byType(TextFormField).first)
              .controller!
              .text,
          'Nama diperbarui');
      expect(auth.user!.name, 'Ayu');
      failing = false;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(auth.user!.name, 'Nama diperbarui');
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });

    test('Catalog and availability share $kind failure handling', () async {
      final catalog = ProductApiService(client: MockClient((_) => fail()));
      final expected = kind == 'timeout'
          ? 'belum merespons'
          : kind == 'offline'
              ? 'Periksa koneksi'
              : 'sedang bermasalah';
      for (final request in [
        catalog.fetchProducts(),
        catalog.fetchAvailability(
            1, DateTime(2026, 12, 1), DateTime(2026, 12, 2))
      ]) {
        await expectLater(
            request,
            throwsA(isA<AuthFailure>().having(
                (e) => e.message,
                'message',
                kind == 'server'
                    ? anyOf(contains(expected),
                        contains('Ketersediaan belum dapat dimuat'))
                    : contains(expected))));
      }
    });

    testWidgets('Checkout $kind preserves cart, DP and retry key',
        (tester) async {
      final service = FixtureService()..interceptOrder = (_) => fail();
      final state = await openCart(tester, service);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('DP 50%'));
      final before = List.of(state.carts);
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(state.carts, before);
      expect(state.fullPayment, false);
      expect(find.text('Coba lagi'), findsOneWidget);
      await tapVisible(tester, find.text('Coba lagi'));
      expect(service.requests, hasLength(2));
      expect(service.requests[0]['request_key'],
          service.requests[1]['request_key']);
      expect(state.carts, before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Upload $kind preserves selected file and retry key',
        (tester) async {
      const channel = MethodChannel('plugins.flutter.io/image_picker');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'pickImage'
              ? File('assets/images/success.png').absolute.path
              : null);
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      final fixture = OrderFixture(snapshot('pending', 'unpaid'));
      await mountOrders(tester, fixture);
      await tester.pumpAndSettle();
      await chooseProof(tester, 'Pilih bukti transfer');
      fixture.uploadGate = Completer<http.Response>();
      await tester.ensureVisible(find.text('Kirim bukti pembayaran'));
      await tester.tap(find.text('Kirim bukti pembayaran'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(fixture.uploads, hasLength(1));
      if (kind == 'server') {
        fixture.uploadGate!.complete(http.Response('{}', 503));
      } else {
        fixture.uploadGate!.completeError(kind == 'timeout'
            ? TimeoutException('fixture')
            : http.ClientException('fixture'));
      }
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
          find.byKey(const Key('selected-proof-name')), 160,
          scrollable: find
              .descendant(
                  of: find.byType(ListView), matching: find.byType(Scrollable))
              .first);
      expect(find.text('success.png'), findsOneWidget);
      fixture.uploadGate = null;
      await tester.scrollUntilVisible(find.text('Coba lagi'), -160,
          scrollable: find
              .descendant(
                  of: find.byType(ListView), matching: find.byType(Scrollable))
              .first);
      await tapVisible(tester, find.text('Coba lagi'));
      expect(fixture.uploads, hasLength(2));
      final key = RegExp(r'name="request_key"\r\n\r\n([^\r]+)');
      expect(key.firstMatch(fixture.uploads.first)!.group(1),
          key.firstMatch(fixture.uploads.last)!.group(1));
      expect(tester.takeException(), isNull);
    });
  }
}
