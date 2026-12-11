import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/helper/display_format.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/models/product_availability.dart';
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';

import 'order_profile_flow_test.dart' show FixtureService;
import 'support/app_fonts.dart';
import 'widget_test.dart' show FixtureCatalog, pumpApp, tapVisible;

class CartCatalog extends FixtureCatalog {
  int stock = 5;
  bool fail = false;
  Completer<void>? pending;
  @override
  Future<ProductAvailability> fetchAvailability(
    int productId,
    DateTime start,
    DateTime end,
  ) async {
    await pending?.future;
    if (fail) throw StateError('test availability failure');
    return ProductAvailability(
      productId: productId,
      start: start,
      end: end,
      minimum: stock,
      days: {
        for (
          var date = start;
          !date.isAfter(end);
          date = DateTime(date.year, date.month, date.day + 1)
        )
          date: stock,
      },
    );
  }
}

Future<GlobalState> openCart(
  WidgetTester tester,
  FixtureService service, {
  CartCatalog? catalog,
  double scale = 1,
  bool secondItem = false,
}) async {
  final auth = service.controller(MemorySessionTokenStore());
  await auth.initialize();
  await auth.signIn('ayu@example.test', 'Camping2026!');
  addTearDown(auth.dispose);
  await pumpApp(
    tester,
    auth: auth,
    productApi: catalog ?? CartCatalog(),
    size: const Size(360, 800),
    textScale: scale,
  );
  final context = tester.element(find.byType(Navigator).first);
  final state = context.read<GlobalState>();
  final date = Cart.dateOnly(DateTime.now()).add(const Duration(days: 5));
  state.addToCart(
    product: demoProducts.first,
    quantity: 2,
    startDate: date,
    endDate: date,
  );
  if (secondItem) {
    state.addToCart(
      product: demoProducts[1],
      quantity: 1,
      startDate: date,
      endDate: date,
    );
  }
  Navigator.pushNamed(context, CartScreen.routeName);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return state;
}

