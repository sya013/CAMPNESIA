import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/components/data_state.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/components/price_text.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/display_format.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/models/product_availability.dart';
import 'package:shop_app/screens/details/details_screen.dart';
import 'package:shop_app/screens/home/home_screen.dart';
import 'package:shop_app/screens/home/components/popular_product.dart';
import 'package:shop_app/screens/products/products_screen.dart';
import 'package:shop_app/theme.dart';

import 'support/app_fonts.dart';
import 'support/auth_test_support.dart';
import 'widget_test.dart' show FixtureCatalog, pumpApp, tapVisible;
import 'cart_flow_test.dart' show selectDate;

class AvailabilityFixture extends FixtureCatalog {
  Set<DateTime> fullDays = {};
  int limit = 2, failedChecks = 0, failedCalendars = 0, checks = 0, filters = 0;
  DateTime? filterStart, filterEnd;
  Completer<ProductAvailability>? pendingCheck;
  Completer<List<Product>>? pendingFilter;
  @override
  Future<Set<DateTime>> fetchUnavailableDates(
    int productId,
    DateTime first,
    DateTime last,
  ) async {
    if (failedCalendars-- > 0) {
      throw const AuthFailure('Tanggal belum dapat dimuat.');
    }
    return fullDays;
  }

  @override
  Future<ProductAvailability> fetchAvailability(
    int productId,
    DateTime start,
    DateTime end,
  ) async {
    checks++;
    if (pendingCheck != null) return pendingCheck!.future;
    if (failedChecks-- > 0) {
      throw const AuthFailure('Ketersediaan belum dapat diperiksa.');
    }
    final days = <DateTime, int>{
      for (
        var day = start;
        !day.isAfter(end);
        day = DateTime(day.year, day.month, day.day + 1)
      )
        day: fullDays.contains(day) ? 0 : limit,
    };
    return ProductAvailability(
      productId: productId,
      start: start,
      end: end,
      minimum: days.values.reduce((a, b) => a < b ? a : b),
      days: days,
    );
  }

  @override
  Future<List<Product>> fetchAvailableProducts(
    DateTime start,
    DateTime end,
  ) async {
    filters++;
    filterStart = start;
    filterEnd = end;
    if (pendingFilter != null) return pendingFilter!.future;
    return [demoProducts[1]];
  }
}

class PendingCatalog extends FixtureCatalog {
  final pending = Completer<List<Product>>();
  bool recover = false;
  @override
  Future<List<Product>> fetchProducts() =>
      recover ? Future.value(demoProducts) : pending.future;
}

