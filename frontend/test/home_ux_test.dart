import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/components/product_card.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/home/home_screen.dart';
import 'package:shop_app/screens/home/components/home_header.dart';
import 'package:shop_app/screens/home/components/popular_product.dart';
import 'package:shop_app/theme.dart';

import 'laravel_contract_test.dart' show orderJson;
import 'support/app_fonts.dart';

class HomeState extends GlobalState {
  HomeState()
    : super(
        initialProducts: [
          for (var id = 1; id <= 7; id++)
            Product(
              id: id,
              title: id == 2
                  ? 'Tenda Kap. 4/5 LWY Compass Alloy'
                  : 'Peralatan $id',
              description: 'Peralatan uji',
              images: const [],
              colors: const [],
              price: 23000,
              stock: 4,
              totalRented: 8 - id,
              recommendedFor: const ['gunung'],
            ),
        ],
      );
  List<Order> snapshots = [];
  @override
  List<Order> get orders => snapshots;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Greeting uses first name and demo accounts use Camper', (
    tester,
  ) async {
    final state = HomeState();
    addTearDown(state.dispose);
    state.setSessionUser(
      const AuthUser(
        id: 9,
        name: 'Ayu Putri',
        email: 'ayu@example.test',
        phone: '',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Scaffold(body: HomeHeader())),
      ),
    );
    expect(find.text('Halo, Ayu!'), findsOneWidget);
    state.setSessionUser(
      const AuthUser(
        id: 9,
        name: 'democampnesia',
        email: 'ayu@example.test',
        phone: '',
      ),
    );
    await tester.pump();
    expect(find.text('Halo, Camper!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Product rows scroll sideways with one tag and neutral total stock',
    (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Theme(
                data: AppTheme.lightTheme(context),
                child: MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(2)),
                  child: const Scaffold(
                    body: SingleChildScrollView(child: PopularProducts()),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Perlengkapan rekomendasi'), findsNothing);
      final strips = find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView &&
            widget.scrollDirection == Axis.horizontal,
      );
      expect(strips, findsOneWidget);
      final card = find.byType(ProductCard).first;
      expect(
        find.descendant(of: card, matching: find.text('Stok total: 4 unit')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Disewa 7x')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Rekomendasi')),
        findsNothing,
      );
      await tester.drag(strips.first, const Offset(-280, 0));
      await tester.pumpAndSettle();
      final cards = tester
          .widgetList<ProductCard>(find.byType(ProductCard))
          .toList();
      final firstHeight = tester.getSize(find.byType(ProductCard).first).height;
      for (final element in find.byType(ProductCard).evaluate()) {
        expect(
          tester.getSize(find.byWidget(element.widget)).height,
          firstHeight,
        );
      }
      expect(cards.first.product.id, 1);
      await tester.ensureVisible(find.text('Terbaru'));
      await tester.tap(find.text('Terbaru'));
      await tester.pumpAndSettle();
      expect(find.text('Baru'), findsNWidgets(6));
      expect(
        tester.widget<ProductCard>(find.byType(ProductCard).first).product.id,
        7,
      );
      expect(find.textContaining('Disewa '), findsNothing);
      await tester.ensureVisible(find.text('Lihat semua'));
      await tester.tap(find.text('Lihat semua'));
      await tester.pumpAndSettle();
      expect(find.text('Perlengkapan terbaru'), findsOneWidget);
      expect(find.byType(ProductCard), findsNWidgets(7));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Home omits reminder and opens rental guide from Camping Guide', (
    tester,
  ) async {
    final state = HomeState()
      ..snapshots = [
        Order.fromApi({
          ...orderJson(id: 1),
          'payment_status': 'unpaid',
          'can_pay': true,
        }),
        Order.fromApi({
          ...orderJson(id: 2, status: 'ongoing'),
          'payment_status': 'paid',
        }),
        Order.fromApi(orderJson(id: 3, status: 'completed')),
      ];
    addTearDown(state.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('pesanan aktif'), findsNothing);
    expect(find.text('Pertama kali menyewa?'), findsNothing);
    expect(find.text('Siap menjelajahi alam?'), findsNothing);
    final rentalGuide = find.text('Cara sewa di Campnesia');
    await tester.ensureVisible(rentalGuide);
    await tester.pumpAndSettle();
    await tester.tap(rentalGuide);
    await tester.pumpAndSettle();
    expect(find.text('Panduan penyewaan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