http.Response conflict(GlobalState state, {int available = 1}) {
  final cart = state.carts.first;
  return http.Response(
    jsonEncode({
      'code': 'stock_unavailable',
      'message':
          '${cart.product.title} tersisa $available unit pada ${dateRange(cart.startDate, cart.endDate)}.',
      'data': {
        'product_id': cart.product.id,
        'product_name': cart.product.title,
        'requested_quantity': cart.numOfItem,
        'available_quantity': available,
        'start_date': apiDate(cart.startDate),
        'end_date': apiDate(cart.endDate),
        'first_unavailable_date': apiDate(cart.startDate),
      },
    }),
    422,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'Payment selection changes due and remainder; removal can be cancelled',
    (tester) async {
      final state = await openCart(tester, FixtureService());
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('DP 50%'));
      expect(state.fullPayment, false);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('checkout-due-now')))
            .textSpan!
            .toPlainText(),
        'Rp75.000',
      );
      expect(find.byKey(const Key('checkout-remaining')), findsOneWidget);
      await tapVisible(tester, find.text('Bayar penuh'));
      expect(state.fullPayment, true);
      expect(find.byKey(const Key('checkout-remaining')), findsNothing);
      await tapVisible(tester, find.text('Hapus alat'));
      await tapVisible(tester, find.text('Batal'));
      expect(state.carts, hasLength(1));
      await tapVisible(tester, find.text('Hapus alat'));
      await tapVisible(tester, find.text('Hapus'));
      expect(state.carts, isEmpty);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Pilih alat'),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Double tap sends one request; success clears cart and Back cannot resubmit',
    (tester) async {
      final service = FixtureService();
      final response = Completer<http.Response?>();
      service.interceptOrder = (_) => response.future;
      final state = await openCart(tester, service);
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, 'Lanjut ke pembayaran');
      await tester.tap(button);
      await tester.tap(button);
      await tester.pump();
      expect(service.requests, hasLength(1));
      expect(state.carts, hasLength(1));
      expect(find.text('Membuat pesanan…'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Membuat pesanan…'),
            )
            .onPressed,
        isNull,
      );
      response.complete(null);
      await tester.pumpAndSettle();
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Pesanan dicatat, silakan transfer'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(state.carts, isEmpty);
      expect(find.text('CMP-TEST-00001'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CartScreen), findsNothing);
      expect(find.byType(OrderDetailScreen), findsNothing);
      expect(service.requests, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Network loss preserves cart and payment; retry reuses same idempotency key',
    (tester) async {
      final service = FixtureService()
        ..interceptOrder = (_) async => throw http.ClientException('offline');
      final state = await openCart(tester, service);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('DP 50%'));
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(
        find.text(
          'Tidak dapat terhubung ke layanan. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(state.carts, hasLength(1));
      expect(state.fullPayment, false);
      expect(state.orders, isEmpty);
      service.interceptOrder = null;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(service.requests, hasLength(2));
      expect(service.requests.first, service.requests.last);
      expect(service.requests.last['payment_option'], 'deposit_50');
      expect(state.carts, isEmpty);
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(find.text('Pesanan dicatat, silakan transfer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '422 displays server message; reduction opens bounded editor and preserves other items',
    (tester) async {
      final service = FixtureService();
      final state = await openCart(tester, service, secondItem: true);
      await tester.pumpAndSettle();
      final other = state.carts.last;
      service.interceptOrder = (_) async => conflict(state);
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(find.text('Stok tidak cukup'), findsOneWidget);
      expect(
        find.text(
          '${state.carts.first.product.title} tersisa 1 unit pada ${dateRange(state.carts.first.startDate, state.carts.first.endDate)}.',
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Kurangi jumlah'));
      expect(find.byType(AlertDialog), findsOneWidget);
      final plus = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == 'Tambah jumlah',
        ),
      );
      expect(tester.widget<IconButton>(plus).onPressed, isNull);
      expect(state.carts.first.numOfItem, 2);
      await tapVisible(tester, find.text('Simpan'));
      expect(state.carts.first.numOfItem, 1);
      expect(state.carts.last, same(other));
      expect(state.orders, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Changing payment option after failure creates a new request key',
    (tester) async {
      final service = FixtureService()..rejectOrder = true;
      final state = await openCart(tester, service);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      final previous = service.requests.single;
      await tapVisible(tester, find.text('DP 50%'));
      service.rejectOrder = false;
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(
        service.requests.last['request_key'],
        isNot(previous['request_key']),
      );
      expect(service.requests.last['payment_option'], 'deposit_50');
      expect(state.orders.single.amountDueNow, 75000);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CartScreen), findsNothing);
      expect(find.byType(OrderDetailScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Zero stock cannot reduce quantity and opens date editor', (
    tester,
  ) async {
    final service = FixtureService();
    final state = await openCart(tester, service);
    await tester.pumpAndSettle();
    service.interceptOrder = (_) async => conflict(state, available: 0);
    await tapVisible(tester, find.text('Lanjut ke pembayaran'));
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Kurangi jumlah'))
          .onPressed,
      isNull,
    );
    expect(find.textContaining('stok kosong'), findsOneWidget);
    await tapVisible(tester, find.text('Ubah tanggal'));
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    expect(state.carts.single.numOfItem, 2);
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(state.carts, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Availability loading, failure, retry and unavailable item are explicit',
    (tester) async {
      final catalog = CartCatalog()..pending = Completer<void>();
      final state = await openCart(tester, FixtureService(), catalog: catalog);
      expect(find.text('Memeriksa ketersediaan…'), findsWidgets);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Lanjut ke pembayaran'),
            )
            .onPressed,
        isNull,
      );
      catalog.fail = true;
      catalog.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Ketersediaan belum dapat diperiksa.'), findsOneWidget);
      catalog.fail = false;
      catalog.stock = 0;
      await tapVisible(tester, find.text('Coba lagi'));
      expect(
        find.text('Alat tidak tersedia pada periode ini.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Lanjut ke pembayaran'),
            )
            .onPressed,
        isNull,
      );
      expect(state.carts.single.numOfItem, 2);
      expect(tester.takeException(), isNull);
    },
  );

  for (final scale in [1.3, 2.0]) {
    testWidgets('Checkout and confirmation fit 360x800 at scale $scale', (
      tester,
    ) async {
      final state = await openCart(tester, FixtureService(), scale: scale);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('DP 50%'));
      await tapVisible(tester, find.text('Lanjut ke pembayaran'));
      expect(find.byType(OrderDetailScreen), findsOneWidget);
      expect(state.carts, isEmpty);
      expect(find.textContaining('Batas kirim bukti:'), findsOneWidget);
      expect(find.text('Pesanan dicatat, silakan transfer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