Future<void> openDetails(
  WidgetTester tester,
  AvailabilityFixture api, {
  double scale = 1,
}) async {
  final auth = await testAuth();
  await auth.signIn(DemoAccount.email, DemoAccount.password);
  addTearDown(auth.dispose);
  await pumpApp(
    tester,
    auth: auth,
    productApi: api,
    textScale: scale,
    size: const Size(360, 800),
  );
  await tapVisible(tester, find.byType(ProductCard).first);
  expect(find.byType(DetailsScreen), findsOneWidget);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'Equipment demo is hidden by default and product prices remain below titles',
    (tester) async {
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth, size: const Size(360, 800));
      final cards = find.byType(ProductCard);
      expect(find.text('Pilih perlengkapan'), findsNothing);
      expect(find.text('Yuk, cari alat camping.'), findsNothing);
      final first = cards.first;
      final price = find
          .descendant(of: first, matching: find.byType(PriceText))
          .first;
      final title = find.descendant(
        of: first,
        matching: find.text(demoProducts.first.title),
      );
      expect(
        tester.getTopLeft(price).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
      );
      expect(
        find.descendant(
          of: first,
          matching: find.text('Stok total: ${demoProducts.first.stock} unit'),
        ),
        findsOneWidget,
      );
      await tapVisible(tester, first);
      expect(find.byType(DetailsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Full dates cannot be selected and a range crossing a full day is rejected',
    (tester) async {
      final api = AvailabilityFixture();
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 4));
      final full = start.add(const Duration(days: 1));
      final end = start.add(const Duration(days: 2));
      api.fullDays = {full};
      await openDetails(tester, api);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Masukkan Keranjang'),
            )
            .onPressed,
        isNull,
      );
      await selectDate(tester, 'start-date', full);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(
        tester
            .widget<DatePickerDialog>(find.byType(DatePickerDialog))
            .selectableDayPredicate!(full),
        isFalse,
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await selectDate(tester, 'start-date', start);
      await selectDate(tester, 'end-date', end);
      expect(api.checks, 1);
      expect(find.textContaining('melewati tanggal penuh'), findsOneWidget);
      expect(find.textContaining(shortDate(full)), findsWidgets);
      expect(find.byKey(const Key('detail-estimate')), findsNothing);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Masukkan Keranjang'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Coba lagi'), findsOneWidget);
    },
  );

  for (final scale in [1.3, 2.0]) {
    testWidgets(
      'Availability limits the stepper and enables a valid period at scale $scale',
      (tester) async {
        final api = AvailabilityFixture();
        await openDetails(tester, api, scale: scale);
        final start = Cart.dateOnly(DateTime.now())
            .add(const Duration(days: 4));
        await selectDate(tester, 'start-date', start);
        await selectDate(
          tester,
          'end-date',
          start.add(const Duration(days: 2)),
        );
        expect(find.text('Tersedia 2 unit pada tanggal ini'), findsOneWidget);
        await tapVisible(tester, find.byTooltip('Tambah jumlah'));
        expect(
          tester
              .widget<IconButton>(
                find.byWidgetPredicate(
                  (widget) =>
                      widget is IconButton && widget.tooltip == 'Tambah jumlah',
                ),
              )
              .onPressed,
          isNull,
        );
        await tester.tap(find.byTooltip('Tambah jumlah'));
        await tester.pumpAndSettle();
        expect(
          find.text(rupiah(demoProducts.first.price * 2 * 3)),
          findsOneWidget,
        );
        expect(
          find.text('Jumlah sudah mencapai ketersediaan pada tanggal ini.'),
          findsOneWidget,
        );
        await tapVisible(tester, find.text('Masukkan Keranjang'));
        final state = tester
            .element(find.byType(Scaffold).first)
            .read<GlobalState>();
        expect(state.carts.single.numOfItem, 2);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Calendar failure and range failure can both be retried without guessing stock',
    (tester) async {
      final api = AvailabilityFixture()..failedCalendars = 1;
      await openDetails(tester, api);
      await tapVisible(tester, find.byKey(const Key('start-date')));
      expect(find.text('Tanggal belum dapat dimuat.'), findsOneWidget);
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 4));
      api.failedChecks = 1;
      await selectDate(tester, 'start-date', start);
      await selectDate(tester, 'end-date', start);
      expect(find.text('Ketersediaan belum dapat diperiksa.'), findsOneWidget);
      expect(find.byKey(const Key('detail-estimate')), findsNothing);
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.text('Tersedia 2 unit pada tanggal ini'), findsOneWidget);
      expect(api.checks, 2);
    },
  );

  testWidgets(
    'A pending availability check shows loading and cannot add unverified dates',
    (tester) async {
      final api = AvailabilityFixture()
        ..pendingCheck = Completer<ProductAvailability>();
      await openDetails(tester, api);
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 4));
      await selectDate(tester, 'start-date', start);
      await selectDate(tester, 'end-date', start, settle: false);
      expect(find.byType(AppLoadingState), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Masukkan Keranjang'),
            )
            .onPressed,
        isNull,
      );
      expect(find.byKey(const Key('detail-estimate')), findsNothing);
      api.pendingCheck!.complete(
        ProductAvailability(
          productId: demoProducts.first.id,
          start: start,
          end: start,
          minimum: 2,
          days: {start: 2},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppLoadingState), findsNothing);
      expect(find.text('Tersedia 2 unit pada tanggal ini'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Clearing a pending filter ignores the old response', (
    tester,
  ) async {
    final api = AvailabilityFixture()
      ..pendingFilter = Completer<List<Product>>();
    final auth = await testAuth();
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, productApi: api);
    await tapVisible(tester, find.byTooltip('Katalog'));
    await tapVisible(tester, find.byTooltip('Filter peralatan'));
    final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 4));
    await selectDate(tester, 'filter-start-date', start);
    await selectDate(tester, 'filter-end-date', start);
    await tester.ensureVisible(find.text('Stok tersedia'));
    await tester.tap(find.text('Stok tersedia'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AppLoadingState), findsWidgets);
    await tester.ensureVisible(find.text('Hapus filter'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Hapus filter'));
    await tester.pumpAndSettle();
    api.pendingFilter!.complete([demoProducts[1]]);
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    await tapVisible(tester, find.text('Tampilkan alat'));
    expect(find.byType(ProductCard), findsNWidgets(demoProducts.length));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'A completely full calendar has an honest empty state and can be retried',
    (tester) async {
      final api = AvailabilityFixture();
      final today = Cart.dateOnly(DateTime.now());
      final last = DateTime(today.year + 1, today.month, today.day);
      api.fullDays = {
        for (
          var day = today;
          !day.isAfter(last);
          day = DateTime(day.year, day.month, day.day + 1)
        )
          day,
      };
      await openDetails(tester, api);
      await tapVisible(tester, find.byKey(const Key('start-date')));
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(find.text('Belum ada tanggal tersedia'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Masukkan Keranjang'),
            )
            .onPressed,
        isNull,
      );
      api.fullDays = {};
      await tapVisible(tester, find.text('Coba lagi'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Catalog has one filter entry and the stock switch calls the date-filtered API',
    (tester) async {
      final api = AvailabilityFixture();
      final auth = await testAuth();
      await auth.signIn(DemoAccount.email, DemoAccount.password);
      addTearDown(auth.dispose);
      await pumpApp(tester, auth: auth, productApi: api);
      await tapVisible(tester, find.byTooltip('Katalog'));
      expect(find.text('Filter'), findsOneWidget);
      expect(find.byIcon(Icons.tune), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Filter peralatan'));
      expect(find.text('Urutkan'), findsOneWidget);
      expect(find.text('Urutkan harga'), findsNothing);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
      expect(find.text('Pilih tanggal dulu'), findsOneWidget);
      final start = Cart.dateOnly(DateTime.now()).add(const Duration(days: 4));
      await selectDate(tester, 'filter-start-date', start);
      await selectDate(
        tester,
        'filter-end-date',
        start.add(const Duration(days: 2)),
      );
      await tapVisible(tester, find.text('Stok tersedia'));
      expect(api.filters, 1);
      expect(api.filterStart, start);
      expect(api.filterEnd, start.add(const Duration(days: 2)));
      await tapVisible(tester, find.text('Tampilkan alat'));
      expect(
        tester
            .widgetList<ProductCard>(find.byType(ProductCard))
            .map((card) => card.product.id),
        [demoProducts[1].id],
      );
      final field = find.descendant(
        of: find.byType(ProductsScreen),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, 'tidak ditemukan');
      await tester.pumpAndSettle();
      expect(find.text('Belum ada peralatan yang sesuai'), findsOneWidget);
      await tapVisible(tester, find.text('Hapus filter'));
      expect(find.byType(ProductCard), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Home and catalog use shared loading, error, retry and honest empty states',
    (tester) async {
      for (final screen in [const HomeScreen(), const ProductsScreen()]) {
        final content = screen is HomeScreen
            ? find.byType(PopularProducts)
            : find.byType(ProductsScreen);
        final api = PendingCatalog();
        final state = GlobalState(productApiService: api);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: state,
            child: MaterialApp(
              theme: AppTheme.lightTheme(tester.element(find.byType(View))),
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Belum ada peralatan'), findsOneWidget);
        final loading = state.loadProducts();
        await tester.pump();
        expect(
          find.descendant(of: content, matching: find.byType(AppLoadingState)),
          findsOneWidget,
        );
        api.pending.completeError(StateError('test failure'));
        await loading;
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: content, matching: find.byType(AppErrorState)),
          findsOneWidget,
        );
        api.recover = true;
        await tapVisible(
          tester,
          find.descendant(of: content, matching: find.text('Coba lagi')),
        );
        expect(find.byType(ProductCard), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
        state.dispose();
      }
    },
  );
}
